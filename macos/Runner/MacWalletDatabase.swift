import Foundation
import AppKit
import CryptoKit
import FlutterMacOS
import LocalAuthentication
import Security
import SQLCipher

struct WalletDatabaseError: Error {
    let code: String
    init(_ code: String = "wallet_database") { self.code = code }
}

final class MacWalletDatabase {
    typealias KeychainLookup = (CFDictionary, UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus
    // Opening the database and migrating old items share one system prompt per request.
    private final class KeychainPrompt { var available = true }

    private let directory: URL
    private let keychainService: String
    private let legacySettingsService: String
    private let keychainLookup: KeychainLookup
    private var requestedKeychainAccess = false
    private var storageReady = false
    private static let deviceKeyName = "omni-pool-device-rsa"
    private var handle: OpaquePointer?
    private var poolPublicKey: Data?
    private var lockDescriptor: Int32 = -1
    private var statements: [String: OpaquePointer] = [:]
    private var backupAccesses: [String: URL] = [:]
    private var managementCounts: [String: (revision: Int, count: Int)] = [:]
    private var backupDirectoryAccess: [String: URL] = [:]
    #if DEBUG
    var failNextCommit = false
    #endif

    init(directory: URL, keychainService: String, legacySettingsService: String? = nil,
         keychainLookup: @escaping KeychainLookup = SecItemCopyMatching) {
        self.directory = directory
        self.keychainService = keychainService
        self.legacySettingsService = legacySettingsService ?? keychainService + ".settings"
        self.keychainLookup = keychainLookup
    }

    static func register(with messenger: FlutterBinaryMessenger) {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let bundle = Bundle.main.bundleIdentifier ?? "com.example.stoneWallet"
        var directory = support.appendingPathComponent(bundle).appendingPathComponent("Wallet")
        var service = bundle + ".wallet-database"
        var legacySettingsService = "flutter_secure_storage_service"
        var isolatedTestDatabase = false
        #if DEBUG || WALLET_TEST_DATABASE
        if let token = ProcessInfo.processInfo.environment["ASTERKEEL_TEST_DATABASE"],
           let id = UUID(uuidString: token) {
            directory = directory.deletingLastPathComponent().appendingPathComponent("WalletTest-" + id.uuidString)
            service += ".test." + id.uuidString
            legacySettingsService = service + ".settings"
            isolatedTestDatabase = true
        }
        #endif
        #if WALLET_TEST_DATABASE
        precondition(isolatedTestDatabase, "A synthetic wallet database ID is required")
        #endif
        let isIsolated = isolatedTestDatabase
        let database = MacWalletDatabase(directory: directory, keychainService: service, legacySettingsService: legacySettingsService)
        let queue = DispatchQueue(label: bundle + ".wallet-database", qos: .userInitiated)
        let channel = FlutterMethodChannel(name: "asterkeel/wallet_database", binaryMessenger: messenger)
        channel.setMethodCallHandler { call, result in
            let method = call.method
            if method == "storage.testIsolated" { result(isIsolated); return }
            let arguments = call.arguments as? [String: Any] ?? [:]
            let submit: (Bool) -> Void = { authenticated in
                queue.async {
                    let response: Any?
                    do {
                        response = try database.call(method, arguments, mnemonicExportAuthenticated: authenticated)
                    } catch {
                        #if WALLET_TEST_DATABASE
                        let code = (error as? WalletDatabaseError)?.code ?? "wallet_database"
                        fputs("synthetic native failure: \(method) \(code)\n", stderr)
                        #endif
                        response = FlutterError(
                            code: (error as? WalletDatabaseError)?.code ?? "wallet_database",
                            message: nil, details: nil
                        )
                    }
                    DispatchQueue.main.async { result(response) }
                }
            }
            if method == "pool.selectBackupDirectory" {
                let panel = NSOpenPanel()
                panel.canChooseFiles = false
                panel.canChooseDirectories = true
                panel.allowsMultipleSelection = false
                panel.canCreateDirectories = true
                panel.title = arguments["title"] as? String ?? ""
                panel.begin { response in
                    guard response == .OK, let url = panel.url else { result(nil); return }
                    do {
                        let bookmark = try url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
                        result(["path": url.path, "bookmark": bookmark.base64EncodedString()])
                    } catch { result(FlutterError(code: "backup_directory", message: nil, details: nil)) }
                }
                return
            }
            guard method == "pool.exportMnemonic" else {
                submit(false)
                return
            }
            let reason = arguments["authentication_reason"] as? String ?? ""
            authenticateMnemonicExport(reason: reason) { code in
                if let code {
                    result(FlutterError(code: code, message: nil, details: nil))
                } else {
                    submit(true)
                }
            }
        }
    }

    private static func authenticateMnemonicExport(reason: String, completion: @escaping (String?) -> Void) {
        let context = LAContext()
        let policy = LAPolicy.deviceOwnerAuthentication
        context.touchIDAuthenticationAllowableReuseDuration = 0
        guard !reason.isEmpty, context.canEvaluatePolicy(policy, error: nil) else {
            completion("seed_auth_unavailable")
            return
        }
        context.evaluatePolicy(policy, localizedReason: reason) { success, error in
            DispatchQueue.main.async {
                context.invalidate()
                if success {
                    completion(nil)
                    return
                }
                switch (error as? LAError)?.code {
                case .userCancel, .appCancel, .systemCancel:
                    completion("seed_auth_cancelled")
                case .notInteractive, .passcodeNotSet:
                    completion("seed_auth_unavailable")
                default:
                    completion("seed_auth_failed")
                }
            }
        }
    }

    deinit {
        close()
    }

    private func close() {
        for url in backupDirectoryAccess.values { url.stopAccessingSecurityScopedResource() }
        backupDirectoryAccess.removeAll()
        for url in backupAccesses.values { url.stopAccessingSecurityScopedResource() }
        backupAccesses.removeAll()

        for statement in statements.values { sqlite3_finalize(statement) }
        statements.removeAll()
        if let handle { sqlite3_close(handle) }
        handle = nil
        poolPublicKey = nil
        storageReady = false
        if lockDescriptor >= 0 { Darwin.close(lockDescriptor) }
        lockDescriptor = -1
    }

    private func open(prompt: KeychainPrompt?) throws {
        if handle != nil { return }
        do {
            try FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700]
            )
            var directory = directory
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try directory.setResourceValues(values)

            lockDescriptor = Darwin.open(directory.appendingPathComponent("wallet.lock").path, O_CREAT | O_RDWR, 0o600)
            guard lockDescriptor >= 0, flock(lockDescriptor, LOCK_EX | LOCK_NB) == 0 else {
                throw WalletDatabaseError()
            }
            let path = directory.appendingPathComponent("wallet.db").path
            let exists = FileManager.default.fileExists(atPath: path)
            var key = try databaseKey(existingFile: exists, prompt: prompt)
            defer { key.resetBytes(in: key.indices) }
            guard sqlite3_open_v2(path, &handle, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
                throw WalletDatabaseError()
            }
            let keyed = key.withUnsafeBytes { sqlite3_key(handle, $0.baseAddress, Int32($0.count)) }
            guard keyed == SQLITE_OK,
                  try !query("PRAGMA cipher_version").isEmpty else { throw WalletDatabaseError() }
            _ = try query("SELECT count(*) FROM sqlite_master")
            try registerLowercase()
            _ = try query("PRAGMA foreign_keys = ON")
            _ = try query("PRAGMA journal_mode = WAL")
            _ = try query("PRAGMA synchronous = FULL")
            _ = try query("PRAGMA temp_store = MEMORY")
            _ = try query("PRAGMA secure_delete = ON")
            let version = try query("PRAGMA user_version").first?["user_version"] as? Int ?? 0
            guard (0...8).contains(version) else { throw WalletDatabaseError() }
            try transaction {
                if version == 0 {
                    for sql in Self.schema { try execute(sql) }
                }
                // Both released branches used schema 2 for different features.
                // Inspect the actual schema so either installation can migrate safely.
                if try query("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'pool_seeds'").isEmpty {
                    for sql in Self.poolSchema { try execute(sql) }
                }
                let accountColumns = try query("PRAGMA table_info(accounts)").compactMap { $0["name"] as? String }
                if !accountColumns.contains("evm_path") {
                    for sql in Self.derivationSchema { try execute(sql) }
                }
                if !accountColumns.contains("legacy_address_mode") {
                    for sql in Self.legacyAddressSchema { try execute(sql) }
                }
                if try query("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'recovery_tasks'").isEmpty {
                    for sql in Self.recoverySchema { try execute(sql) }
                }
                let groupColumns = try query("PRAGMA table_info(wallet_groups)").compactMap { $0["name"] as? String }
                if !groupColumns.contains("next_account_index") {
                    for sql in Self.managementSchema { try execute(sql) }
                    try execute("UPDATE wallet_groups SET next_account_index = (SELECT coalesce(max(account_index), 0) + 1 FROM accounts WHERE group_id = wallet_groups.id)")
                }
                for sql in Self.poolLogSchema { try execute(sql) }
                try execute("""
                    CREATE TABLE IF NOT EXISTS pool_inventory (
                        service TEXT NOT NULL, platform TEXT NOT NULL, inventory TEXT NOT NULL,
                        checked_at TEXT NOT NULL, PRIMARY KEY(service, platform)
                    )
                    """)
                try execute("UPDATE pool_sync_runs SET outcome='interrupted' WHERE outcome='started'")
                for sql in Self.fundsSchema { try execute(sql) }
                if version < 7 { try execute("PRAGMA user_version = 7") }
                try clearPreview()
                try execute("DELETE FROM removal_targets")
                try execute("DELETE FROM removal_state")
            }
            storageReady = version == 8
            if !storageReady {
                try prepareStorageMigration(prompt: prompt)
            }
        } catch {
            close()
            throw error
        }
    }

    private static func keychainError(_ status: OSStatus) -> WalletDatabaseError {
        switch status {
        case errSecInteractionNotAllowed, errSecInteractionRequired, errSecAuthFailed, errSecUserCanceled:
            return WalletDatabaseError("wallet_unlock_required")
        default:
            return WalletDatabaseError("wallet_keychain")
        }
    }

    private func databaseKey(existingFile: Bool, prompt: KeychainPrompt?) throws -> Data {
        let attributes: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: "wallet-database-v1",
            kSecAttrSynchronizable as String: false,
        ]
        var lookup = attributes
        lookup[kSecReturnData as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = keychainOperation(prompt: prompt) { keychainLookup(lookup as CFDictionary, &result) }
        if status == errSecSuccess, let key = result as? Data, key.count == 32 {
            return key
        }
        guard status == errSecItemNotFound, !existingFile else { throw Self.keychainError(status) }
        var key = Data(count: 32)
        guard key.withUnsafeMutableBytes({ SecRandomCopyBytes(kSecRandomDefault, 32, $0.baseAddress!) }) == errSecSuccess else {
            throw WalletDatabaseError("wallet_keychain")
        }
        var item = attributes
        item[kSecValueData as String] = key
        let added = keychainOperation(prompt: prompt) { SecItemAdd(item as CFDictionary, nil) }
        guard added == errSecSuccess else { throw Self.keychainError(added) }
        return key
    }

    // The standalone app uses the file-based login Keychain. Per-query LAContext
    // options alone don't suppress that Keychain's ACL dialogs. Keep the quiet
    // scope synchronous and restore the Security framework's previous setting.
    private static let keychainInteractionLock = NSLock()
    private func keychainOperation(prompt: KeychainPrompt?, _ operation: () -> OSStatus) -> OSStatus {
        Self.keychainInteractionLock.lock()
        defer { Self.keychainInteractionLock.unlock() }
        var previous = DarwinBoolean(false)
        let get = SecKeychainGetUserInteractionAllowed(&previous)
        guard get == errSecSuccess else { return get }
        let disable = SecKeychainSetUserInteractionAllowed(false)
        guard disable == errSecSuccess else { return disable }
        let status = operation()
        let restore = SecKeychainSetUserInteractionAllowed(previous.boolValue)
        guard restore == errSecSuccess else { return restore }
        guard previous.boolValue, let prompt, prompt.available,
              status == errSecInteractionNotAllowed || status == errSecAuthFailed || status == errSecInteractionRequired else {
            return status
        }
        prompt.available = false
        requestedKeychainAccess = true
        NSLog("Wallet storage requested keychain authorization")
        return operation()
    }

    private func legacyLookup(_ service: String, account: String? = nil, attributes: Bool = false,
                              prompt: KeychainPrompt? = nil) -> (OSStatus, CFTypeRef?) {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
            kSecAttrSynchronizable as String: false,
            kSecMatchLimit as String: account == nil ? kSecMatchLimitAll : kSecMatchLimitOne,
        ]
        query[kSecAttrAccount as String] = account
        query[(attributes ? kSecReturnAttributes : kSecReturnData) as String] = true
        var result: CFTypeRef?
        let status = keychainOperation(prompt: prompt) {
            keychainLookup(query as CFDictionary, &result)
        }
        return (status, result)
    }

    private func prepareStorageMigration(prompt: KeychainPrompt?) throws {
        try execute("CREATE TEMP TABLE wallet_import (name TEXT PRIMARY KEY, value BLOB, revision TEXT)")
        // Store explicit approvals and later wallet edits in the encrypted database.
        // Version 7 stays readable until the complete import commits.
        try execute("CREATE TABLE IF NOT EXISTS wallet_import_changes (name TEXT PRIMARY KEY, value BLOB, revision TEXT)")
        func remember(_ name: String, _ attributes: [String: Any]?) throws {
            var revision: String?
            if let created = attributes?[kSecAttrCreationDate as String] as? Date,
               let modified = attributes?[kSecAttrModificationDate as String] as? Date,
               Date().timeIntervalSince(modified) > 2 {
                // File keychain timestamps can have second precision. Only cache
                // approvals for items older than that resolution.
                revision = "\(created.timeIntervalSinceReferenceDate.bitPattern)/\(modified.timeIntervalSinceReferenceDate.bitPattern)"
            }
            try execute("INSERT OR IGNORE INTO wallet_import(name,revision) VALUES (?,?)", [name, revision])
        }
        let (status, result) = legacyLookup(legacySettingsService, attributes: true, prompt: prompt)
        if status != errSecItemNotFound {
            guard status == errSecSuccess, let items = result as? [[String: Any]] else {
                throw Self.keychainError(status)
            }
            for item in items {
                if let name = item[kSecAttrAccount as String] as? String, name.hasPrefix("stone_wallet.") {
                    try remember(name, item)
                }
            }
        }
        let (deviceStatus, attributes) = legacyLookup(keychainService, account: Self.deviceKeyName, attributes: true, prompt: prompt)
        if deviceStatus == errSecSuccess {
            try remember(Self.deviceKeyName, attributes as? [String: Any])
        } else if deviceStatus != errSecItemNotFound {
            throw Self.keychainError(deviceStatus)
        }
        try execute("DELETE FROM wallet_import WHERE name IN (SELECT name FROM wallet_import_changes WHERE revision IS NULL)")
    }

    private func pendingStorageNames() throws -> [String] {
        if storageReady { return [] }
        return try query("SELECT name FROM wallet_import WHERE value IS NULL ORDER BY name").map { try $0.string("name") }
    }

    private static func isOmniSetupItem(_ name: String) -> Bool {
        name == deviceKeyName || (name.contains(".omni_") && !name.contains(".omni_callback."))
    }

    private func importStorageItem(_ name: String, prompt: KeychainPrompt? = nil) throws {
        let isDevice = name == Self.deviceKeyName
        let (status, result) = legacyLookup(isDevice ? keychainService : legacySettingsService, account: name, prompt: prompt)
        switch status {
        case errSecInteractionNotAllowed, errSecInteractionRequired, errSecAuthFailed, errSecUserCanceled: return
        case errSecSuccess: break
        case errSecItemNotFound: throw WalletDatabaseError("wallet_legacy_invalid")
        default: throw WalletDatabaseError("wallet_keychain")
        }
        guard let data = result as? Data else { throw WalletDatabaseError("wallet_legacy_invalid") }
        if isDevice {
            guard Self.decodeDeviceKey(data) != nil else { throw WalletDatabaseError("wallet_legacy_invalid") }
        } else if String(data: data, encoding: .utf8) == nil {
            throw WalletDatabaseError("wallet_legacy_invalid")
        }
        try execute("UPDATE wallet_import SET value=? WHERE name=?", [data, name])
        if prompt != nil {
            try execute("""
                INSERT OR REPLACE INTO wallet_import_changes(name,value,revision)
                SELECT name,value,revision FROM wallet_import WHERE name=? AND revision IS NOT NULL
                """, [name])
        }
    }

    private func migrateStorage(prompt: KeychainPrompt?) throws {
        if storageReady { return }
        for name in try pendingStorageNames() { try importStorageItem(name) }
        try execute("""
            UPDATE wallet_import SET value=(
                SELECT c.value FROM wallet_import_changes c
                WHERE c.name=wallet_import.name AND c.revision=wallet_import.revision
            ) WHERE value IS NULL AND revision IS NOT NULL
            """)
        let remaining = try pendingStorageNames()
        if let prompt, prompt.available, let first = remaining.first(where: Self.isOmniSetupItem) ?? remaining.first {
            try importStorageItem(first, prompt: prompt)
            // Unlocking the login keychain can make other items readable too.
            for name in try pendingStorageNames() where name != first {
                try importStorageItem(name)
            }
        }
        guard try pendingStorageNames().isEmpty else { return }
        try transaction {
            try execute("CREATE TABLE wallet_storage (name TEXT PRIMARY KEY, value BLOB NOT NULL)")
            try execute("INSERT INTO wallet_storage SELECT name,value FROM wallet_import")
            try execute("""
                INSERT OR REPLACE INTO wallet_storage SELECT name,value FROM wallet_import_changes
                WHERE revision IS NULL AND value IS NOT NULL
                """)
            try execute("DROP TABLE wallet_import_changes")
            try execute("DROP TABLE wallet_import")
            try execute("PRAGMA user_version = 8")
        }
        storageReady = true
    }

    private func storedBytes(_ key: String) throws -> Data? {
        if storageReady {
            return try query("SELECT value FROM wallet_storage WHERE name=?", [key]).first?["value"] as? Data
        }
        if let edit = try query("SELECT value FROM wallet_import_changes WHERE name=? AND revision IS NULL", [key]).first {
            return edit["value"] as? Data
        }
        guard let record = try query("SELECT value FROM wallet_import WHERE name=?", [key]).first else { return nil }
        guard let data = record["value"] as? Data else { throw WalletDatabaseError("wallet_legacy_pending") }
        return data
    }

    private func storeBytes(_ data: Data?, for key: String) throws {
        if storageReady {
            if let data {
                try execute("INSERT OR REPLACE INTO wallet_storage(name,value) VALUES (?,?)", [key, data])
            } else {
                try execute("DELETE FROM wallet_storage WHERE name=?", [key])
            }
            return
        }
        // An unread legacy value cannot be mistaken for a new or empty setting.
        _ = try storedBytes(key)
        try transaction {
            try execute("INSERT OR REPLACE INTO wallet_import_changes(name,value,revision) VALUES (?,?,NULL)", [key, data])
            try execute("DELETE FROM wallet_import WHERE name=?", [key])
        }
    }

    private static let schema = [
        """
        CREATE TABLE state (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            migrated INTEGER NOT NULL DEFAULT 0,
            active_id TEXT,
            pending_network INTEGER,
            revision INTEGER NOT NULL DEFAULT 0,
            groups_count INTEGER NOT NULL DEFAULT 0,
            accounts_count INTEGER NOT NULL DEFAULT 0,
            private_count INTEGER NOT NULL DEFAULT 0
        )
        """,
        "INSERT INTO state (id) VALUES (1)",
        """
        CREATE TABLE wallet_groups (
            sequence INTEGER PRIMARY KEY,
            id TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            kind TEXT NOT NULL,
            secret TEXT NOT NULL,
            network_id INTEGER,
            identity TEXT
        )
        """,
        "CREATE UNIQUE INDEX wallet_identity ON wallet_groups(network_id, identity) WHERE identity IS NOT NULL",
        "CREATE INDEX wallet_kind ON wallet_groups(kind, sequence)",
        "CREATE INDEX mnemonic_identity ON wallet_groups(identity) WHERE kind = 'mnemonic'",
        """
        CREATE TABLE accounts (
            id TEXT PRIMARY KEY,
            group_id TEXT NOT NULL REFERENCES wallet_groups(id),
            account_index INTEGER NOT NULL,
            name TEXT NOT NULL,
            evm TEXT NOT NULL,
            tron TEXT NOT NULL,
            UNIQUE(group_id, account_index)
        )
        """,
        """
        CREATE TABLE aliases (
            id INTEGER PRIMARY KEY,
            group_id TEXT NOT NULL REFERENCES wallet_groups(id),
            platform TEXT NOT NULL,
            uid TEXT NOT NULL,
            UNIQUE(group_id, platform, uid)
        )
        """,
        "CREATE INDEX aliases_by_wallet ON aliases(group_id, id)",
        """
        CREATE TABLE search_terms (
            term TEXT NOT NULL COLLATE NOCASE,
            group_id TEXT NOT NULL,
            account_index INTEGER NOT NULL,
            PRIMARY KEY(term, group_id, account_index)
        ) WITHOUT ROWID
        """,
        "CREATE INDEX search_group ON search_terms(group_id, account_index, term)",
        """
        CREATE TABLE preview (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            session TEXT NOT NULL,
            revision INTEGER NOT NULL,
            account_name TEXT NOT NULL,
            ready INTEGER NOT NULL DEFAULT 0
        )
        """,
        """
        CREATE TABLE preview_wallets (
            source_line INTEGER PRIMARY KEY,
            id TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            secret TEXT NOT NULL,
            network_id INTEGER NOT NULL,
            identity TEXT NOT NULL,
            evm TEXT NOT NULL,
            tron TEXT NOT NULL,
            UNIQUE(network_id, identity)
        )
        """,
        """
        CREATE TABLE preview_aliases (
            source_line INTEGER PRIMARY KEY,
            group_id TEXT NOT NULL,
            platform TEXT NOT NULL,
            uid TEXT NOT NULL,
            UNIQUE(group_id, platform, uid)
        )
        """,
        """
        CREATE TABLE preview_rows (
            source_line INTEGER PRIMARY KEY,
            status TEXT NOT NULL,
            error TEXT,
            platform TEXT,
            uid TEXT,
            address TEXT,
            network_id INTEGER
        )
        """,
        "CREATE INDEX preview_row_status ON preview_rows(status, source_line)",
    ]

    private static let recoverySchema = [
        "CREATE TABLE recovery_tasks (id TEXT PRIMARY KEY, payload TEXT NOT NULL, updated_at INTEGER NOT NULL)",
    ]

    private static let legacyAddressSchema = [
        "ALTER TABLE accounts ADD COLUMN legacy_address_mode INTEGER NOT NULL DEFAULT 0 CHECK(legacy_address_mode IN (0,1))",
    ]

    private static let derivationSchema = [
        "ALTER TABLE accounts ADD COLUMN evm_path TEXT",
        "ALTER TABLE accounts ADD COLUMN tron_path TEXT",
    ]

    private static let fundsSchema = [
        "CREATE TABLE IF NOT EXISTS fund_records (kind TEXT NOT NULL, id TEXT NOT NULL, payload TEXT NOT NULL, updated_at INTEGER NOT NULL, PRIMARY KEY(kind,id)) WITHOUT ROWID",
        "CREATE INDEX IF NOT EXISTS fund_records_updated ON fund_records(kind,updated_at)",
        "CREATE TABLE IF NOT EXISTS fund_source_locks (source TEXT NOT NULL, batch TEXT NOT NULL, PRIMARY KEY(source,batch)) WITHOUT ROWID",
    ]

    private func writeFundRecord(_ kind: String, id: String, payload: String, time: Int) throws {
        guard payload.utf8.count <= 4 * 1024 * 1024 else { throw WalletDatabaseError() }
        try execute("INSERT INTO fund_records VALUES (?,?,?,?) ON CONFLICT(kind,id) DO UPDATE SET payload=excluded.payload,updated_at=excluded.updated_at", [kind, id, payload, time])
    }

    private func fundsCall(_ method: String, _ args: [String: Any]) throws -> Any? {
        switch method {
        case "funds.list":
            return try query("SELECT id,payload FROM fund_records WHERE kind=? AND id>? ORDER BY id LIMIT 201", [try args.string("kind"), args["after"] as? String ?? ""])
        case "funds.get":
            return try query("SELECT payload FROM fund_records WHERE kind=? AND id=?", [try args.string("kind"), try args.string("id")]).first?["payload"]
        case "funds.write":
            try transaction {
                for record in try args.records("records") {
                    try writeFundRecord(try record.string("kind"), id: try record.string("id"),
                                        payload: try record.string("payload"), time: try args.int("time"))
                }
                if let batch = args["lock_batch"] as? String {
                    for source in args["sources"] as? [String] ?? [] {
                        guard try query("SELECT 1 FROM fund_source_locks WHERE source=? AND batch<>?", [source,batch]).isEmpty else { throw WalletDatabaseError("fund_source_busy") }
                        try execute("INSERT OR IGNORE INTO fund_source_locks VALUES (?,?)", [source,batch])
                    }
                }
                if let batch = args["release_batch"] as? String {
                    try execute("DELETE FROM fund_source_locks WHERE batch=?", [batch])
                }
            }
            return nil
        case "funds.delete":
            try execute("DELETE FROM fund_records WHERE kind=? AND id=?", [try args.string("kind"), try args.string("id")])
            return nil
        case "funds.walletAccount":
            return try account(args.string("id"), includeSecret: true)
        case "funds.poolSeed":
            return try query("SELECT mnemonic FROM pool_seeds WHERE id=? AND service=? AND platform=?", [try args.string("id"), try args.string("service"), try args.string("platform")]).first?["mnemonic"]
        case "funds.poolBatches":
            return try query("SELECT b.rowid AS sequence,b.id,b.chain,b.seed,b.first_index,b.payload,s.service,s.platform FROM pool_batches b JOIN pool_seeds s ON s.id=b.seed WHERE b.rowid>? ORDER BY b.rowid LIMIT 100", [args["after"] as? Int ?? 0])
        default: throw WalletDatabaseError()
        }
    }

    private static let poolSchema = [
        """
        CREATE TABLE pool_seeds (
            id TEXT PRIMARY KEY, service TEXT NOT NULL, platform TEXT NOT NULL,
            mnemonic TEXT NOT NULL, identity TEXT NOT NULL UNIQUE, active INTEGER NOT NULL,
            bsc_next INTEGER NOT NULL, tron_next INTEGER NOT NULL
        )
        """,
        "CREATE UNIQUE INDEX pool_active_seed ON pool_seeds(service,platform) WHERE active = 1",
        """
        CREATE TABLE pool_batches (
            id TEXT PRIMARY KEY, seed TEXT NOT NULL REFERENCES pool_seeds(id),
            chain TEXT NOT NULL, first_index INTEGER NOT NULL, payload TEXT NOT NULL,
            backed_up INTEGER NOT NULL DEFAULT 0, uploaded INTEGER NOT NULL DEFAULT 0
        )
        """,
        "CREATE INDEX pool_batches_seed ON pool_batches(seed)",
        """
        CREATE TABLE pool_snapshots (
            service TEXT NOT NULL, platform TEXT NOT NULL, payload TEXT NOT NULL,
            PRIMARY KEY(service,platform)
        )
        """,
    ]

    private static let poolLogSchema = [
        """
        CREATE TABLE IF NOT EXISTS pool_sync_runs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            service TEXT NOT NULL, platform TEXT NOT NULL, operation TEXT NOT NULL,
            batch_id TEXT, started_at TEXT NOT NULL, outcome TEXT NOT NULL DEFAULT 'started',
            elapsed_ms INTEGER, error_code TEXT
        )
        """,
        "CREATE INDEX IF NOT EXISTS pool_sync_runs_scope ON pool_sync_runs(service,platform,id)",
        """
        CREATE TABLE IF NOT EXISTS pool_sync_events (
            id INTEGER PRIMARY KEY, run_id INTEGER NOT NULL REFERENCES pool_sync_runs(id) ON DELETE CASCADE,
            payload TEXT NOT NULL
        )
        """,
        "CREATE INDEX IF NOT EXISTS pool_sync_events_run ON pool_sync_events(run_id,id)",
    ]

    private static let deviceKeyAttributes: [String: Any] = [
        kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
        kSecAttrKeyClass as String: kSecAttrKeyClassPrivate,
        kSecAttrKeySizeInBits as String: 3072,
    ]

    private static func decodeDeviceKey(_ data: Data) -> SecKey? {
        SecKeyCreateWithData(data as CFData, deviceKeyAttributes as CFDictionary, nil)
    }

    private func poolDeviceKey() throws -> SecKey {
        if let data = try storedBytes(Self.deviceKeyName) {
            guard let key = Self.decodeDeviceKey(data) else { throw WalletDatabaseError("wallet_legacy_invalid") }
            return key
        }
        if let data = try storedBytes("stone_wallet.v1.omni_projects") {
            guard let book = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let projects = book["projects"] as? [Any], projects.isEmpty else {
                throw WalletDatabaseError("wallet_legacy_invalid")
            }
        } else if try storedBytes("stone_wallet.v1.omni_connection") != nil {
            throw WalletDatabaseError("wallet_legacy_invalid")
        }
        guard let key = SecKeyCreateRandomKey(Self.deviceKeyAttributes as CFDictionary, nil),
              let data = SecKeyCopyExternalRepresentation(key, nil) as Data? else {
            throw WalletDatabaseError("wallet_keychain")
        }
        try storeBytes(data, for: Self.deviceKeyName)
        return key
    }

    private func rememberPublicKey(of key: SecKey) throws -> Data {
        guard let publicKey = SecKeyCopyPublicKey(key),
              let bytes = SecKeyCopyExternalRepresentation(publicKey, nil) as Data? else {
            throw WalletDatabaseError("wallet_keychain")
        }
        poolPublicKey = bytes
        return bytes
    }

    private func insertPoolSeed(_ seed: [String: Any], _ service: String, _ platform: String, active: Bool) throws {
        try execute("""
            INSERT INTO pool_seeds(id,service,platform,mnemonic,identity,active,bsc_next,tron_next)
            VALUES (?,?,?,?,?,?,?,?)
            """, [try seed.string("id"), service, platform, try seed.string("mnemonic"),
                  try seed.string("identity"), active ? 1 : 0, try seed.int("bsc_next"), try seed.int("tron_next")])
    }

    private func insertPoolBatch(_ batch: [String: Any], backedUp: Bool) throws {
        try execute("""
            INSERT INTO pool_batches(id,seed,chain,first_index,payload,backed_up) VALUES (?,?,?,?,?,?)
            """, [try batch.string("id"), try batch.string("seed"), try batch.string("chain"),
                  try batch.int("first_index"), try batch.string("payload"), backedUp ? 1 : 0])
    }

    private func savePoolInventory(_ scope: [String], _ inventory: String, _ checkedAt: String) throws {
        try execute("""
            INSERT INTO pool_inventory(service,platform,inventory,checked_at) VALUES (?,?,?,?)
            ON CONFLICT(service,platform) DO UPDATE SET
                inventory=excluded.inventory, checked_at=excluded.checked_at
            WHERE julianday(excluded.checked_at) >= julianday(pool_inventory.checked_at)
            """, scope + [inventory, checkedAt])
    }

    private func poolCall(_ method: String, _ args: [String: Any]) throws -> Any? {
        switch method {
        case "pool.s3StagingDirectory":
            let staging = directory.appendingPathComponent("S3BackupStaging", isDirectory: true)
            try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
            return staging.path
        case "pool.defaultBackupDirectory":
            let name = SHA256.hash(data: Data(try args.string("service").utf8))
                .prefix(12).map { String(format: "%02x", $0) }.joined()
            let folder = directory.deletingLastPathComponent()
                .appendingPathComponent("OmniVault Backups", isDirectory: true)
                .appendingPathComponent(name, isDirectory: true)
            do { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
            catch { throw WalletDatabaseError("backup_directory") }
            return folder.path
        case "pool.beginBackupAccess":
            var url = URL(fileURLWithPath: try args.string("directory"), isDirectory: true)
            var validBookmark: String?
            var stale = false
            if let value = args["bookmark"] as? String, let data = Data(base64Encoded: value),
               let resolved = try? URL(resolvingBookmarkData: data, options: [.withSecurityScope, .withoutUI], relativeTo: nil, bookmarkDataIsStale: &stale) {
                url = resolved
                if !stale { validBookmark = value }
            }
            // A legacy bookmark may fail after an upgrade. The sandbox still
            // enforces actual access when probing the original path below.
            let scoped = url.startAccessingSecurityScopedResource()
            do {
                var isDirectory: ObjCBool = false
                guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue else { throw WalletDatabaseError("backup_directory") }
                if args["readOnly"] as? Bool != true {
                    let probe = url.appendingPathComponent(".asterkeel-access-" + UUID().uuidString)
                    try Data().write(to: probe, options: .withoutOverwriting)
                    try FileManager.default.removeItem(at: probe)
                }
                let token = UUID().uuidString
                var result: [String: Any] = ["token": token, "path": url.path]
                if args["managed"] as? Bool != true {
                    result["bookmark"] = try validBookmark ?? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil).base64EncodedString()
                }
                if scoped { backupAccesses[token] = url }
                return result
            } catch {
                if scoped { url.stopAccessingSecurityScopedResource() }
                throw WalletDatabaseError("backup_directory")
            }
        case "pool.endBackupAccess":
            if let url = backupAccesses.removeValue(forKey: try args.string("token")) { url.stopAccessingSecurityScopedResource() }
            return nil
        case "pool.backupBookmark":
            let url = URL(fileURLWithPath: try args.string("path"), isDirectory: true)
            guard let bookmark = try? url.bookmarkData(options: .withSecurityScope) else { return nil }
            return FlutterStandardTypedData(bytes: bookmark)
        case "pool.openBackupDirectory":
            guard let bookmark = args["bookmark"] as? FlutterStandardTypedData else { return nil }
            var stale = false
            guard let url = try? URL(
                resolvingBookmarkData: bookmark.data, options: [.withSecurityScope, .withoutUI],
                relativeTo: nil, bookmarkDataIsStale: &stale
            ), url.startAccessingSecurityScopedResource() else { return nil }
            let token = UUID().uuidString
            backupDirectoryAccess[token] = url
            var access: [String: Any] = ["path": url.path, "token": token]
            if stale, let refreshed = try? url.bookmarkData(options: .withSecurityScope) {
                access["bookmark"] = FlutterStandardTypedData(bytes: refreshed)
            }
            return access
        case "pool.closeBackupDirectory":
            backupDirectoryAccess.removeValue(forKey: try args.string("token"))?
                .stopAccessingSecurityScopedResource()
            return nil
        case "pool.device":
            let bytes = try poolPublicKey ?? rememberPublicKey(of: poolDeviceKey())
            return FlutterStandardTypedData(bytes: bytes)
        case "pool.sign":
            guard let message = args["message"] as? FlutterStandardTypedData else { throw WalletDatabaseError() }
            let key = try poolDeviceKey()
            let current = try rememberPublicKey(of: key)
            if let expected = args["public_key"] as? FlutterStandardTypedData, expected.data != current {
                throw WalletDatabaseError("wallet_keychain")
            }
            guard let signature = SecKeyCreateSignature(key, .rsaSignatureMessagePSSSHA256, message.data as CFData, nil) as Data? else {
                throw WalletDatabaseError("wallet_keychain")
            }
            return FlutterStandardTypedData(bytes: signature)
        case "pool.verify":
            guard let key = args["key"] as? FlutterStandardTypedData,
                  let message = args["message"] as? FlutterStandardTypedData,
                  let signature = args["signature"] as? FlutterStandardTypedData else { throw WalletDatabaseError() }
            let attrs: [String: Any] = [
                kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
                kSecAttrKeyClass as String: kSecAttrKeyClassPublic,
            ]
            guard let publicKey = SecKeyCreateWithData(key.data as CFData, attrs as CFDictionary, nil),
                  SecKeyGetBlockSize(publicKey) >= 384 else { return false }
            return SecKeyVerifySignature(publicKey, .rsaSignatureMessagePSSSHA256, message.data as CFData, signature.data as CFData, nil)
        case "pool.localPlatforms":
            let service = try args.string("service")
            return try query("""
                SELECT platform FROM pool_seeds WHERE service = ?
                UNION SELECT platform FROM pool_snapshots WHERE service = ?
                ORDER BY platform
                """, [service, service]).map { try $0.string("platform") }
        case "pool.inventoryOverview":
            return try query("""
                WITH scopes AS (
                    SELECT json_extract(value, '$.service') AS service,
                           json_extract(value, '$.platform') AS platform
                    FROM json_each(?)
                )
                SELECT t.service,t.platform,
                       coalesce(i.inventory,json_extract(s.payload,'$.inventory')) AS inventory,
                       coalesce(i.checked_at,json_extract(s.payload,'$.inventory_checked_at'),
                                json_extract(s.payload,'$.health_checked_at'),
                                json_extract(s.payload,'$.synced_at')) AS checked_at
                FROM scopes t
                LEFT JOIN pool_inventory i ON i.service=t.service AND i.platform=t.platform
                LEFT JOIN pool_snapshots s ON s.service=t.service AND s.platform=t.platform
                WHERE i.inventory IS NOT NULL OR json_valid(s.payload)
                """, [try args.string("scopes")])
        default:
            break
        }

        let service = try args.string("service")
        let platform = try args.string("platform")
        let scope = [service, platform]
        switch method {
        case "pool.active":
            return try query("SELECT id,mnemonic,bsc_next,tron_next FROM pool_seeds WHERE service=? AND platform=? AND active=1", scope).first
        case "pool.hasSeed":
            return try !query("SELECT 1 FROM pool_seeds WHERE service=? AND platform=? AND active=1", scope).isEmpty
        case "pool.backupRevision":
            // Seeds and batches in a platform are append-only. A new batch and
            // its derivation cursor commit in the same SQLite transaction.
            return try query("""
                SELECT (SELECT count(*) FROM pool_seeds WHERE service=? AND platform=?) || '/' ||
                    count(b.id) || '/' || coalesce(max(b.rowid),0) AS revision
                FROM pool_batches b JOIN pool_seeds s ON s.id=b.seed WHERE s.service=? AND s.platform=?
                """, scope + scope).first?["revision"]
        case "pool.seedSummaries":
            return try query("""
                SELECT id,active,bsc_next,tron_next FROM pool_seeds
                WHERE service=? AND platform=? ORDER BY active DESC,rowid DESC
                """, scope)
        case "pool.exportMnemonic":
            return try query("""
                SELECT mnemonic FROM pool_seeds WHERE service=? AND platform=? AND id=?
                """, scope + [try args.string("seed_id")]).first?["mnemonic"]
        case "pool.create":
            try insertPoolSeed(args, service, platform, active: true)
        case "pool.generate":
            let column: String
            switch try args.string("chain") {
            case "bsc": column = "bsc_next"
            case "tron": column = "tron_next"
            default: throw WalletDatabaseError()
            }
            let first = try args.int("first_index")
            let count = try args.int("count")
            let seed = try args.string("seed")
            guard (1...1000).contains(count), first >= 0, first <= 0x80000000 - count else { throw WalletDatabaseError() }
            try transaction {
                let bind: [Any?] = [first + count, seed, service, platform, first]
                try execute("UPDATE pool_seeds SET \(column)=? WHERE id=? AND service=? AND platform=? AND active=1 AND \(column)=?", bind)
                guard try integer("SELECT changes() AS value") == 1 else { throw WalletDatabaseError("wallet_changed") }
                try insertPoolBatch(args, backedUp: false)
            }
        case "pool.list":
            return try query("""
                SELECT b.id,b.chain,b.backed_up,b.uploaded,
                    CASE WHEN json_valid(b.payload) THEN json_array_length(b.payload, '$.addresses') END AS address_count
                FROM pool_batches b JOIN pool_seeds s ON s.id=b.seed
                WHERE s.service=? AND s.platform=? ORDER BY b.rowid DESC
                """, scope)
        case "pool.batch":
            return try query("""
                SELECT b.*,s.service,s.platform FROM pool_batches b JOIN pool_seeds s ON s.id=b.seed
                WHERE s.service=? AND s.platform=? AND b.id=?
                """, scope + [try args.string("id")]).first
        case "pool.backup":
            return [
                "seeds": try query("SELECT id,mnemonic,identity,bsc_next,tron_next FROM pool_seeds WHERE service=? AND platform=? ORDER BY id", scope),
                "batches": try query("""
                    SELECT b.id,b.seed,b.chain,b.first_index,b.payload FROM pool_batches b JOIN pool_seeds s ON s.id=b.seed
                    WHERE s.service=? AND s.platform=? ORDER BY b.rowid
                    """, scope),
            ]
        case "pool.markBackedUp", "pool.markUploaded":
            let column = method == "pool.markBackedUp" ? "backed_up" : "uploaded"
            let ids = try args.records("ids")
            try transaction {
                for item in ids {
                    try execute("""
                        UPDATE pool_batches SET \(column)=1 WHERE id=? AND seed IN
                        (SELECT id FROM pool_seeds WHERE service=? AND platform=?)
                        """, [try item.string("id"), service, platform])
                }
                if method == "pool.markUploaded", args["sync_addresses"] as? Bool == true {
                    try execute("""
                        UPDATE pool_snapshots SET payload=json_set(payload,'$.address_sync_pending',json('true'))
                        WHERE service=? AND platform=?
                        """, scope)
                }
            }
        case "pool.restore":
            try transaction {
                guard try query("SELECT id FROM pool_seeds WHERE service=? AND platform=?", scope).isEmpty else {
                    throw WalletDatabaseError("wallet_changed")
                }
                for seed in try args.records("seeds") { try insertPoolSeed(seed, service, platform, active: false) }
                for batch in try args.records("batches") { try insertPoolBatch(batch, backedUp: true) }
                guard let active = args["active"] as? [String: Any] else { throw WalletDatabaseError() }
                try insertPoolSeed(active, service, platform, active: true)
            }
        case "pool.snapshot":
            return try query("SELECT payload FROM pool_snapshots WHERE service=? AND platform=?", scope).first?["payload"]
        case "pool.needsAddressSync":
            return try !query("""
                SELECT 1 FROM pool_snapshots WHERE service=? AND platform=?
                AND json_extract(payload,'$.address_sync_pending')=1
                """, scope).isEmpty
        case "pool.saveSnapshot":
            try transaction {
                try execute("""
                    INSERT INTO pool_snapshots(service,platform,payload) VALUES (?,?,?)
                    ON CONFLICT(service,platform) DO UPDATE SET payload=excluded.payload
                    """, scope + [try args.string("payload")])
                if let inventory = args["inventory"] as? String,
                   let checkedAt = args["checked_at"] as? String {
                    try savePoolInventory(scope, inventory, checkedAt)
                }
            }
        case "pool.saveInventory":
            try savePoolInventory(scope, args.string("inventory"), args.string("checked_at"))
        case "pool.logStart":
            var id = 0
            try transaction {
                try execute("""
                    INSERT INTO pool_sync_runs(service,platform,operation,batch_id,started_at) VALUES (?,?,?,?,?)
                    """, scope + [try args.string("operation"), args["batch_id"] as? String, try args.string("started_at")])
                id = try integer("SELECT last_insert_rowid() AS value")
                try execute("""
                    DELETE FROM pool_sync_runs WHERE id IN (
                        SELECT id FROM pool_sync_runs WHERE service=? AND platform=? ORDER BY id DESC LIMIT -1 OFFSET 200
                    )
                    """, scope)
            }
            return id
        case "pool.logEvent":
            let payload = try args.string("payload")
            guard payload.utf8.count <= 2048 else { throw WalletDatabaseError() }
            try execute("""
                INSERT INTO pool_sync_events(run_id,payload)
                SELECT id,? FROM pool_sync_runs WHERE service=? AND platform=? AND id=? AND outcome='started'
                """, [payload] + scope + [try args.int("id")])
        case "pool.logFinish":
            try execute("""
                UPDATE pool_sync_runs SET outcome=?,elapsed_ms=?,error_code=?
                WHERE service=? AND platform=? AND id=? AND outcome='started'
                """, [try args.string("outcome"), try args.int("elapsed_ms"), args["error_code"] as? String]
                    + scope + [try args.int("id")])
        case "pool.logRuns":
            return try query("""
                SELECT id,operation,batch_id,started_at,outcome,elapsed_ms,error_code
                FROM pool_sync_runs WHERE service=? AND platform=? AND id<? ORDER BY id DESC LIMIT 21
                """, scope + [try args.int("before")])
        case "pool.logEvents":
            return try query("""
                SELECT e.payload FROM pool_sync_events e JOIN pool_sync_runs r ON r.id=e.run_id
                WHERE r.service=? AND r.platform=? AND r.id=? ORDER BY e.id
                """, scope + [try args.int("id")]).map { try $0.string("payload") }
        default:
            throw WalletDatabaseError()
        }
        return nil
    }

    func call(
        _ method: String,
        _ arguments: [String: Any],
        mnemonicExportAuthenticated: Bool = false
    ) throws -> Any? {
        guard method != "pool.exportMnemonic" || mnemonicExportAuthenticated else {
            throw WalletDatabaseError("seed_auth_failed")
        }
        let userRequested = method == "storage.authorize"
        let checkingStorage = userRequested || method == "storage.status" || method == "storage.retry"
        let automaticPrompt = checkingStorage && arguments["authorize"] as? Bool == true && !requestedKeychainAccess
        let prompt = userRequested || automaticPrompt ? KeychainPrompt() : nil
        let opening = handle == nil
        try open(prompt: prompt)
        if !storageReady && (opening || prompt != nil || method == "storage.retry") {
            // A click to open a closed database must not ask about an unrelated legacy item.
            try migrateStorage(prompt: userRequested && opening ? nil : prompt)
        }
        let pending = try pendingStorageNames()
        let walletAvailable = try storageReady || integer("SELECT migrated AS value FROM state") != 0
        let omniAvailable = !pending.contains(where: Self.isOmniSetupItem)
        if checkingStorage {
            NSLog("Wallet storage check completed, pending legacy items: %ld", pending.count)
            return ["pending": pending, "can_authorize": !requestedKeychainAccess,
                    "wallet_available": walletAvailable, "omni_available": omniAvailable] as [String: Any]
        }
        if method.hasPrefix("storage.") {
            let name = try arguments.string("key")
            guard name.hasPrefix("stone_wallet.") else { throw WalletDatabaseError() }
            switch method {
            case "storage.read":
                guard let data = try storedBytes(name) else { return nil }
                guard let value = String(data: data, encoding: .utf8) else { throw WalletDatabaseError("wallet_legacy_invalid") }
                return value
            case "storage.write":
                try storeBytes(Data(try arguments.string("value").utf8), for: name)
            case "storage.delete":
                try storeBytes(nil, for: name)
            default: throw WalletDatabaseError()
            }
            return nil
        }
        guard walletAvailable else { throw WalletDatabaseError("wallet_legacy_pending") }
        if method.hasPrefix("pool.") {
            guard omniAvailable else { throw WalletDatabaseError("wallet_legacy_pending") }
            return try poolCall(method, arguments)
        }
        if method.hasPrefix("funds.") { return try fundsCall(method, arguments) }
        switch method {
        case "recovery.export":
            let data = Data(try arguments.string("payload").utf8)
            guard data.count <= 65536 else { throw WalletDatabaseError() }
            let url = URL(fileURLWithPath: try arguments.string("path"))
            try data.write(to: url, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
            return nil
        case "recovery.list":
            return try query("SELECT payload FROM recovery_tasks ORDER BY updated_at DESC, id DESC LIMIT 50").map { try $0.string("payload") }
        case "recovery.save":
            let payload = try arguments.string("payload")
            guard payload.utf8.count <= 65536 else { throw WalletDatabaseError() }
            try execute("""
                INSERT INTO recovery_tasks(id,payload,updated_at) VALUES (?,?,?)
                ON CONFLICT(id) DO UPDATE SET payload=excluded.payload,updated_at=excluded.updated_at
                """, [try arguments.string("id"), payload, try arguments.int("updated_at")])
            return nil
        case "needsMigration":
            return try integer("SELECT migrated AS value FROM state") == 0
        case "migrate":
            try migrate(arguments)
            return nil
        case "summary":
            return try summary()
        case "initialNetwork":
            return try query("SELECT pending_network FROM state").first?["pending_network"]
        case "ackInitialNetwork":
            try execute("UPDATE state SET pending_network = NULL WHERE pending_network = ?", [try arguments.int("id")])
            return nil
        case "allGroups":
            return try query("SELECT id FROM wallet_groups ORDER BY sequence").map {
                try group($0.string("id"), includeSecret: true)
            }
        case "firstMnemonic":
            guard let row = try query("SELECT id FROM wallet_groups WHERE kind = 'mnemonic' ORDER BY sequence LIMIT 1").first else {
                return nil
            }
            return try group(row.string("id"), includeSecret: true)
        case "addMnemonic":
            try addMnemonic(arguments)
            return try summary()
        case "addPrivate":
            return try addPrivate(arguments)
        case "derive":
            return try derive(arguments)
        case "addDerived":
            try addDerived(arguments)
            return try summary()
        case "select":
            try select(arguments.string("id"))
            return try summary()
        case "rename":
            try rename(arguments)
            return try summary()
        case "walletPage":
            return try walletPage(arguments)
        case "managementPage":
            return try managementPage(arguments)
        case "managementGroup":
            return try managementGroup(arguments.string("id"))
        case "accountPage":
            let id = try arguments.string("id")
            let after = arguments["after"] as? Int ?? -1
            return try query("SELECT * FROM accounts WHERE group_id = ? AND account_index > ? ORDER BY account_index LIMIT 51", [id, after])
        case "platformPage":
            return try query("SELECT DISTINCT platform FROM aliases WHERE platform > ? COLLATE NOCASE ORDER BY platform COLLATE NOCASE LIMIT 51", [arguments["after"] as? String ?? ""])
        case "prepareRemoval":
            return try prepareRemoval(arguments)
        case "removalPage":
            return try removalPage(arguments)
        case "cancelRemoval":
            try cancelRemoval(arguments.string("token"))
            return nil
        case "commitRemoval":
            try commitRemoval(arguments.string("token"))
            return try summary()
        case "saveBalance":
            return try saveBalance(arguments)
        case "balanceDetails":
            return try query("SELECT * FROM balance_cache WHERE account_id IN (SELECT id FROM accounts WHERE group_id = ? AND account_index > ? ORDER BY account_index LIMIT 50) ORDER BY account_id, network_id", [try arguments.string("id"), arguments["after"] as? Int ?? -1])
        case "aliasPage":
            return try query("""
                SELECT id, platform, uid FROM aliases WHERE group_id = ? AND id > ?
                ORDER BY id LIMIT ?
                """, [try arguments.string("id"), try arguments.int("after"), 51])
        case "beginPreview":
            try transaction {
                try clearPreview()
                try execute("""
                    INSERT INTO preview (id, session, revision, account_name) SELECT 1, ?, revision, ? FROM state
                    """, [try arguments.string("session"), try arguments.string("accountName")])
            }
            return nil
        case "stage":
            try stage(arguments)
            return nil
        case "finishPreview":
            let session = try arguments.string("session")
            try requirePreview(session)
            try execute("UPDATE preview SET ready = 1 WHERE session = ?", [session])
            return try query("SELECT status, count(*) AS count FROM preview_rows GROUP BY status")
        case "previewPage":
            try requirePreview(arguments.string("session"), ready: true, current: false)
            let after = try arguments.int("after")
            if let status = arguments["status"] as? String {
                return try query("""
                    SELECT * FROM preview_rows WHERE status = ? AND source_line > ? ORDER BY source_line LIMIT 51
                    """, [status, after])
            }
            return try query("SELECT * FROM preview_rows WHERE source_line > ? ORDER BY source_line LIMIT 51", [after])
        case "commitPreview":
            return try commit(arguments.string("session"))
        case "cancelPreview":
            let session = try arguments.string("session")
            if try !query("SELECT 1 FROM preview WHERE session = ?", [session]).isEmpty {
                try transaction { try clearPreview() }
            }
            return nil
        default:
            throw WalletDatabaseError()
        }
    }

    private func migrate(_ args: [String: Any]) throws {
        try transaction {
            guard try integer("SELECT migrated AS value FROM state") == 0 else { return }
            for record in try args.records("groups") {
                // Preserve even historical duplicates. Only the first wallet becomes the deduplication target.
                try insertGroup(record, keepDuplicate: true)
            }
            let selected = args["activeId"] as? String
            let valid = try selected.flatMap { try account($0, includeSecret: false) }
            let active = valid == nil ? try firstAccountID() : selected
            try execute("UPDATE state SET migrated = 1, active_id = ? WHERE id = 1", [active])
        }
    }

    private func summary() throws -> [String: Any] {
        guard var result = try query("SELECT groups_count, accounts_count, private_count, active_id FROM state").first else {
            throw WalletDatabaseError()
        }
        if let active = result["active_id"] as? String {
            guard let selected = try account(active, includeSecret: true) else { throw WalletDatabaseError() }
            result["selected"] = selected
        }
        return result
    }

    private func account(_ id: String, includeSecret: Bool) throws -> [String: Any]? {
        let columns = includeSecret ? ", g.secret" : ""
        return try query("""
            SELECT a.*, g.name AS group_name, g.kind, g.network_id \(columns),
              (SELECT count(*) FROM accounts WHERE group_id = g.id) AS group_count
            FROM accounts a JOIN wallet_groups g ON g.id = a.group_id WHERE a.id = ?
            """, [id]).first
    }

    private func firstAccountID() throws -> String? {
        try query("""
            SELECT a.id FROM wallet_groups g JOIN accounts a ON a.group_id = g.id
            WHERE a.account_index = 0 ORDER BY g.sequence LIMIT 1
            """).first?["id"] as? String
    }

    private func group(_ id: String, includeSecret: Bool = false) throws -> [String: Any] {
        let columns = includeSecret ? ", secret" : ""
        guard var row = try query("""
            SELECT id, name, kind, network_id, sequence, next_account_index \(columns),
              (SELECT count(*) FROM accounts WHERE group_id = wallet_groups.id) AS account_count,
              EXISTS(SELECT 1 FROM aliases WHERE group_id = wallet_groups.id) AS has_aliases
            FROM wallet_groups WHERE id = ?
            """, [id]).first else { throw WalletDatabaseError() }
        let entries = try query("SELECT * FROM accounts WHERE group_id = ? ORDER BY account_index", [id])
        row["accounts"] = entries
        if row["kind"] as? String == "mnemonic", let defaults = try? derivationDefaults(entries, nextIndex: row["next_account_index"] as? Int) {
            row.merge(defaults) { _, value in value }
        }
        return row
    }

    private func insertGroup(_ record: [String: Any], keepDuplicate: Bool = false) throws {
        let id = try record.string("id")
        let kind = try record.string("kind")
        let name = try record.string("name")
        let network = record["network_id"] as? Int
        var identity = record["identity"] as? String
        if keepDuplicate, let identityValue = identity, let network,
           try !query("SELECT 1 FROM wallet_groups WHERE network_id = ? AND identity = ?", [network, identityValue]).isEmpty {
            identity = nil
        }
        try execute("""
            INSERT INTO wallet_groups (id, name, kind, secret, network_id, identity) VALUES (?, ?, ?, ?, ?, ?)
            """, [id, name, kind, try record.string("secret"), network, identity])
        try term(name, group: id, index: -1)
        for entry in try record.records("accounts") {
            try insertAccount(entry, group: id)
        }
        try execute("UPDATE wallet_groups SET next_account_index = max(?, (SELECT coalesce(max(account_index), 0) + 1 FROM accounts WHERE group_id = ?)) WHERE id = ?", [record["nextAccountIndex"] as? Int ?? 1, id, id])
        try execute("""
            UPDATE state SET groups_count = groups_count + 1, private_count = private_count + ? WHERE id = 1
            """, [kind == "privateKey" ? 1 : 0])
    }

    private func insertAccount(_ entry: [String: Any], group id: String) throws {
        let index = try entry.int("account_index")
        let name = try entry.string("name")
        let evm = try entry.string("evm")
        let tron = try entry.string("tron")
        try execute("""
            INSERT INTO accounts (id, group_id, account_index, name, evm, tron, evm_path, tron_path, legacy_address_mode)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, ["\(id):\(index)", id, index, name, evm, tron, entry["evm_path"] as? String, entry["tron_path"] as? String, entry["legacy_address_mode"] as? Int ?? 0])
        try term(name, group: id, index: index)
        try term(evm, group: id, index: index)
        try term(tron, group: id, index: index)
        try execute("UPDATE state SET accounts_count = accounts_count + 1 WHERE id = 1")
    }

    private func term(_ text: String, group id: String, index: Int) throws {
        try execute("INSERT OR IGNORE INTO search_terms VALUES (?, ?, ?)", [text.lowercased(), id, index])
    }

    private func addMnemonic(_ record: [String: Any]) throws {
        try transaction {
            let identity = try record.string("identity")
            let duplicate = try query("""
                SELECT id FROM wallet_groups WHERE kind = 'mnemonic' AND identity = ? ORDER BY sequence LIMIT 1
                """, [identity]).first
            let id: String
            if let duplicate { id = try duplicate.string("id") }
            else {
                id = try record.string("id")
                try insertGroup(record)
            }
            try setActive("\(id):0")
        }
    }

    private func addPrivate(_ args: [String: Any]) throws -> [String] {
        try transaction {
            var results: [String] = []
            var added = 0
            let groups = try args.records("groups")
            let gasWallet = args["gasWallet"] as? String
            guard let names = args["names"] as? [String], names.count == groups.count,
                  gasWallet == nil || (groups.count == 1 && args["select"] as? Bool == false) else {
                throw WalletDatabaseError()
            }
            for var record in groups {
                let exists = try query("SELECT 1 FROM wallet_groups WHERE network_id = ? AND identity = ?", [
                    try record.int("network_id"), try record.string("identity")
                ])
                if !exists.isEmpty { results.append("duplicate"); continue }
                let name = names[added]
                guard !name.isEmpty, name.utf16.count <= 64 else {
                    results.append("invalid_name")
                    continue
                }
                record["name"] = name
                try insertGroup(record)
                if let gasWallet {
                    try writeFundRecord("gas_wallet", id: String(try record.int("network_id")),
                                        payload: gasWallet, time: try args.int("gasWalletTime"))
                }
                let hasActive = try query("SELECT active_id FROM state").first?["active_id"] != nil
                if args["select"] as? Bool == true || !hasActive {
                    try setActive("\(record.string("id")):0")
                } else {
                    try changed()
                }
                results.append("new")
                added += 1
            }
            return results
        }
    }

    private func derivationDefaults(_ entries: [[String: Any]], nextIndex: Int? = nil) throws -> [String: Any] {
        let next = max(nextIndex ?? 0, try entries.map { try $0.int("account_index") }.max().map { $0 + 1 } ?? 0)
        guard next < 0x80000000 else { throw WalletDatabaseError("derive_index") }
        var result: [String: Any] = ["next_index": next]
        for (column, coin) in [("evm_path", 60), ("tron_path", 195)] {
            let used = try Set(entries.map { entry in
                if let path = entry[column] as? String { return path }
                let index = try entry.int("account_index")
                return "m/44'/\(coin)'/0'/0/\(index)"
            })
            var index = next
            while used.contains("m/44'/\(coin)'/0'/0/\(index)") {
                index += 1
                guard index < 0x80000000 else { throw WalletDatabaseError("derive_index") }
            }
            result["next_" + column] = "m/44'/\(coin)'/0'/0/\(index)"
        }
        return result
    }

    private func derive(_ args: [String: Any]) throws -> [String: Any] {
        let id = try args.string("id")
        guard var row = try query("SELECT secret, next_account_index AS next_index FROM wallet_groups WHERE kind = 'mnemonic' AND id = ?", [id]).first else {
            throw WalletDatabaseError("derive_kind")
        }
        let entries = try query("SELECT account_index, evm_path, tron_path FROM accounts WHERE group_id = ?", [id])
        row.merge(try derivationDefaults(entries, nextIndex: row["next_index"] as? Int)) { _, value in value }
        return row
    }

    private func addDerived(_ args: [String: Any]) throws {
        try transaction {
            let id = try args.string("id")
            guard let entry = args["account"] as? [String: Any],
                  try derive(args).int("next_index") == entry.int("account_index") else {
                throw WalletDatabaseError("wallet_changed")
            }
            let evm = try entry.string("evm")
            let tron = try entry.string("tron")
            guard try query("SELECT 1 FROM accounts WHERE group_id = ? AND (evm = ? COLLATE NOCASE OR tron = ?) LIMIT 1", [id, evm, tron]).isEmpty else {
                throw WalletDatabaseError("derive_duplicate")
            }
            try insertAccount(entry, group: id)
            try execute("UPDATE wallet_groups SET next_account_index = ? WHERE id = ?", [try entry.int("account_index") + 1, id])
            try setActive("\(id):\(entry.int("account_index"))")
        }
    }

    private func select(_ id: String) throws {
        guard try account(id, includeSecret: false) != nil else { throw WalletDatabaseError("account_missing") }
        try setActive(id)
    }

    private func setActive(_ id: String) throws {
        try execute("UPDATE state SET active_id = ?, revision = revision + 1 WHERE id = 1", [id])
    }

    private func changed() throws {
        try execute("UPDATE state SET revision = revision + 1 WHERE id = 1")
    }

    private func rename(_ args: [String: Any]) throws {
        let id = try args.string("id")
        let name = try args.string("name")
        try transaction {
            if args["account"] as? Bool == true {
                guard let row = try account(id, includeSecret: false) else { throw WalletDatabaseError("account_missing") }
                let group = try row.string("group_id")
                let index = try row.int("account_index")
                try execute("UPDATE accounts SET name = ? WHERE id = ?", [name, id])
                try execute("DELETE FROM search_terms WHERE group_id = ? AND account_index = ?", [group, index])
                try term(name, group: group, index: index)
                try term(row.string("evm"), group: group, index: index)
                try term(row.string("tron"), group: group, index: index)
            } else {
                guard try !query("SELECT 1 FROM wallet_groups WHERE id = ?", [id]).isEmpty else {
                    throw WalletDatabaseError("wallet_missing")
                }
                try execute("UPDATE wallet_groups SET name = ? WHERE id = ?", [name, id])
                try execute("DELETE FROM search_terms WHERE group_id = ? AND account_index = -1", [id])
                try term(name, group: id, index: -1)
            }
            try changed()
        }
    }

    private func walletPage(_ args: [String: Any]) throws -> [[String: Any]] {
        let prefix = try args.string("query").lowercased()
        if prefix.isEmpty {
            let after = args["sequence"] as? Int ?? 0
            return try query("SELECT id FROM wallet_groups WHERE sequence > ? ORDER BY sequence LIMIT 51", [after]).map {
                try group($0.string("id"))
            }
        }

        let pattern = prefix.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "%", with: "\\%")
            .replacingOccurrences(of: "_", with: "\\_") + "%"
        let afterTerm = args["term"] as? String ?? ""
        let afterGroup = args["group"] as? String ?? ""
        // Keep only the first matching term per wallet before applying LIMIT.
        let matches = try query("""
            SELECT s.term, s.group_id FROM search_terms s
            WHERE s.term LIKE ? ESCAPE '\\' AND (s.term, s.group_id) > (?, ?)
              AND NOT EXISTS (
                SELECT 1 FROM search_terms t
                WHERE t.group_id = s.group_id AND t.term LIKE ? ESCAPE '\\'
                  AND (t.term, t.account_index) < (s.term, s.account_index)
              )
            ORDER BY s.term, s.group_id LIMIT 51
            """, [pattern, afterTerm, afterGroup, pattern])
        return try matches.map { match in
            let id = try match.string("group_id")
            var row = try group(id)
            row["term"] = match["term"]
            if try row.string("kind") == "mnemonic" {
                let indices = try query("""
                    SELECT DISTINCT account_index FROM search_terms
                    WHERE group_id = ? AND term LIKE ? ESCAPE '\\'
                    """, [id, pattern]).map { try $0.int("account_index") }
                if !indices.contains(-1), let entries = row["accounts"] as? [[String: Any]] {
                    let visible = Set(indices)
                    row["accounts"] = try entries.filter { visible.contains(try $0.int("account_index")) }
                }
            }
            return row
        }
    }

    private func requirePreview(_ session: String, ready: Bool = false, current: Bool = true) throws {
        let row = try query("""
            SELECT p.ready, p.revision = s.revision AS current
            FROM preview p JOIN state s ON s.id = p.id WHERE p.session = ?
            """, [session]).first
        guard let row, !ready || row["ready"] as? Int == 1,
              !current || row["current"] as? Int == 1 else { throw WalletDatabaseError("wallet_changed") }
    }

    private func clearPreview() throws {
        try execute("DELETE FROM preview_rows")
        try execute("DELETE FROM preview_aliases")
        try execute("DELETE FROM preview_wallets")
        try execute("DELETE FROM preview")
    }

    private func stage(_ args: [String: Any]) throws {
        try transaction {
            let session = try args.string("session")
            try requirePreview(session)
            for row in try args.records("rows") {
                let line = try row.int("line")
                var status = try row.string("status")
                let platform = row["platform"] as? String
                let uid = row["uid"] as? String
                let network = row["network"] as? Int
                if status == "valid" {
                    guard let platform, let uid, let network else { throw WalletDatabaseError() }
                    let identity = try row.string("identity")
                    let existing = try query("""
                        SELECT id FROM wallet_groups WHERE network_id = ? AND identity = ?
                        UNION ALL SELECT id FROM preview_wallets WHERE network_id = ? AND identity = ? LIMIT 1
                        """, [network, identity, network, identity]).first
                    let id: String
                    if let existing {
                        id = try existing.string("id")
                        let duplicate = try query("""
                            SELECT 1 FROM aliases WHERE group_id = ? AND platform = ? AND uid = ?
                            UNION ALL SELECT 1 FROM preview_aliases WHERE group_id = ? AND platform = ? AND uid = ? LIMIT 1
                            """, [id, platform, uid, id, platform, uid])
                        status = duplicate.isEmpty ? "alias" : "duplicate"
                    } else {
                        id = UUID().uuidString.lowercased()
                        status = "new"
                        try execute("""
                            INSERT INTO preview_wallets VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                            """, [line, id, "\(platform) · \(uid)", try row.string("secret"), network, identity,
                                  try row.string("evm"), try row.string("tron")])
                    }
                    if status != "duplicate" {
                        try execute("INSERT INTO preview_aliases VALUES (?, ?, ?, ?)", [line, id, platform, uid])
                    }
                }
                try execute("INSERT INTO preview_rows VALUES (?, ?, ?, ?, ?, ?, ?)", [
                    line, status, row["error"], platform, uid, row["address"], network
                ])
            }
        }
    }

    private func commit(_ session: String) throws -> [String: Any] {
        // Keep dirty pages in the cache during the bulk copy. Random index
        // inserts otherwise cause repeated encrypted WAL page spills and reads.
        _ = try query("PRAGMA cache_size = -98304")
        _ = try query("PRAGMA cache_spill = OFF")
        defer {
            _ = try? query("PRAGMA cache_spill = ON")
            _ = try? query("PRAGMA cache_size = -2000")
        }
        return try transaction {
            try requirePreview(session, ready: true)
            let count = try integer("SELECT count(*) AS value FROM preview_wallets")
            let first = try query("SELECT id, network_id FROM preview_wallets ORDER BY source_line LIMIT 1").first
            let wasEmpty = try integer("SELECT groups_count AS value FROM state") == 0
            try execute("""
                INSERT INTO wallet_groups (id, name, kind, secret, network_id, identity)
                SELECT id, name, 'privateKey', secret, network_id, identity FROM preview_wallets ORDER BY source_line
                """)
            try execute("""
                INSERT INTO accounts (id, group_id, account_index, name, evm, tron)
                SELECT w.id || ':0', w.id, 0, p.account_name, w.evm, w.tron
                FROM preview_wallets w CROSS JOIN preview p ORDER BY w.source_line
                """)
            try execute("""
                INSERT INTO aliases (group_id, platform, uid)
                SELECT group_id, platform, uid FROM preview_aliases ORDER BY source_line
                """)
            #if DEBUG
            if failNextCommit {
                failNextCommit = false
                throw WalletDatabaseError()
            }
            #endif
            // Use the same Unicode lowercase function as interactive renames.
            try execute("""
                INSERT OR IGNORE INTO search_terms
                SELECT * FROM (
                SELECT wallet_lower(name), id, -1 FROM preview_wallets
                UNION ALL SELECT wallet_lower(p.account_name), w.id, 0 FROM preview_wallets w CROSS JOIN preview p
                UNION ALL SELECT wallet_lower(evm), id, 0 FROM preview_wallets
                UNION ALL SELECT wallet_lower(tron), id, 0 FROM preview_wallets
                UNION ALL SELECT wallet_lower(platform), group_id, -2 FROM preview_aliases
                UNION ALL SELECT wallet_lower(uid), group_id, -2 FROM preview_aliases
                UNION ALL SELECT wallet_lower(platform || ' · ' || uid), group_id, -2 FROM preview_aliases
                ) ORDER BY 1 COLLATE NOCASE, 2, 3
                """)
            try execute("""
                UPDATE state SET groups_count = groups_count + ?, accounts_count = accounts_count + ?,
                private_count = private_count + ?, revision = revision + 1 WHERE id = 1
                """, [count, count, count])
            if wasEmpty, let first {
                try setActive("\(first.string("id")):0")
                try execute("UPDATE state SET pending_network = ? WHERE id = 1", [try first.int("network_id")])
            }
            // Keep redacted results available for pagination until the panel closes.
            try execute("DELETE FROM preview_aliases")
            try execute("DELETE FROM preview_wallets")
            var result = try summary()
            if wasEmpty, let first { result["initial_network"] = first["network_id"] }
            return result
        }
    }

    private static let managementSchema = [
        "ALTER TABLE wallet_groups ADD COLUMN next_account_index INTEGER NOT NULL DEFAULT 1",
        "CREATE INDEX wallet_network ON wallet_groups(network_id, sequence)",
        "CREATE INDEX wallet_name ON wallet_groups(name COLLATE NOCASE, id)",
        "CREATE INDEX alias_platform ON aliases(platform COLLATE NOCASE, group_id)",
        """
        CREATE TABLE balance_cache (
            account_id TEXT NOT NULL REFERENCES accounts(id), network_id INTEGER NOT NULL,
            amount TEXT, payload TEXT NOT NULL, attempted_at INTEGER NOT NULL,
            updated_at INTEGER, incomplete INTEGER NOT NULL, failed INTEGER NOT NULL,
            PRIMARY KEY(account_id, network_id)
        )
        """,
        """
        CREATE TABLE balance_totals (
            group_id TEXT NOT NULL REFERENCES wallet_groups(id), network_id INTEGER NOT NULL,
            amount TEXT, sort_key TEXT NOT NULL, incomplete INTEGER NOT NULL,
            updated_at INTEGER, attempted_at INTEGER,
            PRIMARY KEY(group_id, network_id)
        )
        """,
        "CREATE INDEX balance_rank ON balance_totals(network_id, sort_key DESC, group_id)",
        "CREATE TABLE removal_state (token TEXT PRIMARY KEY, revision INTEGER NOT NULL, account_id TEXT)",
        "CREATE TABLE removal_targets (token TEXT NOT NULL, group_id TEXT NOT NULL, PRIMARY KEY(token, group_id))",
    ]

    private func managementFilter(_ args: [String: Any]) -> (String, [Any?]) {
        var conditions: [String] = []
        var bindings: [Any?] = []
        let prefix = (args["query"] as? String ?? "").lowercased()
        if !prefix.isEmpty {
            let escaped = prefix.replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "%", with: "\\%")
                .replacingOccurrences(of: "_", with: "\\_") + "%"
            conditions.append("g.id IN (SELECT group_id FROM search_terms WHERE term LIKE ? ESCAPE '\\')")
            bindings.append(escaped)
        }
        if let kind = args["kind"] as? String {
            conditions.append("g.kind = ?")
            bindings.append(kind)
        }
        if let chain = args["chain"] as? Int {
            let enabled = (args["enabled"] as? [Int] ?? []).contains(chain)
            conditions.append(enabled ? "(g.network_id = ? OR g.network_id IS NULL)" : "g.network_id = ?")
            bindings.append(chain)
        }
        if let platform = args["platform"] as? String {
            if platform.isEmpty {
                conditions.append("NOT EXISTS (SELECT 1 FROM aliases p WHERE p.group_id = g.id)")
            } else {
                conditions.append("EXISTS (SELECT 1 FROM aliases p WHERE p.group_id = g.id AND p.platform = ? COLLATE NOCASE)")
                bindings.append(platform)
            }
        }
        return (conditions.isEmpty ? "1" : conditions.joined(separator: " AND "), bindings)
    }

    private func managementGroup(_ id: String) throws -> [String: Any] {
        guard var row = try query("""
            SELECT g.id, g.name, g.kind, g.network_id, g.sequence, g.next_account_index,
              (SELECT count(*) FROM accounts WHERE group_id = g.id) AS account_count,
              EXISTS(SELECT 1 FROM aliases WHERE group_id = g.id) AS has_aliases,
              (SELECT platform FROM aliases WHERE group_id = g.id ORDER BY id LIMIT 1) AS platform
            FROM wallet_groups g WHERE g.id = ?
            """, [id]).first else { throw WalletDatabaseError("wallet_missing") }
        row["accounts"] = try query("SELECT * FROM accounts WHERE group_id = ? ORDER BY account_index LIMIT 1", [id])
        if row["kind"] as? String == "mnemonic" {
            row.merge(try derive(["id": id]).filter { $0.key != "secret" }) { _, value in value }
        }
        return row
    }

    private func managementPage(_ args: [String: Any]) throws -> [String: Any] {
        let (filter, bindings) = managementFilter(args)
        let revision = try integer("SELECT revision AS value FROM state")
        let countKey = filter + bindings.map { String(describing: $0) }.joined(separator: "\u{1f}")
        let count: Int
        if let cached = managementCounts[countKey], cached.revision == revision {
            count = cached.count
        } else {
            count = filter == "1"
                ? try integer("SELECT groups_count AS value FROM state")
                : try query("SELECT count(*) AS value FROM wallet_groups g WHERE \(filter)", bindings).first?["value"] as? Int ?? 0
            if managementCounts.count > 32 { managementCounts.removeAll() }
            managementCounts[countKey] = (revision, count)
        }
        let chain = args["chain"] as? Int ?? 0
        let sort = args["sort"] as? String ?? "value"
        let order: String
        switch sort {
        case "name": order = "g.name COLLATE NOCASE, g.id"
        case "newest": order = "g.sequence DESC, g.id"
        default: order = "coalesce(b.sort_key, '') DESC, g.id"
        }
        let offset = max(0, args["offset"] as? Int ?? 0)
        let matches = try query("""
            SELECT g.id, b.amount, b.incomplete, b.updated_at, b.attempted_at
            FROM wallet_groups g LEFT JOIN balance_totals b ON b.group_id = g.id AND b.network_id = ?
            WHERE \(filter) ORDER BY \(order) LIMIT 51 OFFSET ?
            """, [chain] + bindings + [offset])
        return [
            "total": count,
            "more": matches.count > 50,
            "groups": try matches.prefix(50).map { item -> [String: Any] in
                var row = try managementGroup(item.string("id"))
                for key in ["amount", "incomplete", "updated_at", "attempted_at"] {
                    row[key] = item[key]
                }
                return row
            },
        ]
    }

    private func prepareRemoval(_ args: [String: Any]) throws -> [String: Any] {
        try transaction {
            let token = UUID().uuidString
            let accountID = args["account"] as? String
            try execute("INSERT INTO removal_state SELECT ?, revision, ? FROM state", [token, accountID])
            if let accountID {
                guard let account = try account(accountID, includeSecret: false),
                      try account.int("account_index") > 0,
                      try account.string("kind") == "mnemonic" else {
                    throw WalletDatabaseError("protected_account")
                }
                try execute("INSERT INTO removal_targets VALUES (?, ?)", [token, try account.string("group_id")])
            } else if let ids = args["ids"] as? [String] {
                guard !ids.isEmpty else { throw WalletDatabaseError("wallet_missing") }
                for id in Set(ids) {
                    guard try !query("SELECT 1 FROM wallet_groups WHERE id = ?", [id]).isEmpty else {
                        throw WalletDatabaseError("removal_changed")
                    }
                    try execute("INSERT INTO removal_targets VALUES (?, ?)", [token, id])
                }
            } else {
                let (filter, bindings) = managementFilter(args)
                try execute("INSERT INTO removal_targets SELECT ?, g.id FROM wallet_groups g WHERE \(filter)", [token] + bindings)
                for id in args["excluded"] as? [String] ?? [] {
                    try execute("DELETE FROM removal_targets WHERE token = ? AND group_id = ?", [token, id])
                }
            }
            let groups = try query("SELECT count(*) AS value FROM removal_targets WHERE token = ?", [token]).first?["value"] as? Int ?? 0
            guard groups > 0 else { throw WalletDatabaseError("wallet_missing") }
            let count = accountID == nil
                ? try query("SELECT count(*) AS value FROM accounts WHERE group_id IN (SELECT group_id FROM removal_targets WHERE token = ?)", [token]).first?["value"] as? Int ?? 0
                : 1
            let active = try query("SELECT active_id FROM state").first?["active_id"] as? String
            let containsActive: Bool
            if let accountID { containsActive = active == accountID }
            else {
                containsActive = try !query("SELECT 1 FROM accounts WHERE id = ? AND group_id IN (SELECT group_id FROM removal_targets WHERE token = ?)", [active, token]).isEmpty
            }
            return ["token": token, "wallets": accountID == nil ? groups : 0, "accounts": count, "active": containsActive]
        }
    }

    private func removalPage(_ args: [String: Any]) throws -> [[String: Any]] {
        try query("""
            SELECT g.id, g.name, g.kind, g.network_id, b.amount, b.incomplete
            FROM removal_targets t JOIN wallet_groups g ON g.id = t.group_id
            LEFT JOIN balance_totals b ON b.group_id = g.id AND b.network_id = 0
            WHERE t.token = ? ORDER BY g.sequence LIMIT 51 OFFSET ?
            """, [try args.string("token"), max(0, args["offset"] as? Int ?? 0)])
    }

    private func cancelRemoval(_ token: String) throws {
        try transaction {
            try execute("DELETE FROM removal_targets WHERE token = ?", [token])
            try execute("DELETE FROM removal_state WHERE token = ?", [token])
        }
    }

    private func commitRemoval(_ token: String) throws {
        try transaction {
            guard let preview = try query("""
                SELECT r.account_id FROM removal_state r JOIN state s ON r.revision = s.revision WHERE r.token = ?
                """, [token]).first else { throw WalletDatabaseError("removal_changed") }
            let locked = try query("SELECT source FROM fund_source_locks").compactMap { $0["source"] as? String }
            let targets = try query("SELECT group_id FROM removal_targets WHERE token=?", [token]).compactMap { $0["group_id"] as? String }
            let deletingAccount = preview["account_id"] as? String
            if locked.contains(where: { source in
                if let deletingAccount { return source == "wallet:" + deletingAccount }
                return targets.contains(where: { source.hasPrefix("wallet:" + $0 + ":") })
            }) { throw WalletDatabaseError("fund_source_busy") }
            let accountID = preview["account_id"] as? String
            let target = "SELECT group_id FROM removal_targets WHERE token = ?"
            let fallbackGroup = accountID.flatMap { id in
                try? account(id, includeSecret: false)?["group_id"] as? String
            }
            if let accountID {
                guard let row = try account(accountID, includeSecret: false), try row.int("account_index") > 0 else {
                    throw WalletDatabaseError("protected_account")
                }
                try execute("DELETE FROM balance_cache WHERE account_id = ?", [accountID])
                try execute("DELETE FROM search_terms WHERE group_id = ? AND account_index = ?", [try row.string("group_id"), try row.int("account_index")])
                try execute("DELETE FROM accounts WHERE id = ?", [accountID])
                try refreshTotals(row.string("group_id"))
            } else {
                try execute("DELETE FROM balance_cache WHERE account_id IN (SELECT id FROM accounts WHERE group_id IN (\(target)))", [token])
                for table in ["balance_totals", "aliases", "search_terms", "accounts"] {
                    try execute("DELETE FROM \(table) WHERE group_id IN (\(target))", [token])
                }
                try execute("DELETE FROM wallet_groups WHERE id IN (\(target))", [token])
            }
            let active = try query("SELECT active_id FROM state").first?["active_id"] as? String
            if let active, try account(active, includeSecret: false) == nil {
                let fallback: String?
                if let fallbackGroup { fallback = "\(fallbackGroup):0" }
                else { fallback = try firstAccountID() }
                try execute("UPDATE state SET active_id = ?, pending_network = NULL WHERE id = 1", [fallback])
            }
            try execute("""
                UPDATE state SET
                  groups_count = (SELECT count(*) FROM wallet_groups),
                  accounts_count = (SELECT count(*) FROM accounts),
                  private_count = (SELECT count(*) FROM wallet_groups WHERE kind = 'privateKey'),
                  revision = revision + 1 WHERE id = 1
                """)
            try execute("DELETE FROM removal_targets WHERE token = ?", [token])
            try execute("DELETE FROM removal_state WHERE token = ?", [token])
            #if DEBUG
            if failNextCommit {
                failNextCommit = false
                throw WalletDatabaseError()
            }
            #endif
        }
    }

    /// Adds integer strings in units of 10^-72 without floating-point conversion.
    private func addAmounts(_ a: String, _ b: String) -> String {
        let left = Array(a.utf8.reversed()), right = Array(b.utf8.reversed())
        var carry = 0, output: [UInt8] = []
        for i in 0..<max(left.count, right.count) {
            let sum = (i < left.count ? Int(left[i]) - 48 : 0) +
                (i < right.count ? Int(right[i]) - 48 : 0) + carry
            output.append(UInt8(sum % 10 + 48))
            carry = sum / 10
        }
        if carry > 0 { output.append(UInt8(carry + 48)) }
        return String(decoding: output.reversed(), as: UTF8.self)
    }

    private func refreshTotals(_ id: String) throws {
        let rows = try query("""
            SELECT c.* FROM balance_cache c JOIN accounts a ON a.id = c.account_id WHERE a.group_id = ?
            """, [id])
        let accountCount = try query("SELECT count(*) AS value FROM accounts WHERE group_id = ?", [id]).first?["value"] as? Int ?? 0
        try execute("DELETE FROM balance_totals WHERE group_id = ?", [id])
        let chains = Set(rows.compactMap { $0["network_id"] as? Int })
        for chain in [0] + chains.sorted() {
            let scoped = chain == 0 ? rows : rows.filter { $0["network_id"] as? Int == chain }
            var amount: String?
            for row in scoped {
                if let value = row["amount"] as? String { amount = addAmounts(amount ?? "0", value) }
            }
            let represented = Set(scoped.compactMap { $0["account_id"] as? String }).count
            // Coverage bits match BalanceCoverage in wallet_management.dart.
            var incomplete = represented < accountCount ? 8 : 0
            for row in scoped {
                incomplete |= row["incomplete"] as? Int ?? 1
                if row["failed"] as? Int == 1 { incomplete |= 4 }
            }
            let timestamps = scoped.compactMap { $0["updated_at"] as? Int }
            let attempts = scoped.compactMap { $0["attempted_at"] as? Int }
            let key = amount.map { String(format: "%010d", $0.count) + $0 } ?? ""
            try execute("INSERT INTO balance_totals VALUES (?, ?, ?, ?, ?, ?, ?)", [
                id, chain, amount, key, incomplete,
                timestamps.count == scoped.count ? timestamps.min() : nil, attempts.min(),
            ])
        }
    }

    private func saveBalance(_ args: [String: Any]) throws -> Bool {
        try transaction {
            let id = try args.string("id")
            guard let owner = try account(id, includeSecret: false) else { return false }
            let records = try args.records("records")
            let time = try args.int("time")
            let chains = try records.map { try $0.int("chain") }
            if chains.isEmpty {
                try execute("DELETE FROM balance_cache WHERE account_id = ?", [id])
            } else {
                let placeholders = chains.map { _ in "?" }.joined(separator: ",")
                try execute("DELETE FROM balance_cache WHERE account_id = ? AND network_id NOT IN (\(placeholders))", [id] + chains.map { $0 as Any? })
            }
            for record in records {
                let chain = try record.int("chain")
                let failed = try record.int("failed")
                let rawAmount = record["amount"] as? String
                let amount = rawAmount.map { value -> String in
                    let digits = value.drop(while: { $0 == "0" })
                    return digits.isEmpty ? "0" : String(digits)
                }
                if let amount, amount.isEmpty || !amount.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }) {
                    throw WalletDatabaseError()
                }
                let previous = try query("SELECT * FROM balance_cache WHERE account_id = ? AND network_id = ?", [id, chain]).first
                let keepPrevious = failed != 0 && previous?["updated_at"] != nil
                try execute("INSERT OR REPLACE INTO balance_cache VALUES (?, ?, ?, ?, ?, ?, ?, ?)", [
                    id, chain, keepPrevious ? previous?["amount"] : amount,
                    keepPrevious ? previous?["payload"] : try record.string("payload"),
                    time, keepPrevious ? previous?["updated_at"] : (failed == 0 ? time : nil),
                    try record.int("incomplete"), failed,
                ])
            }
            try refreshTotals(owner.string("group_id"))
            return true
        }
    }

    private func transaction<T>(_ operation: () throws -> T) throws -> T {
        try execute("BEGIN IMMEDIATE")
        do {
            let result = try operation()
            try execute("COMMIT")
            return result
        } catch {
            try? execute("ROLLBACK")
            throw error
        }
    }

    private func integer(_ sql: String) throws -> Int {
        guard let value = try query(sql).first?["value"] as? Int else { throw WalletDatabaseError() }
        return value
    }

    private func statement(_ sql: String, _ bindings: [Any?]) throws -> OpaquePointer {
        let statement: OpaquePointer
        if let cached = statements[sql] {
            statement = cached
        } else {
            var prepared: OpaquePointer?
            let status = sqlite3_prepare_v2(handle, sql, -1, &prepared, nil)
            guard status == SQLITE_OK, let prepared else {
                throw WalletDatabaseError()
            }
            statements[sql] = prepared
            statement = prepared
        }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        for (offset, value) in bindings.enumerated() {
            let index = Int32(offset + 1)
            let status: Int32
            switch value {
            case let value as String:
                status = value.withCString { sqlite3_bind_text(statement, index, $0, Int32(value.utf8.count), transient) }
            case let value as Data:
                status = value.isEmpty ? sqlite3_bind_zeroblob(statement, index, 0) : value.withUnsafeBytes {
                    sqlite3_bind_blob64(statement, index, $0.baseAddress, UInt64($0.count), transient)
                }
            case let value as Int:
                status = sqlite3_bind_int64(statement, index, Int64(value))
            case nil, is NSNull:
                status = sqlite3_bind_null(statement, index)
            default:
                reset(statement)
                throw WalletDatabaseError()
            }
            guard status == SQLITE_OK else { reset(statement); throw WalletDatabaseError() }
        }
        return statement
    }

    private func registerLowercase() throws {
        let status = sqlite3_create_function_v2(
            handle, "wallet_lower", 1, SQLITE_UTF8 | SQLITE_DETERMINISTIC, nil,
            { context, _, values in
                guard let value = values?[0], let bytes = sqlite3_value_text(value) else {
                    sqlite3_result_null(context)
                    return
                }
                let count = Int(sqlite3_value_bytes(value))
                let text = String(decoding: UnsafeBufferPointer(start: bytes, count: count), as: UTF8.self).lowercased()
                let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
                text.withCString { sqlite3_result_text(context, $0, Int32(text.utf8.count), transient) }
            }, nil, nil, nil
        )
        guard status == SQLITE_OK else { throw WalletDatabaseError() }
    }

    private func reset(_ statement: OpaquePointer) {
        sqlite3_reset(statement)
        sqlite3_clear_bindings(statement)
    }

    private func execute(_ sql: String, _ bindings: [Any?] = []) throws {
        let statement = try statement(sql, bindings)
        defer { reset(statement) }
        let status = sqlite3_step(statement)
        guard status == SQLITE_DONE else {
            throw WalletDatabaseError()
        }
    }

    private func query(_ sql: String, _ bindings: [Any?] = []) throws -> [[String: Any]] {
        let statement = try statement(sql, bindings)
        defer { reset(statement) }
        var rows: [[String: Any]] = []
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_DONE: return rows
            case SQLITE_ROW:
                var row: [String: Any] = [:]
                for index in 0..<sqlite3_column_count(statement) {
                    let name = String(cString: sqlite3_column_name(statement, index))
                    switch sqlite3_column_type(statement, index) {
                    case SQLITE_INTEGER: row[name] = Int(sqlite3_column_int64(statement, index))
                    case SQLITE_TEXT:
                        let bytes = sqlite3_column_text(statement, index)!
                        let count = Int(sqlite3_column_bytes(statement, index))
                        row[name] = String(decoding: UnsafeBufferPointer(start: bytes, count: count), as: UTF8.self)
                    case SQLITE_BLOB:
                        if let bytes = sqlite3_column_blob(statement, index) {
                            row[name] = Data(bytes: bytes, count: Int(sqlite3_column_bytes(statement, index)))
                        } else {
                            row[name] = Data()
                        }
                    case SQLITE_NULL: break
                    default: throw WalletDatabaseError()
                    }
                }
                rows.append(row)
            default:
                throw WalletDatabaseError()
            }
        }
    }
}

private extension Dictionary where Key == String, Value == Any {
    func string(_ key: String) throws -> String {
        guard let value = self[key] as? String else { throw WalletDatabaseError() }
        return value
    }

    func int(_ key: String) throws -> Int {
        guard let value = self[key] as? Int else { throw WalletDatabaseError() }
        return value
    }

    func records(_ key: String) throws -> [[String: Any]] {
        guard let value = self[key] as? [[String: Any]] else { throw WalletDatabaseError() }
        return value
    }
}
