import Foundation
import AppKit
import CryptoKit
import FlutterMacOS
import LocalAuthentication
import Security
import ServiceManagement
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
    private var walletKey: SymmetricKey?
    private let backgroundWorker: Bool
    private var backgroundGrantID: String?
    private var backgroundGrantGeneration: String?
    private var backgroundKey: SymmetricKey?
    private var backgroundLock: Int32 = -1
    private var executionLock: Int32 = -1
    private var unlockedLease: Int32 = -1
    private var reportedPresenceStatuses: [String:String] = [:]
    private static let backgroundKeyName = "omni-background-v1"
    private static let backgroundPause = "stone_wallet.automation.paused"
    private static let backgroundActivity = "worker-activity"
    private static let connectionOverview = "omni-background.connection-overview"
    private static let omniProjects = "stone_wallet.v1.omni_projects"
    private static let activityPhases = [
        "refill": ["checkingInventory", "syncingAddresses", "refilling"],
        "sweep": ["reconciling", "checkingCollection", "collecting"],
    ]
    private static let backgroundPlist = "com.example.stoneWallet.omni-worker.plist"

    private static let walletEnvelope = "stone_wallet.security.v1.envelope"
    private static let walletProbe = "stone_wallet.security.v1.native_probe"
    private static let legacyWalletKeys = [
        "stone_wallet.v2.wallet_book", "stone_wallet.v1.mnemonic", "stone_wallet.v1.private_key_wallets",
        "stone_wallet.recovery_tasks.v1"
    ]
    private var lockDescriptor: Int32 = -1
    private var statements: [String: OpaquePointer] = [:]
    private var backupAccesses: [String: URL] = [:]
    private var managementCounts: [String: (revision: Int, count: Int)] = [:]
    private var backupDirectoryAccess: [String: URL] = [:]
    #if DEBUG
    var failNextCommit = false
    #endif

    init(directory: URL, keychainService: String, legacySettingsService: String? = nil,
         keychainLookup: @escaping KeychainLookup = SecItemCopyMatching,
         backgroundWorker: Bool = false) {
        self.directory = directory
        self.keychainService = keychainService
        self.legacySettingsService = legacySettingsService ?? keychainService + ".settings"
        self.keychainLookup = keychainLookup
        self.backgroundWorker = backgroundWorker
    }

    private static func userDatabase(backgroundWorker: Bool, appBundle: Bundle = .main) -> (MacWalletDatabase, Bool) {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let bundle = appBundle.bundleIdentifier ?? "com.example.stoneWallet"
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
        return (MacWalletDatabase(directory: directory, keychainService: service,
                                  legacySettingsService: legacySettingsService, backgroundWorker: backgroundWorker),
                isolatedTestDatabase)
    }

    static func register(with messenger: FlutterBinaryMessenger, backgroundWorker: Bool = false, appBundle: Bundle = .main) {
        let (database, isIsolated) = userDatabase(backgroundWorker: backgroundWorker, appBundle: appBundle)
        let queue = DispatchQueue(label: "asterkeel.wallet-database", qos: .userInitiated)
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
            if backgroundWorker { submit(false); return }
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

    #if DEBUG
    // Used only by the launchd smoke test. Refuse any non-isolated database.
    static func workerTestFixture(_ command: String) throws -> Int {
        let (database, isolated) = userDatabase(backgroundWorker: false)
        guard isolated, database.directory.lastPathComponent.hasPrefix("WalletTest-") else {
            throw WalletDatabaseError("synthetic_database_required")
        }
        let rehearsal = Bundle.main.bundleIdentifier == "com.example.stoneWallet.rehearsal"
        let secret = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"
        let config: [String:String] = [
            "stone_wallet.v1.omni_projects": "{\"version\":1,\"projects\":[]}",
            "stone_wallet.v2.omni_connection.rehearsal": "{\"enabled\":true,\"directory\":\"synthetic-backup\"}",
            "stone_wallet.v1.omni_s3.connection.rehearsal": "{\"bucket\":\"synthetic-bucket\",\"enabled\":true}",
            "stone_wallet.v1.app_preferences": "{\"locale\":\"zh\"}",
        ]
        let key = FlutterStandardTypedData(bytes: Data(repeating: 0x63, count: 32))
        switch command {
        case "rehearsal-seed-legacy":
            guard rehearsal else { throw WalletDatabaseError("synthetic_database_required") }
            _ = try database.call("migrate", ["groups": [[
                "id": "legacy-wallet", "name": "Synthetic wallet", "kind": "mnemonic",
                "secret": secret, "identity": "legacy-wallet-identity",
                "accounts": [[
                    "account_index": 0, "name": "Synthetic account",
                    "evm": "0x1111111111111111111111111111111111111111",
                    "tron": "TMVQGm1qAQYVdetCeGRRkTWYYrLXuHK2HC",
                ]],
            ]], "activeId": "legacy-wallet:0"])
            for (name, value) in config {
                _ = try database.call("storage.write", ["key": name, "value": value])
            }
            _ = try database.call("pool.create", [
                "id": "synthetic-worker-seed", "service": "synthetic", "platform": "synthetic",
                "mnemonic": secret, "identity": "synthetic-worker-identity", "bsc_next": 0, "tron_next": 0,
            ])
        case "rehearsal-upgrade-and-authorize":
            guard rehearsal else { throw WalletDatabaseError("synthetic_database_required") }
            try database.open(prompt: nil)
            if try database.storedBytes(Self.walletEnvelope) == nil {
                _ = try database.call("security.enroll", ["key": key, "envelope": "synthetic"])
            } else {
                _ = try database.call("security.unlock", ["key": key])
            }
            let group = try database.call("summary", [:]) as? [String:Any]
            let account = group?["selected"] as? [String:Any]
            guard group?["groups_count"] as? Int == 1,
                  account?["id"] as? String == "legacy-wallet:0",
                  account?["secret"] as? String == secret,
                  try database.call("funds.poolSeed", [
                      "id": "synthetic-worker-seed", "service": "synthetic", "platform": "synthetic",
                  ]) as? String == secret else { throw WalletDatabaseError("synthetic_wallet_changed") }
            for (name, value) in config {
                guard try database.call("storage.read", ["key": name]) as? String == value else {
                    throw WalletDatabaseError("synthetic_config_changed")
                }
            }
            _ = try database.call("background.put", [
                "id": "refill:smoke", "kind": "refill", "service": "synthetic", "platform": "synthetic",
                "project": config["stone_wallet.v1.omni_projects"]!,
                "settings": ["stone_wallet.v2.omni_connection.rehearsal"],
                "writable": [],
            ])
            _ = try database.call("background.put", [
                "id": "sweep:smoke", "kind": "sweep", "service": "synthetic", "platform": "synthetic",
                "project": config["stone_wallet.v1.omni_projects"]!,
                // No eligible balances, transaction records, sponsors, or provider requests.
                "settings": [], "writable": [], "rule": "smoke", "revision": "synthetic", "sponsors": [],
            ])
            _ = try database.call("background.install", [:])
            _ = try database.call("security.lock", [:])
        case "rehearsal-service-status":
            guard rehearsal, #available(macOS 13.0, *) else {
                throw WalletDatabaseError("background_unavailable")
            }
            return SMAppService.agent(plistName: Self.backgroundPlist).status.rawValue
        case "rehearsal-pause-refill", "rehearsal-pause-sweep":
            guard rehearsal else { throw WalletDatabaseError("synthetic_database_required") }
            let kind = command == "rehearsal-pause-refill" ? "refill" : "sweep"
            _ = try database.call("background.pauseKind", ["kind": kind])
        case "rehearsal-resume":
            guard rehearsal else { throw WalletDatabaseError("synthetic_database_required") }
            _ = try database.call("security.unlock", ["key": key])
            _ = try database.call("background.resumeJobs", [:])
            _ = try database.call("security.lock", [:])
        case "rehearsal-unregister":
            guard rehearsal, #available(macOS 13.0, *) else {
                throw WalletDatabaseError("background_unavailable")
            }
            let service = SMAppService.agent(plistName: Self.backgroundPlist)
            if service.status == .enabled || service.status == .requiresApproval {
                try service.unregister()
            }
        case "prepare":
            _ = try database.call("migrate", ["groups": []])
            let key = FlutterStandardTypedData(bytes: Data(repeating: 0x63, count: 32))
            _ = try database.call("security.enroll", ["key": key, "envelope": "synthetic"])
            _ = try database.call("pool.create", [
                "id": "synthetic-worker-seed", "service": "synthetic", "platform": "synthetic",
                "mnemonic": "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about",
                "identity": "synthetic-worker-identity", "bsc_next": 0, "tron_next": 0,
            ])
            _ = try database.call("background.put", [
                "id": "refill:smoke", "kind": "refill", "service": "synthetic", "platform": "synthetic",
                // No connections or external requests are present in the fixture.
                "project": "{\"version\":1,\"projects\":[]}", "settings": [], "writable": [],
            ])
            _ = try database.call("security.lock", [:])
        case "heartbeat", "rehearsal-heartbeat", "rehearsal-refill-paused", "rehearsal-both-paused":
            do {
                _ = try database.call("summary", [:])
                throw WalletDatabaseError("synthetic_wallet_not_locked")
            } catch let error as WalletDatabaseError where error.code == "wallet_password_locked" {}
            if command != "heartbeat" {
                guard rehearsal else { throw WalletDatabaseError("synthetic_database_required") }
                let refillState = command == "rehearsal-heartbeat" ? "binding_changed" : "paused"
                let sweepState = command == "rehearsal-both-paused" ? "paused" : "ready"
                let rows = try database.query("""
                SELECT min(updated_at) AS updated_at FROM omni_background_status
                WHERE (id='worker' AND status='alive') OR (id='refill:smoke' AND status=?)
                   OR (id='sweep:smoke' AND status=?) HAVING count(*)=3
                """, [refillState, sweepState])
                return rows.first?["updated_at"] as? Int ?? 0
            }
            let rows = try database.query("""
                SELECT min(updated_at) AS updated_at FROM omni_background_status
                WHERE id IN ('worker','refill:smoke') HAVING count(*)=2
                """)
            return rows.first?["updated_at"] as? Int ?? 0
        case "cleanup":
            database.close()
            for account in ["wallet-database-v1", Self.backgroundKeyName] {
                let key: [String:Any] = [
                    kSecClass as String: kSecClassGenericPassword,
                    kSecAttrService as String: database.keychainService,
                    kSecAttrAccount as String: account,
                    kSecAttrSynchronizable as String: false,
                ]
                _ = SecItemDelete(key as CFDictionary)
            }
            if FileManager.default.fileExists(atPath: database.directory.path) {
                try FileManager.default.removeItem(at: database.directory)
            }
        default:
            throw WalletDatabaseError("synthetic_command_invalid")
        }
        return 0
    }
    #endif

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
        if backgroundLock >= 0 { Darwin.close(backgroundLock) }
        backgroundLock = -1
        releaseExecution()
        releaseUnlockedLease()
        backgroundKey = nil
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

            if backgroundWorker {
                backgroundLock = Darwin.open(directory.appendingPathComponent("omni-worker.lock").path, O_CREAT | O_RDWR, 0o600)
                guard backgroundLock >= 0, flock(backgroundLock, LOCK_EX | LOCK_NB) == 0 else {
                    throw WalletDatabaseError("background_already_running")
                }
            } else {
                lockDescriptor = Darwin.open(directory.appendingPathComponent("wallet.lock").path, O_CREAT | O_RDWR, 0o600)
                guard lockDescriptor >= 0, flock(lockDescriptor, LOCK_EX | LOCK_NB) == 0 else {
                    throw WalletDatabaseError()
                }
            }
            let path = directory.appendingPathComponent("wallet.db").path
            let exists = FileManager.default.fileExists(atPath: path)
            guard !backgroundWorker || exists else { throw WalletDatabaseError("background_unavailable") }
            var key = try databaseKey(existingFile: exists, prompt: prompt)
            defer { key.resetBytes(in: key.indices) }
            guard sqlite3_open_v2(path, &handle, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
                throw WalletDatabaseError()
            }
            _ = sqlite3_busy_timeout(handle, 5000)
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
            if backgroundWorker {
                storageReady = version == 8
                guard storageReady,
                      try storedBytes(Self.walletProbe) != nil,
                      try !query("SELECT name FROM sqlite_master WHERE name='omni_background_grants'").isEmpty else {
                    throw WalletDatabaseError("background_unavailable")
                }
                return
            }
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
                for sql in Self.fundsSchema { try execute(sql) }
                try execute("CREATE TABLE IF NOT EXISTS omni_background_grants (id TEXT PRIMARY KEY, service TEXT NOT NULL, platform TEXT NOT NULL, kind TEXT NOT NULL, sealed BLOB NOT NULL)")
                try execute("CREATE TABLE IF NOT EXISTS omni_background_progress (grant_id TEXT NOT NULL, name TEXT NOT NULL, value BLOB NOT NULL, PRIMARY KEY(grant_id,name), FOREIGN KEY(grant_id) REFERENCES omni_background_grants(id) ON DELETE CASCADE)")
                try execute("CREATE TABLE IF NOT EXISTS omni_background_status (id TEXT PRIMARY KEY, status TEXT NOT NULL, updated_at INTEGER NOT NULL)")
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

    private func databaseKey(existingFile: Bool, prompt: KeychainPrompt?, account: String = "wallet-database-v1") throws -> Data {
        let attributes: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: account,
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

    private func protect(_ value: String, context: String) throws -> String {
        guard let walletKey else { return value }
        guard let box = try AES.GCM.seal(Data(value.utf8), using: walletKey,
                                        authenticating: Data(context.utf8)).combined else {
            throw WalletDatabaseError()
        }
        return "ake1:" + box.base64EncodedString()
    }

    private func unprotect(_ value: String, context: String) throws -> String {
        guard value.hasPrefix("ake1:") else {
            guard walletKey == nil else { throw WalletDatabaseError("wallet_protection_invalid") }
            return value
        }
        guard let walletKey,
              let data = Data(base64Encoded: String(value.dropFirst(5))),
              let box = try? AES.GCM.SealedBox(combined: data),
              let decoded = try? AES.GCM.open(box, using: walletKey, authenticating: Data(context.utf8)),
              let result = String(data: decoded, encoding: .utf8) else {
            throw WalletDatabaseError("wallet_protection_invalid")
        }
        return result
    }

    private func cleanLegacySecrets() throws -> Bool {
        guard walletKey != nil, try storedBytes(Self.walletProbe) != nil else {
            throw WalletDatabaseError("wallet_password_locked")
        }
        var clean = true
        for name in Self.legacyWalletKeys {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: legacySettingsService,
                kSecAttrAccount as String: name,
                kSecAttrSynchronizable as String: false,
            ]
            let status = keychainOperation(prompt: nil) { SecItemDelete(query as CFDictionary) }
            clean = clean && (status == errSecSuccess || status == errSecItemNotFound)
        }
        return clean
    }

    private func securityCall(_ method: String, _ args: [String: Any]) throws {
        if method == "security.lock" {
            walletKey = nil
            releaseUnlockedLease()
            try clearPreview()
            return
        }
        guard let data = args["key"] as? FlutterStandardTypedData, data.data.count == 32 else {
            throw WalletDatabaseError("wallet_protection_invalid")
        }
        let candidate = SymmetricKey(data: data.data)
        switch method {
        case "security.unlock":
            guard let probeData = try storedBytes(Self.walletProbe),
                  let probe = String(data: probeData, encoding: .utf8) else {
                throw WalletDatabaseError("wallet_protection_invalid")
            }
            let previous = walletKey
            walletKey = candidate
            do {
                guard try unprotect(probe, context: Self.walletProbe) == Self.walletProbe else {
                    throw WalletDatabaseError("wallet_protection_invalid")
                }
                try acquireUnlockedLease()
            } catch {
                walletKey = previous
                throw error
            }
        case "security.enroll":
            guard storageReady, try storedBytes(Self.walletEnvelope) == nil,
                  try integer("SELECT migrated AS value FROM state") == 1 else {
                throw WalletDatabaseError("wallet_legacy_pending")
            }
            let envelope = try args.string("envelope")
            try acquireUnlockedLease()
            walletKey = candidate
            do {
                try transaction {
                    try clearPreview()
                    let legacyRecoveryKey = "stone_wallet.recovery_tasks.v1"
                    if let data = try storedBytes(legacyRecoveryKey) {
                        guard let records = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
                            throw WalletDatabaseError("wallet_legacy_invalid")
                        }
                        for record in records {
                            let payload = try JSONSerialization.data(withJSONObject: record)
                            guard let text = String(data: payload, encoding: .utf8) else {
                                throw WalletDatabaseError("wallet_legacy_invalid")
                            }
                            try execute("INSERT OR IGNORE INTO recovery_tasks VALUES (?,?,?)",
                                        [try record.string("id"), text, try record.int("updated_at")])
                        }
                    }
                    for (table, column) in [
                        ("wallet_groups", "secret"), ("pool_seeds", "mnemonic"), ("recovery_tasks", "payload")
                    ] {
                        let rows = try query("SELECT id, \(column) FROM \(table)")
                        for row in rows {
                            let id = try row.string("id")
                            let plaintext = try row.string(column)
                            let context = "\(table):\(id)"
                            let sealed = try protect(plaintext, context: context)
                            guard try unprotect(sealed, context: context) == plaintext else {
                                throw WalletDatabaseError("wallet_protection_invalid")
                            }
                            try execute("UPDATE \(table) SET \(column)=? WHERE id=?", [sealed, id])
                        }
                    }
                    for row in try query("SELECT name,value FROM wallet_storage") {
                        let name = try row.string("name")
                        guard Self.isProtectedSetting(name) else { continue }
                        guard let data = row["value"] as? Data,
                              let value = String(data: data, encoding: .utf8) else {
                            throw WalletDatabaseError("wallet_protection_invalid")
                        }
                        let context = "setting:" + name
                        let sealed = try protect(value, context: context)
                        guard try unprotect(sealed, context: context) == value else {
                            throw WalletDatabaseError("wallet_protection_invalid")
                        }
                        try storeBytes(Data(sealed.utf8), for: name)
                    }
                    for name in Self.legacyWalletKeys { try storeBytes(nil, for: name) }
                    let probe = try protect(Self.walletProbe, context: Self.walletProbe)
                    try storeBytes(Data(probe.utf8), for: Self.walletProbe)
                    try storeBytes(Data(envelope.utf8), for: Self.walletEnvelope)
                }
            } catch {
                walletKey = nil
                releaseUnlockedLease()
                throw error
            }
            _ = try? query("PRAGMA wal_checkpoint(TRUNCATE)")
        default:
            throw WalletDatabaseError()
        }
    }

    private func seedRow(_ row: [String: Any]) throws -> [String: Any] {
        var output = row
        let id = try row.string("id")
        if backgroundWorker {
            let grant = try workingGrant()
            guard let seed = (grant["seeds"] as? [String: String])?[id] else {
                throw WalletDatabaseError("background_scope")
            }
            output["mnemonic"] = seed
        } else {
            output["mnemonic"] = try unprotect(row.string("mnemonic"), context: "pool_seeds:\(id)")
        }
        return output
    }

    private static func isProtectedSetting(_ name: String) -> Bool {
        name.contains(".omni_") || name.hasPrefix("stone_wallet.funds.provider_key.")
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
        case "funds.claimRental":
            let id = try args.string("id")
            return try transaction {
                guard let previous = try query("""
                    SELECT json_extract(payload,'$.kind') AS step_kind,
                           json_extract(payload,'$.requestStarted') AS started
                    FROM fund_records WHERE kind='step' AND id=?
                    """, [id]).first, previous["step_kind"] as? String == "rentOrder" else {
                    throw WalletDatabaseError("background_scope")
                }
                if previous["started"] as? Int == 1 { return false }
                let time = try args.int("time")
                try execute("""
                    UPDATE fund_records SET payload=json_set(payload,'$.requestStarted',json('true'),
                        '$.startedAt',?,'$.state','uncertain'),updated_at=?
                    WHERE kind='step' AND id=?
                    """, [time,time,id])
                return true
            }
        case "funds.write":
            try transaction {
                for record in try args.records("records") {
                    let payload = try record.string("payload")
                    if record["kind"] as? String == "step" {
                        let previous = try query("""
                            SELECT json_extract(payload,'$.signed.hash') AS hash,
                                   json_extract(payload,'$.requestStarted') AS started
                            FROM fund_records WHERE kind='step' AND id=?
                            """, [try record.string("id")]).first
                        if let hash = previous?["hash"] as? String {
                            guard let candidate = try query("SELECT json_extract(?,'$.signed.hash') AS hash", [payload]).first?["hash"] as? String,
                                  hash == candidate else { throw WalletDatabaseError("fund_source_busy") }
                        }
                        if previous?["started"] as? Int == 1,
                           try integer("SELECT coalesce(json_extract(?,'$.requestStarted'),0) AS value", [payload]) != 1 {
                            throw WalletDatabaseError("fund_source_busy")
                        }
                    }
                    try writeFundRecord(try record.string("kind"), id: try record.string("id"),
                                        payload: payload, time: try args.int("time"))
                }
                if let batch = args["lock_batch"] as? String {
                    for source in args["sources"] as? [String] ?? [] {
                        let seedPrefix = "pool-seed:"
                        if source.hasPrefix(seedPrefix), source != seedPrefix + "null" {
                            let seed = String(source.dropFirst(seedPrefix.count))
                            guard try !query("SELECT 1 FROM pool_seeds WHERE id=?", [seed]).isEmpty else {
                                throw WalletDatabaseError("fund_source_busy")
                            }
                        }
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
            return try query(
                "SELECT id,mnemonic FROM pool_seeds WHERE id=? AND service=? AND platform=?",
                [try args.string("id"), try args.string("service"), try args.string("platform")]
            ).first.map(seedRow)?["mnemonic"]
        case "funds.poolBatches":
            return try query("SELECT b.rowid AS sequence,b.id,b.chain,b.seed,b.first_index,b.payload,s.service,s.platform FROM pool_batches b JOIN pool_seeds s ON s.id=b.seed WHERE b.rowid>? ORDER BY b.rowid LIMIT 100", [args["after"] as? Int ?? 0])
        default: throw WalletDatabaseError()
        }
    }

    private func scopedKey(create: Bool) throws -> SymmetricKey {
        if let backgroundKey { return backgroundKey }
        var bytes = try databaseKey(existingFile: !create, prompt: nil, account: Self.backgroundKeyName)
        defer { bytes.resetBytes(in: bytes.indices) }
        let result = SymmetricKey(data: bytes)
        backgroundKey = result
        return result
    }

    private func backgroundBytes(_ data: Data, id: String, encrypt: Bool) throws -> Data {
        let key = try scopedKey(create: encrypt && !backgroundWorker)
        let context = Data(("omni-background:" + id).utf8)
        if encrypt, let combined = try AES.GCM.seal(data, using: key, authenticating: context).combined {
            return combined
        }
        return try AES.GCM.open(AES.GCM.SealedBox(combined: data), using: key, authenticating: context)
    }

    private func grant(_ id: String) throws -> [String: Any]? {
        guard let row = try query("SELECT sealed FROM omni_background_grants WHERE id=?", [id]).first,
              let sealed = row["sealed"] as? Data else { return nil }
        let data = try backgroundBytes(sealed, id: id, encrypt: false)
        return try JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    private func workingGrant() throws -> [String: Any] {
        guard let id = backgroundGrantID, let result = try grant(id),
              result["generation"] as? String == backgroundGrantGeneration else {
            throw WalletDatabaseError("background_scope")
        }
        return result
    }

    private var unlockedLeasePath: String {
        directory.appendingPathComponent("wallet-unlocked.lock").path
    }

    private func acquireUnlockedLease() throws {
        if unlockedLease >= 0 { return }
        let fd = Darwin.open(unlockedLeasePath, O_CREAT | O_RDWR, 0o600)
        guard fd >= 0 else { throw WalletDatabaseError() }
        guard flock(fd, LOCK_EX) == 0 else {
            Darwin.close(fd)
            throw WalletDatabaseError()
        }
        unlockedLease = fd
    }

    private func releaseUnlockedLease() {
        if unlockedLease >= 0 { Darwin.close(unlockedLease) }
        unlockedLease = -1
    }

    private func foregroundIsUnlocked() -> Bool {
        let fd = Darwin.open(unlockedLeasePath, O_CREAT | O_RDWR, 0o600)
        guard fd >= 0 else { return true }
        defer { Darwin.close(fd) }
        return flock(fd, LOCK_SH | LOCK_NB) != 0
    }

    private func presenceProject(service: String, platform: String) throws -> [String: Any] {
        guard let data = try storedBytes(Self.omniProjects),
              let value = String(data: data, encoding: .utf8),
              let document = try JSONSerialization.jsonObject(
                with: Data(unprotect(value, context: "setting:" + Self.omniProjects).utf8)
              ) as? [String: Any],
              let projects = document["projects"] as? [[String: Any]],
              let project = projects.first(where: { project in
                guard project["archived"] as? Bool == false,
                      let connection = project["connection"] as? [String: Any],
                      let url = connection["url"] as? String,
                      let fingerprint = connection["fingerprint"] as? String,
                      let platforms = project["platforms"] as? [[String: Any]] else { return false }
                return url + "#" + fingerprint == service &&
                    platforms.contains { $0["code"] as? String == platform }
              }),
              let connection = project["connection"] as? [String: Any],
              let existingKey = try storedBytes(Self.deviceKeyName),
              Self.decodeDeviceKey(existingKey) != nil else {
            throw WalletDatabaseError("background_scope")
        }
        return connection
    }

    private func presenceConnection(_ record: [String: Any]) throws -> [String: Any] {
        guard let document = try JSONSerialization.jsonObject(
            with: Data(record.string("project").utf8)
        ) as? [String: Any],
              let connection = (document["projects"] as? [[String: Any]])?.first?["connection"] as? [String: Any] else {
            throw WalletDatabaseError("background_scope")
        }
        return connection
    }

    private func eligiblePresence(_ id: String) throws -> [String: Any]? {
        guard !foregroundIsUnlocked(), try !isBackgroundPaused("presence"),
              let record = try grant(id), record["kind"] as? String == "presence" else { return nil }
        if try !isBackgroundPaused("refill"),
           try !query("SELECT 1 FROM omni_background_grants WHERE kind='refill' AND service=? AND platform=? LIMIT 1",
                      [record.string("service"), record.string("platform")]).isEmpty {
            return nil
        }
        return record
    }

    private func signPresence(_ args: [String: Any]) throws -> Any? {
        guard let record = try eligiblePresence(args.string("id")),
              let message = args["message"] as? FlutterStandardTypedData,
              message.data.count <= 2048,
              let canonical = String(data: message.data, encoding: .utf8) else {
            throw WalletDatabaseError("background_scope")
        }
        let lines = canonical.components(separatedBy: "\n")
        let connection = try presenceConnection(record)
        let platform = try record.string("platform")
        let body = Data(#"{"state":"monitoring","error_code":""}"#.utf8)
        let digest = SHA256.hash(data: body).map { String(format: "%02x", $0) }.joined()
        guard lines.count == 9, lines[0] == "omnivault-vault-request", lines[1] == "1",
              lines[2] == connection["device"] as? String, lines[4] == "POST",
              let path = URLComponents(string: lines[5]), path.scheme == nil, path.host == nil,
              path.percentEncodedPath == "/internal/v2/vault/health", path.fragment == nil,
              let query = path.percentEncodedQuery,
              URLComponents(string: "?" + query.replacingOccurrences(of: "+", with: "%20"))?.queryItems ==
                [URLQueryItem(name: "platform", value: platform)],
              lines[6] == digest,
              let time = Int64(lines[7]), abs(Date().timeIntervalSince1970 - Double(time)) <= 60,
              lines[8].range(of: "^[a-f0-9]{48}$", options: .regularExpression) != nil,
              let keyData = try storedBytes(Self.deviceKeyName),
              let key = Self.decodeDeviceKey(keyData),
              let signature = SecKeyCreateSignature(key, .rsaSignatureMessagePSSSHA256, message.data as CFData, nil) as Data? else {
            throw WalletDatabaseError("background_scope")
        }
        return FlutterStandardTypedData(bytes: signature)
    }

    private static func pauseKey(_ kind: String) throws -> String {
        guard ["presence", "refill", "sweep"].contains(kind) else {
            throw WalletDatabaseError("background_scope")
        }
        return backgroundPause + "." + kind
    }

    private func isBackgroundPaused(_ kind: String? = nil) throws -> Bool {
        let paused = Data("true".utf8)
        if try storedBytes(Self.backgroundPause) == paused { return true }
        guard let kind else { return false }
        return try storedBytes(Self.pauseKey(kind)) == paused
    }

    private func backgroundServiceStatus() -> String {
        guard #available(macOS 13.0, *) else { return "unavailable" }
        switch SMAppService.agent(plistName: Self.backgroundPlist).status {
        case .enabled: return "enabled"
        case .requiresApproval: return "approval"
        case .notRegistered: return "off"
        case .notFound:
            // A new install may have a bundled agent before macOS has a registration record.
            let agent = Bundle.main.bundleURL
                .appendingPathComponent("Contents/Library/LaunchAgents")
                .appendingPathComponent(Self.backgroundPlist)
            return FileManager.default.isReadableFile(atPath: agent.path) ? "off" : "missing"
        @unknown default: return "unavailable"
        }
    }

    private func isWorkerOnline(_ service: String) throws -> Bool {
        guard service == "enabled" else { return false }
        let last = try query("SELECT updated_at FROM omni_background_status WHERE id='worker' AND status='alive'")
            .first?["updated_at"] as? Int ?? 0
        let now = Date().timeIntervalSince1970
        let freshness = min(30, ProcessInfo.processInfo.systemUptime)
        return last > Int((now - freshness) * 1000) && last <= Int(now * 1000)
    }

    private func lockJobStates(service: String, online: Bool? = nil) throws -> [String: String] {
        let ready = try online ?? isWorkerOnline(service)
        let granted = Set(try query("SELECT DISTINCT kind FROM omni_background_grants").compactMap { $0["kind"] as? String })
        return try Dictionary(uniqueKeysWithValues: ["presence", "refill", "sweep"].map { kind in
            if try isBackgroundPaused(kind) { return (kind, "paused") }
            if !granted.contains(kind) { return (kind, "off") }
            if service == "approval" { return (kind, "approval") }
            return (kind, ready ? "online" : "waiting")
        })
    }

    private func saveConnectionOverview(_ projectDocument: String?) throws {
        guard let projectDocument,
              let object = try? JSONSerialization.jsonObject(with: Data(projectDocument.utf8)) as? [String: Any],
              let projects = object["projects"] as? [[String: Any]] else {
            try storeBytes(nil, for: Self.connectionOverview)
            return
        }
        let active = projects.filter { $0["archived"] as? Bool == false }
        let checked = active.compactMap { $0["checked_at"] as? String }
        var summary: [String: Any] = [
            "configured": active.count,
            "connected": active.filter { $0["status"] as? String == "connected" }.count,
            "checked": checked.count,
        ]
        summary["last_checked"] = checked.max()
        try storeBytes(JSONSerialization.data(withJSONObject: summary), for: Self.connectionOverview)
    }

    private func acquireExecution() -> Bool {
        guard executionLock < 0 else { return false }
        let lock = Darwin.open(directory.appendingPathComponent("omni-execution.lock").path, O_CREAT | O_RDWR, 0o600)
        guard lock >= 0 else { return false }
        guard flock(lock, LOCK_EX | LOCK_NB) == 0 else { Darwin.close(lock); return false }
        executionLock = lock
        return true
    }

    private func releaseExecution() {
        if executionLock >= 0 { Darwin.close(executionLock) }
        executionLock = -1
    }

    private func backgroundAdmin(_ method: String, _ args: [String: Any]) throws -> Any? {
        switch method {
        case "background.acquireExecution":
            guard walletKey != nil else { throw WalletDatabaseError("wallet_password_locked") }
            return acquireExecution()
        case "background.releaseExecution":
            releaseExecution()
            return nil
        case "background.status":
            return ["service": backgroundServiceStatus(), "paused": try isBackgroundPaused(),
                    "presencePaused": try isBackgroundPaused("presence"),
                    "refillPaused": try isBackgroundPaused("refill"),
                    "sweepPaused": try isBackgroundPaused("sweep"),
                    "grants": try query("SELECT id,service,platform,kind FROM omni_background_grants ORDER BY id"),
                    "runs": try query("SELECT id,status,updated_at FROM omni_background_status ORDER BY id")]
        case "background.isPaused":
            let kind = try args.string("kind")
            _ = try Self.pauseKey(kind)
            return try isBackgroundPaused(kind)
        case "background.lockState":
            return try lockJobStates(service: backgroundServiceStatus())
        case "background.lockOverview":
            let service = backgroundServiceStatus()
            let workerOnline = try isWorkerOnline(service)
            let jobs = try lockJobStates(service: service, online: workerOnline)
            var overview: [String: Any] = ["jobs": jobs, "worker_online": workerOnline]
            if let data = try storedBytes(Self.connectionOverview),
               let saved = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                overview["connections"] = saved
            }
            if workerOnline {
                overview["last_heartbeat"] = try query("""
                    SELECT MAX(status.updated_at) AS sent
                    FROM omni_background_status status
                    JOIN omni_background_grants grant ON grant.id=status.id
                    WHERE grant.kind='presence' AND status.status='heartbeat_sent'
                    """).first?["sent"] as? Int
            }
            if workerOnline,
               let activity = try query("SELECT status,updated_at FROM omni_background_status WHERE id=?", [Self.backgroundActivity]).first,
               let phase = activity["status"] as? String {
                if phase == "idle" {
                    overview["idle"] = true
                } else if let kind = Self.activityPhases.first(where: { $0.value.contains(phase) })?.key,
                          jobs[kind] == "online" || jobs[kind] == "paused" {
                    overview["phase"] = phase
                    overview["started_at"] = activity["updated_at"]
                }
            }
            return overview
        case "background.captureConnections":
            guard walletKey != nil else { throw WalletDatabaseError("wallet_password_locked") }
            if let data = try storedBytes(Self.omniProjects),
               let value = String(data: data, encoding: .utf8) {
                try saveConnectionOverview(unprotect(value, context: "setting:" + Self.omniProjects))
            }
            return nil
        case "background.pauseKind":
            guard try storedBytes(Self.walletProbe) != nil else {
                throw WalletDatabaseError("background_unavailable")
            }
            try storeBytes(Data("true".utf8), for: Self.pauseKey(args.string("kind")))
            return nil
        case "background.resumeJobs":
            guard walletKey != nil else { throw WalletDatabaseError("wallet_password_locked") }
            try transaction {
                try storeBytes(nil, for: Self.backgroundPause)
                try storeBytes(nil, for: Self.pauseKey("presence"))
                try storeBytes(nil, for: Self.pauseKey("refill"))
                try storeBytes(nil, for: Self.pauseKey("sweep"))
            }
            return nil
        case "background.settings":
            if #available(macOS 13.0, *) { SMAppService.openSystemSettingsLoginItems() }
            return nil
        case "background.install":
            guard walletKey != nil, #available(macOS 13.0, *) else {
                throw WalletDatabaseError("background_unavailable")
            }
            let service = SMAppService.agent(plistName: Self.backgroundPlist)
            switch service.status {
            case .enabled, .requiresApproval: break
            default:
                do {
                    try service.register()
                } catch {
                    if service.status != .enabled && service.status != .requiresApproval {
                        let failure = error as NSError
                        NSLog("Omni background service registration failed (%@ %ld)", failure.domain, failure.code)
                        throw WalletDatabaseError("background_install_failed")
                    }
                }
            }
            return nil
        case "background.revoke":
            guard walletKey != nil else { throw WalletDatabaseError("wallet_password_locked") }
            let id = try args.string("id")
            try transaction {
                try execute("DELETE FROM omni_background_grants WHERE id=?", [id])
                try execute("DELETE FROM omni_background_status WHERE id=?", [id])
            }
            return nil
        case "background.put":
            guard walletKey != nil else { throw WalletDatabaseError("wallet_password_locked") }
            let id = try args.string("id")
            let service = try args.string("service")
            let platform = try args.string("platform")
            let kind = try args.string("kind")
            guard ["presence", "sweep", "refill"].contains(kind), !(id.isEmpty || service.isEmpty || platform.isEmpty) else {
                throw WalletDatabaseError("background_scope")
            }
            if kind == "presence" {
                let digest = SHA256.hash(data: Data((service + "\n" + platform).utf8))
                    .map { String(format: "%02x", $0) }.joined()
                guard id == "presence:" + digest else { throw WalletDatabaseError("background_scope") }
                let connection = try presenceProject(service: service, platform: platform)
                let project = try JSONSerialization.data(withJSONObject: ["projects": [["connection": connection]]])
                let payload = [
                    "id": id, "kind": kind, "service": service, "platform": platform,
                    "generation": UUID().uuidString, "project": String(decoding: project, as: UTF8.self),
                ]
                try saveBackgroundGrant(id: id, service: service, platform: platform, kind: kind, payload: payload)
                return nil
            }
            let requested = args["settings"] as? [String] ?? []
            let writable = args["writable"] as? [String] ?? []
            let approved = Set(requested + writable)
            guard approved.count <= 64, approved.allSatisfy(Self.isProtectedSetting) else {
                throw WalletDatabaseError("background_scope")
            }
            var settings: [String: String] = [:]
            for key in approved {
                if let data = try storedBytes(key), let value = String(data: data, encoding: .utf8) {
                    settings[key] = try unprotect(value, context: "setting:" + key)
                }
            }
            let rows = try query("SELECT id,mnemonic,active FROM pool_seeds WHERE service=? AND platform=?", [service, platform])
            guard rows.contains(where: { ($0["active"] as? Int) == 1 }) else {
                throw WalletDatabaseError("background_scope")
            }
            var seeds: [String: String] = [:]
            for row in rows {
                guard let word = try seedRow(row)["mnemonic"] as? String else { throw WalletDatabaseError() }
                seeds[try row.string("id")] = word
            }
            var payload = args
            payload["generation"] = UUID().uuidString
            if kind == "sweep" {
                _ = try args.string("rule")
                _ = try args.string("revision")
                let entries = args["sponsors"] as? [[String: Any]] ?? []
                guard entries.count <= 2 else { throw WalletDatabaseError("background_scope") }
                payload["sponsors"] = try entries.map { source -> [String: Any] in
                    let entry = try source.string("entry")
                    let chain = try source.int("chain")
                    guard let row = try account(entry, includeSecret: true),
                          row["kind"] as? String == "privateKey", row["network_id"] as? Int == chain,
                          let address = row[chain == 56 ? "evm" : "tron"] as? String,
                          address.caseInsensitiveCompare(try source.string("address")) == .orderedSame,
                          let secret = row["secret"] as? String else {
                        throw WalletDatabaseError("background_dedicated_sponsor")
                    }
                    let accountKey = "\(chain):" + (chain == 56 ? address.lowercased() : address)
                    let binding = try query("""
                        SELECT json_extract(payload,'$.purpose') AS purpose,json_extract(payload,'$.frozen') AS frozen
                        FROM fund_records WHERE kind='binding' AND id=?
                        """, [accountKey]).first
                    guard ["fee", "resource"].contains(binding?["purpose"] as? String ?? ""),
                          binding?["frozen"] as? Int != 1 else {
                        throw WalletDatabaseError("background_dedicated_sponsor")
                    }
                    let duplicates = try query("""
                        SELECT id FROM accounts WHERE id<>? AND (evm=? COLLATE NOCASE OR tron=?) LIMIT 1
                        """, [entry,row["evm"],row["tron"]])
                    guard duplicates.isEmpty else { throw WalletDatabaseError("background_dedicated_sponsor") }
                    var signer = source
                    signer["secret"] = secret
                    return signer
                }
            } else {
                payload["sponsors"] = []
            }
            payload["protectedKeys"] = requested
            payload["settings"] = settings
            payload["seeds"] = seeds
            try saveBackgroundGrant(id: id, service: service, platform: platform, kind: kind, payload: payload)
            return nil
        default: throw WalletDatabaseError("background_scope")
        }
    }

    private func saveBackgroundGrant(id: String, service: String, platform: String, kind: String, payload: [String: Any]) throws {
        let data = try JSONSerialization.data(withJSONObject: payload)
        let sealed = try backgroundBytes(data, id: id, encrypt: true)
        try transaction {
            try execute("DELETE FROM omni_background_progress WHERE grant_id=?", [id])
            try execute("DELETE FROM omni_background_status WHERE id=?", [id])
            try execute("""
                INSERT INTO omni_background_grants VALUES (?,?,?,?,?)
                ON CONFLICT(id) DO UPDATE SET service=excluded.service, platform=excluded.platform,
                    kind=excluded.kind, sealed=excluded.sealed
                """, [id,service,platform,kind,sealed])
        }
    }

    private func workerCall(_ method: String, _ args: [String: Any]) throws -> Any? {
        switch method {
        case "background.acquireExecution":
            guard try workingGrant()["kind"] as? String == "sweep" else { throw WalletDatabaseError("background_scope") }
            guard try !isBackgroundPaused("sweep") else { throw WalletDatabaseError("background_paused") }
            return acquireExecution()
        case "background.releaseExecution":
            releaseExecution()
            return nil
        case "needsMigration":
            return false
        case "background.presenceJobs":
            guard !foregroundIsUnlocked(), try !isBackgroundPaused("presence") else { return [] as [String] }
            return try query("SELECT id FROM omni_background_grants WHERE kind='presence' ORDER BY id").compactMap { $0["id"] as? String }
        case "background.presence":
            guard let record = try eligiblePresence(args.string("id")),
                  let keyData = try storedBytes(Self.deviceKeyName),
                  let key = Self.decodeDeviceKey(keyData) else { return nil }
            return ["connection": try presenceConnection(record),
                    "platform": try record.string("platform"),
                    "public_key": FlutterStandardTypedData(bytes: try rememberPublicKey(of: key))] as [String: Any]
        case "background.presenceSign":
            return try signPresence(args)
        case "background.presenceVerify":
            return try poolCall("pool.verify", args)
        case "background.jobs":
            return try query("SELECT id,kind FROM omni_background_grants WHERE kind<>'presence' ORDER BY id")
        case "background.select":
            let id = try args.string("id")
            guard let record = try grant(id), record["kind"] as? String != "presence" else {
                throw WalletDatabaseError("background_scope")
            }
            backgroundGrantID = id
            backgroundGrantGeneration = try record.string("generation")
            return ["id": id, "service": try record.string("service"), "platform": try record.string("platform"),
                    "kind": try record.string("kind"), "generation": try record.string("generation"), "revision": record["revision"] ?? "",
                    "rule": record["rule"] ?? "", "sponsors": (record["sponsors"] as? [[String: Any]] ?? []).map {
                        $0.filter { $0.key != "secret" }
                    }]
        case "background.isPaused":
            let kind = try workingGrant().string("kind")
            guard try args.string("kind") == kind else { throw WalletDatabaseError("background_scope") }
            return try isBackgroundPaused(kind)
        case "background.check":
            let kind = try workingGrant().string("kind")
            guard try !isBackgroundPaused(kind) else { throw WalletDatabaseError("background_paused") }
            return nil
        case "background.activity":
            let phase: String
            if let requested = args["phase"] as? String {
                let kind = try workingGrant().string("kind")
                guard Self.activityPhases[kind]?.contains(requested) == true else {
                    throw WalletDatabaseError("background_scope")
                }
                phase = requested
            } else {
                phase = "idle"
            }
            try execute("""
                INSERT INTO omni_background_status VALUES (?,?,?)
                ON CONFLICT(id) DO UPDATE SET status=excluded.status,updated_at=excluded.updated_at
                WHERE status<>excluded.status
                """, [Self.backgroundActivity, phase, Int(Date().timeIntervalSince1970 * 1000)])
            return nil
        case "background.report":
            let id = try args.string("id")
            guard try (id == "worker" || grant(id) != nil) else { return nil }
            let status = try args.string("status")
            guard status.utf8.count < 128 else { throw WalletDatabaseError("background_scope") }
            try execute("INSERT OR REPLACE INTO omni_background_status VALUES (?,?,?)",
                        [id,status,Int(Date().timeIntervalSince1970 * 1000)])
            if id.hasPrefix("presence:"), reportedPresenceStatuses[id] != status {
                reportedPresenceStatuses[id] = status
                NSLog("Omni background presence status: %@", status)
            }
            return nil
        default: break
        }

        let record = try workingGrant()
        let id = try record.string("id")
        let service = try record.string("service")
        let platform = try record.string("platform")
        let kind = try record.string("kind")
        if method.hasPrefix("storage.") {
            let name = try args.string("key")
            if method == "storage.read" && [Self.backgroundPause, "stone_wallet.v1.network_configs",
                                           "stone_wallet.v1.watched_tokens"].contains(name) {
                return try storedBytes(name).flatMap { String(data: $0, encoding: .utf8) }
            }
            let settings = record["settings"] as? [String:String] ?? [:]
            let writable = Set(record["writable"] as? [String] ?? [])
            if method == "storage.read" {
                if name == "stone_wallet.v1.omni_projects" {
                    if let updated = try workerProgress(id, name) { return updated }
                    return record["project"]
                }
                if let updated = try workerProgress(id, name) { return updated }
                return settings[name]
            }
            guard writable.contains(name) || name == "stone_wallet.v1.omni_projects" else {
                throw WalletDatabaseError("background_scope")
            }
            guard try !isBackgroundPaused(kind) else { throw WalletDatabaseError("background_paused") }
            if method == "storage.delete" {
                try execute("DELETE FROM omni_background_progress WHERE grant_id=? AND name=?", [id,name])
            } else if method == "storage.write" {
                let value = try args.string("value")
                let sealed = try backgroundBytes(Data(value.utf8), id: "\(id):\(name)", encrypt: true)
                try execute("INSERT OR REPLACE INTO omni_background_progress VALUES (?,?,?)", [id,name,sealed])
            } else { throw WalletDatabaseError("background_scope") }
            return nil
        }

        if method == "funds.walletAccount", kind == "sweep" {
            guard try !isBackgroundPaused(kind) else { throw WalletDatabaseError("background_paused") }
            let entry = try args.string("id")
            guard let signer = (record["sponsors"] as? [[String: Any]])?.first(where: { $0["entry"] as? String == entry }) else {
                throw WalletDatabaseError("background_scope")
            }
            return ["kind": "privateKey", "secret": try signer.string("secret")]
        }
        if method == "funds.poolBatches", kind == "sweep" {
            return try query("""
                SELECT b.rowid AS sequence,b.id,b.chain,b.seed,b.first_index,b.payload,s.service,s.platform
                FROM pool_batches b JOIN pool_seeds s ON s.id=b.seed
                WHERE b.rowid>? AND s.service=? AND s.platform=? ORDER BY b.rowid LIMIT 100
                """, [args["after"] as? Int ?? 0, service, platform])
        }
        if method == "funds.poolSeed", kind == "sweep", args["service"] as? String == service, args["platform"] as? String == platform {
            guard try !isBackgroundPaused(kind) else { throw WalletDatabaseError("background_paused") }
            return try fundsCall(method,args)
        }
        if kind == "sweep", ["funds.list", "funds.get", "funds.write", "funds.claimRental"].contains(method) {
            return try workerFunds(method, args, rule: try record.string("rule"))
        }

        let scopeMatches = args["service"] as? String == service && args["platform"] as? String == platform
        if method == "pool.localPlatforms", args["service"] as? String == service { return [platform] }
        if ["pool.device", "pool.sign", "pool.verify"].contains(method) {
            guard try !isBackgroundPaused(kind) else { throw WalletDatabaseError("background_paused") }
            return try poolCall(method,args)
        }
        if scopeMatches && ["pool.snapshot", "pool.saveSnapshot", "pool.saveInventory", "pool.logStart", "pool.logEvent", "pool.logFinish"].contains(method) {
            return try poolCall(method,args)
        }
        if kind == "refill", ["pool.s3StagingDirectory", "pool.beginBackupAccess", "pool.endBackupAccess",
                             "pool.openBackupDirectory", "pool.closeBackupDirectory"].contains(method) ||
            kind == "refill" && method == "pool.defaultBackupDirectory" && args["service"] as? String == service ||
            kind == "refill" && scopeMatches && ["pool.active", "pool.hasSeed", "pool.backupRevision", "pool.list", "pool.batch", "pool.generate", "pool.backup",
                "pool.markBackedUp", "pool.markUploaded", "pool.needsAddressSync"].contains(method) {
            guard try !isBackgroundPaused(kind) else { throw WalletDatabaseError("background_paused") }
            return try poolCall(method,args)
        }
        throw WalletDatabaseError("background_scope")
    }

    private func workerProgress(_ id: String, _ name: String) throws -> String? {
        guard let sealed = try query("SELECT value FROM omni_background_progress WHERE grant_id=? AND name=?",
                                      [id,name]).first?["value"] as? Data else { return nil }
        return try String(data: backgroundBytes(sealed, id: "\(id):\(name)", encrypt: false), encoding: .utf8)
    }

    private func workerFunds(_ method: String, _ args: [String: Any], rule: String) throws -> Any? {
        if method == "funds.list" || method == "funds.get" {
            let kind = try args.string("kind")
            let allowed = ["binding", "policy", "provider", "project", "automatic_rule", "automatic_fee", "budget", "batch", "step", "transaction", "snapshot", "monitor"]
            guard allowed.contains(kind) else { throw WalletDatabaseError("background_scope") }
            let relation: String
            let column: String
            var parameters: [Any?] = []
            switch kind {
            case "batch":
                relation = "coalesce(json_extract(f.payload,'$.automaticRule'),'') <> ''"
                column = "f.payload"
            case "step":
                // Other automatic plans contribute to the shared cap, but their
                // signed transactions remain inaccessible to this grant.
                relation = "EXISTS(SELECT 1 FROM fund_records b,json_each(b.payload,'$.steps') WHERE b.kind='batch' AND coalesce(json_extract(b.payload,'$.automaticRule'),'')<>'' AND json_each.value=f.id)"
                column = "CASE WHEN EXISTS(SELECT 1 FROM fund_records b,json_each(b.payload,'$.steps') WHERE b.kind='batch' AND json_extract(b.payload,'$.automaticRule')=? AND json_each.value=f.id) THEN f.payload ELSE json_remove(f.payload,'$.signed') END"
                parameters.append(rule)
            case "transaction":
                relation = "json_extract(f.payload,'$.step') IN (SELECT json_each.value FROM fund_records b,json_each(b.payload,'$.steps') WHERE b.kind='batch' AND json_extract(b.payload,'$.automaticRule')=?)"
                column = "f.payload"
            default:
                return try fundsCall(method,args)
            }
            let one = method == "funds.get"
            let id = one ? try args.string("id") : args["after"] as? String ?? ""
            parameters += [kind,id]
            if kind == "transaction" { parameters.append(rule) }
            let sql = "SELECT f.id, " + column + " AS payload FROM fund_records f WHERE f.kind=? AND f.id" +
                (one ? "=?" : ">?") + " AND " + relation + " ORDER BY f.id LIMIT " + (one ? "1" : "201")
            let records = try query(sql, parameters)
            return one ? records.first?["payload"] : records
        }

        if method == "funds.claimRental" {
            let id = try args.string("id")
            let related = try query("""
                SELECT b.id FROM fund_records b,json_each(b.payload,'$.steps')
                WHERE b.kind='batch' AND json_extract(b.payload,'$.automaticRule')=? AND json_each.value=?
                """, [rule,id])
            guard !related.isEmpty, try !isBackgroundPaused("sweep") else { throw WalletDatabaseError("background_scope") }
            return try fundsCall(method,args)
        }

        let records = try args.records("records")
        var incomingBatches: [String: [String: Any]] = [:]
        var incomingSteps: [String: String] = [:]
        func payload(_ row: [String: Any]) throws -> [String: Any] {
            let bytes = Data(try row.string("payload").utf8)
            guard let obj = try JSONSerialization.jsonObject(with: bytes) as? [String: Any] else {
                throw WalletDatabaseError("background_scope")
            }
            return obj
        }
        for row in records where row["kind"] as? String == "batch" {
            let batch = try payload(row)
            guard batch["automaticRule"] as? String == rule, batch["id"] as? String == row["id"] as? String else {
                throw WalletDatabaseError("background_scope")
            }
            incomingBatches[try row.string("id")] = batch
        }
        func owns(_ batch: String) throws -> Bool {
            let previous = try query("SELECT json_extract(payload,'$.automaticRule') AS rule FROM fund_records WHERE kind='batch' AND id=?", [batch]).first
            if let previous { return previous["rule"] as? String == rule }
            return incomingBatches[batch] != nil
        }
        for row in records where row["kind"] as? String == "step" {
            let step = try payload(row)
            let id = try row.string("id")
            let batch = try step.string("batch")
            let old = try query("SELECT json_extract(payload,'$.batch') AS batch FROM fund_records WHERE kind='step' AND id=?", [id]).first
            guard try owns(batch), id == step["id"] as? String, old == nil || old?["batch"] as? String == batch else {
                throw WalletDatabaseError("background_scope")
            }
            incomingSteps[id] = batch
        }
        for row in records {
            switch try row.string("kind") {
            case "batch":
                guard try owns(row.string("id")) else { throw WalletDatabaseError("background_scope") }
            case "step": break
            case "budget":
                let budget = try payload(row)
                guard try owns(budget.string("batch")), budget["policy"] as? String == rule else {
                    throw WalletDatabaseError("background_scope")
                }
            case "transaction":
                let tx = try payload(row)
                let step = try tx.string("step")
                let saved = try query("SELECT json_extract(payload,'$.batch') AS batch FROM fund_records WHERE kind='step' AND id=?", [step]).first
                guard let batch = incomingSteps[step] ?? saved?["batch"] as? String,
                      try owns(batch) else { throw WalletDatabaseError("background_scope") }
            default: throw WalletDatabaseError("background_scope")
            }
        }
        if let batch = args["lock_batch"] as? String {
            guard try owns(batch), try !isBackgroundPaused("sweep") else { throw WalletDatabaseError("background_paused") }
        }
        if let batch = args["release_batch"] as? String, try !owns(batch) {
            throw WalletDatabaseError("background_scope")
        }
        return try fundsCall(method,args)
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
            """, [try seed.string("id"), service, platform,
                  try protect(seed.string("mnemonic"), context: "pool_seeds:\(seed.string("id"))"),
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

    private func poolRemoval(_ method: String, _ args: [String: Any]) throws -> Any? {
        let service = try args.string("service")
        if let platform = args["platform"], !(platform is String) {
            throw WalletDatabaseError("removal_changed")
        }
        let platform = args["platform"] as? String
        let scope: [Any?] = [service, platform, platform]
        let filter = "service=? AND (? IS NULL OR platform=?)"

        func digest(_ data: Data) -> String {
            SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        }

        func apply() throws -> [String: Any]? {
            guard let saved = try storedBytes(Self.omniProjects),
                  let stored = String(data: saved, encoding: .utf8),
                  var document = try JSONSerialization.jsonObject(
                    with: Data(unprotect(stored, context: "setting:" + Self.omniProjects).utf8)
                  ) as? [String: Any],
                  var projects = document["projects"] as? [[String: Any]],
                  let index = projects.firstIndex(where: { project in
                      guard let connection = project["connection"] as? [String: Any],
                            let url = connection["url"] as? String,
                            let fingerprint = connection["fingerprint"] as? String else { return false }
                      return url + "#" + fingerprint == service
                  }) else { throw WalletDatabaseError("removal_changed") }
            var project = projects[index]
            let platforms = project["platforms"] as? [[String: Any]] ?? []
            let business = project["business_platforms"] as? [[String: Any]] ?? []
            let directory = Set((platforms + business).compactMap { $0["code"] as? String })
            if let platform, !directory.contains(platform) {
                throw WalletDatabaseError("removal_changed")
            }

            // Foreground maintenance is stopped by the caller. The independent refill
            // or collection task can still be mid-request until its grant is revoked.
            guard try query("""
                SELECT 1 FROM omni_background_grants WHERE \(filter) AND kind IN ('refill','sweep') LIMIT 1
                """, scope).isEmpty else { throw WalletDatabaseError("removal_jobs") }

            if try !query("SELECT 1 FROM fund_source_locks LIMIT 1").isEmpty {
                let pending = try query("""
                    WITH target_seeds AS (SELECT id FROM pool_seeds WHERE \(filter))
                    SELECT 1 FROM fund_source_locks l JOIN target_seeds s ON l.source='pool-seed:'||s.id
                    UNION ALL
                    SELECT 1 FROM target_seeds s
                    JOIN pool_batches b ON b.seed=s.id
                    JOIN json_each(b.payload,'$.addresses') a
                    JOIN fund_source_locks l ON l.source=CASE b.chain
                        WHEN 'bsc' THEN '56:'||lower(json_extract(a.value,'$.address'))
                        WHEN 'tron' THEN '728126428:'||json_extract(a.value,'$.address')
                    END
                    LIMIT 1
                    """, scope)
                if !pending.isEmpty { throw WalletDatabaseError("removal_busy") }
            }

            let seeds = try query("""
                SELECT id,platform,bsc_next,tron_next FROM pool_seeds WHERE \(filter) ORDER BY platform,id
                """, scope)
            let local = try query("""
                SELECT platform FROM pool_snapshots WHERE \(filter)
                UNION SELECT platform FROM pool_inventory WHERE \(filter)
                UNION SELECT platform FROM pool_sync_runs WHERE \(filter)
                """, scope + scope + scope)
            let codes = platform.map { [$0] } ??
                directory.union((seeds + local).compactMap { $0["platform"] as? String }).sorted()
            let seedsByPlatform = Dictionary(grouping: seeds) { $0["platform"] as? String ?? "" }
            let summary: [[String: Any]] = codes.map { code in
                let rows = seedsByPlatform[code] ?? []
                let addresses = rows.reduce(0) { count, row in
                    count + (row["bsc_next"] as? Int ?? 0) + (row["tron_next"] as? Int ?? 0)
                }
                return ["code": code, "seeds": rows.count, "addresses": addresses]
            }
            // A generated batch and its derivation cursor always change together.
            let revision = digest(try JSONSerialization.data(
                withJSONObject: [
                    "service": service, "target": platform as Any? ?? NSNull(),
                    "platforms": codes, "seeds": seeds,
                ], options: [.sortedKeys]
            ))
            if method == "pool.removalPlan" { return ["revision": revision, "platforms": summary] }
            guard try args.string("revision") == revision else { throw WalletDatabaseError("removal_changed") }

            if let platform {
                let excluded = Set(project["removed_platforms"] as? [String] ?? []).union([platform])
                project["removed_platforms"] = excluded.sorted()
                project["platforms"] = platforms.filter { $0["code"] as? String != platform }
                project["business_platforms"] = business.filter { $0["code"] as? String != platform }
                projects[index] = project
            } else {
                projects.remove(at: index)
            }

            try execute("DELETE FROM omni_background_status WHERE id IN (SELECT id FROM omni_background_grants WHERE \(filter))", scope)
            try execute("DELETE FROM omni_background_grants WHERE \(filter)", scope)
            try execute("DELETE FROM pool_batches WHERE seed IN (SELECT id FROM pool_seeds WHERE \(filter))", scope)
            try execute("DELETE FROM pool_seeds WHERE \(filter)", scope)
            try execute("DELETE FROM pool_snapshots WHERE \(filter)", scope)
            try execute("DELETE FROM pool_inventory WHERE \(filter)", scope)
            try execute("DELETE FROM pool_sync_runs WHERE \(filter)", scope)

            let serviceDigest = digest(Data(service.utf8))
            let connectionKey = "stone_wallet.v2.omni_connection." + serviceDigest
            let profileKey = "stone_wallet.v1.omni_s3.connection." + serviceDigest
            for code in codes {
                let scopeDigest = digest(Data((service + "\n" + code).utf8))
                let progressKey = connectionKey + ".platform." + scopeDigest
                try storeBytes(nil, for: "stone_wallet.v1.omni_refill." + scopeDigest)
                try storeBytes(nil, for: progressKey)
                try storeBytes(nil, for: progressKey + ".s3")
            }
            if platform == nil {
                try storeBytes(nil, for: connectionKey)
                try storeBytes(nil, for: profileKey)
            }
            document["projects"] = projects
            let updated = String(decoding: try JSONSerialization.data(withJSONObject: document), as: UTF8.self)
            let protected = try protect(updated, context: "setting:" + Self.omniProjects)
            try storeBytes(Data(protected.utf8), for: Self.omniProjects)
            try saveConnectionOverview(updated)
            return nil
        }

        return try transaction { try apply() }
    }

    private func poolCall(_ method: String, _ args: [String: Any]) throws -> Any? {
        switch method {
        case "pool.removalPlan", "pool.removeScope":
            return try poolRemoval(method, args)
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
            return try query("SELECT id,mnemonic,bsc_next,tron_next FROM pool_seeds WHERE service=? AND platform=? AND active=1", scope).first.map(seedRow)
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
        case "pool.derivationProgress":
            return try query("""
                SELECT bsc_next,tron_next FROM pool_seeds WHERE service=? AND platform=? AND active=1
                """, scope).first
        case "pool.seedSummaries":
            return try query("""
                SELECT id,active,bsc_next,tron_next FROM pool_seeds
                WHERE service=? AND platform=? ORDER BY active DESC,rowid DESC
                """, scope)
        case "pool.exportMnemonic":
            return try query("""
                SELECT id,mnemonic FROM pool_seeds WHERE service=? AND platform=? AND id=?
                """, scope + [try args.string("seed_id")]).first.map(seedRow)?["mnemonic"]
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
                SELECT b.id,b.chain,b.first_index,b.backed_up,b.uploaded,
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
                "seeds": try query("SELECT id,mnemonic,identity,bsc_next,tron_next FROM pool_seeds WHERE service=? AND platform=? ORDER BY id", scope).map(seedRow),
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

    private func invalidateBackgroundSettings(_ name: String, value: String?) throws {
        let rows = try query("SELECT id,service,platform,kind FROM omni_background_grants")
        if rows.isEmpty { return }
        let projects: [[String:Any]]
        if name == "stone_wallet.v1.omni_projects", let value,
           let document = try JSONSerialization.jsonObject(with: Data(value.utf8)) as? [String:Any] {
            projects = document["projects"] as? [[String:Any]] ?? []
        } else { projects = [] }
        for row in rows {
            let id = try row.string("id")
            guard let approved = try grant(id) else { continue }
            if name == "stone_wallet.v1.omni_projects" {
                let oldDocument = try JSONSerialization.jsonObject(with: Data(try approved.string("project").utf8)) as? [String:Any]
                let old = (oldDocument?["projects"] as? [[String:Any]])?.first?["connection"] as? [String:Any]
                let exists = projects.contains { project in
                    guard project["archived"] as? Bool != true,
                          let current = project["connection"] as? [String:Any],
                          let old else { return false }
                    guard NSDictionary(dictionary: current).isEqual(to: old) else { return false }
                    if row["kind"] as? String == "presence" {
                        let platforms = project["platforms"] as? [[String:Any]] ?? []
                        return platforms.contains { $0["code"] as? String == row["platform"] as? String }
                    }
                    return true
                }
                if exists { continue }
            } else {
                let settings = approved["settings"] as? [String:String] ?? [:]
                let names = approved["protectedKeys"] as? [String] ?? []
                if !names.contains(name) || settings[name] == value { continue }
            }
            try execute("DELETE FROM omni_background_grants WHERE id=?", [id])
        }
    }

    func call(
        _ method: String,
        _ arguments: [String: Any],
        mnemonicExportAuthenticated: Bool = false
    ) throws -> Any? {
        guard method != "pool.exportMnemonic" || mnemonicExportAuthenticated else {
            throw WalletDatabaseError("seed_auth_failed")
        }
        if backgroundWorker {
            try open(prompt: nil)
            return try workerCall(method, arguments)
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
        if method.hasPrefix("background.") {
            return try backgroundAdmin(method, arguments)
        }
        if method == "security.cleanLegacy" { return try cleanLegacySecrets() }
        if method.hasPrefix("security.") {
            try securityCall(method, arguments)
            return nil
        }
        let enrolled = try storedBytes(Self.walletProbe) != nil
        if method.hasPrefix("storage.") {
            let name = try arguments.string("key")
            if name.hasPrefix(Self.backgroundPause + ".") {
                throw WalletDatabaseError("background_scope")
            }
            if enrolled && name == Self.backgroundPause && method != "storage.read" &&
                walletKey == nil && !(method == "storage.write" && arguments["value"] as? String == "true") {
                throw WalletDatabaseError("wallet_password_locked")
            }
            if enrolled && Self.legacyWalletKeys.contains(name) {
                throw WalletDatabaseError("wallet_protection_invalid")
            }
            if name == Self.walletProbe ||
                (name == Self.walletEnvelope && method == "storage.delete") ||
                (enrolled && name.hasPrefix("stone_wallet.security.v1.") &&
                    name != "stone_wallet.security.v1.attempts" &&
                    method != "storage.read" && walletKey == nil) {
                throw WalletDatabaseError("wallet_protection_invalid")
            }
            guard name.hasPrefix("stone_wallet.") else { throw WalletDatabaseError() }
            let protected = Self.isProtectedSetting(name)
            if enrolled && protected && walletKey == nil {
                throw WalletDatabaseError("wallet_password_locked")
            }
            switch method {
            case "storage.read":
                guard let data = try storedBytes(name) else { return nil }
                guard let value = String(data: data, encoding: .utf8) else { throw WalletDatabaseError("wallet_legacy_invalid") }
                return try protected ? unprotect(value, context: "setting:" + name) : value
            case "storage.write":
                let value = try arguments.string("value")
                let stored = try protected ? protect(value, context: "setting:" + name) : value
                if protected && storageReady {
                    try transaction {
                        try invalidateBackgroundSettings(name, value: value)
                        if name == Self.omniProjects { try saveConnectionOverview(value) }
                        try storeBytes(Data(stored.utf8), for: name)
                    }
                } else {
                    try storeBytes(Data(stored.utf8), for: name)
                }
            case "storage.delete":
                if protected && storageReady {
                    try transaction {
                        try invalidateBackgroundSettings(name, value: nil)
                        if name == Self.omniProjects { try saveConnectionOverview(nil) }
                        try storeBytes(nil, for: name)
                    }
                } else {
                    try storeBytes(nil, for: name)
                }
            default: throw WalletDatabaseError()
            }
            return nil
        }
        guard !enrolled || walletKey != nil else { throw WalletDatabaseError("wallet_password_locked") }
        guard walletAvailable else { throw WalletDatabaseError("wallet_legacy_pending") }
        if method.hasPrefix("pool.") {
            guard omniAvailable else { throw WalletDatabaseError("wallet_legacy_pending") }
            if ["pool.generate", "pool.create", "pool.restore", "pool.markBackedUp", "pool.markUploaded"].contains(method),
               let service = arguments["service"] as? String, let platform = arguments["platform"] as? String,
               try !query("SELECT id FROM omni_background_grants WHERE service=? AND platform=? AND kind='refill'", [service, platform]).isEmpty {
                throw WalletDatabaseError("background_owned")
            }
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
            return try query("SELECT id,payload FROM recovery_tasks ORDER BY updated_at DESC, id DESC LIMIT 50").map {
                try unprotect($0.string("payload"), context: "recovery_tasks:\($0.string("id"))")
            }
        case "recovery.save":
            let payload = try arguments.string("payload")
            guard payload.utf8.count <= 65536 else { throw WalletDatabaseError() }
            try execute("""
                INSERT INTO recovery_tasks(id,payload,updated_at) VALUES (?,?,?)
                ON CONFLICT(id) DO UPDATE SET payload=excluded.payload,updated_at=excluded.updated_at
                """, [try arguments.string("id"),
                  try protect(payload, context: "recovery_tasks:\(arguments.string("id"))"),
                  try arguments.int("updated_at")])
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
        case "exportWalletSecret":
            return try group(arguments.string("id"), includeSecret: true)["secret"]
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
        guard var row = try query("""
            SELECT a.*, g.name AS group_name, g.kind, g.network_id \(columns),
              (SELECT count(*) FROM accounts WHERE group_id = g.id) AS group_count
            FROM accounts a JOIN wallet_groups g ON g.id = a.group_id WHERE a.id = ?
            """, [id]).first else { return nil }
        if includeSecret {
            row["secret"] = try unprotect(row.string("secret"), context: "wallet_groups:\(row.string("group_id"))")
        }
        return row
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
        if includeSecret {
            row["secret"] = try unprotect(row.string("secret"), context: "wallet_groups:\(id)")
        }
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
            """, [id, name, kind, try protect(record.string("secret"), context: "wallet_groups:\(id)"), network, identity])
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
        row["secret"] = try unprotect(row.string("secret"), context: "wallet_groups:\(id)")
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
                            """, [line, id, "\(platform) · \(uid)",
                                  try protect(row.string("secret"), context: "wallet_groups:\(id)"), network, identity,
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

    private func managementSummary(_ filter: String, _ bindings: [Any?], chain: Int) throws -> [String: Any] {
        let cursor = try statement("""
            SELECT b.amount, coalesce(b.incomplete, 8),
                   (SELECT count(*) FROM accounts a WHERE a.group_id = g.id)
            FROM wallet_groups g LEFT JOIN balance_totals b ON b.group_id = g.id AND b.network_id = ?
            WHERE \(filter)
            """, [chain] + bindings)
        defer { reset(cursor) }
        var amount: String?
        var accounts = 0, valued = 0, coverage = 0
        var status = sqlite3_step(cursor)
        while status == SQLITE_ROW {
            if let value = sqlite3_column_text(cursor, 0) {
                amount = addAmounts(amount ?? "0", String(cString: value))
                valued += 1
            }
            coverage |= Int(sqlite3_column_int64(cursor, 1))
            accounts += Int(sqlite3_column_int64(cursor, 2))
            status = sqlite3_step(cursor)
        }
        guard status == SQLITE_DONE else { throw WalletDatabaseError() }
        var summary: [String: Any] = ["accounts": accounts, "valued": valued, "coverage": coverage]
        summary["amount"] = amount
        return summary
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
        var page: [String: Any] = [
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
        if args["summary"] as? Bool == true {
            page["summary"] = try managementSummary(filter, bindings, chain: chain)
        }
        return page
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

    private func integer(_ sql: String, _ args: [Any?] = []) throws -> Int {
        guard let value = try query(sql, args).first?["value"] as? Int else { throw WalletDatabaseError() }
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
