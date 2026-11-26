import Foundation
import FlutterMacOS
import Security
import SQLCipher
import XCTest
@testable import Asterkeel_Wallet

final class RunnerTests: XCTestCase {
    private let session = "synthetic-preview"
    private let walletID = "legacy-private"
    private let key = String(repeating: "0", count: 63) + "1"
    private let address = "0x7E5F4552091A69125d5DfCb7b8C2659029395Bdf"
    private let tron = "TMVQGm1qAQYVdetCeGRRkTWYYrLXuHK2HC"

    func testEncryptedMigrationAliasCommitAndAbandonedPreview() throws {
        let token = UUID().uuidString
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("asterkeel-test-" + token)
        let service = "com.example.stoneWallet.wallet-database.test." + token
        defer {
            try? FileManager.default.removeItem(at: directory)
            SecItemDelete([
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: "wallet-database-v1",
                kSecAttrSynchronizable as String: false,
            ] as CFDictionary)
        }
        var database: MacWalletDatabase? = MacWalletDatabase(directory: directory, keychainService: service)
        let group: [String: Any] = [
            "id": walletID, "kind": "privateKey", "name": "Original",
            "secret": key, "network_id": 56, "identity": address.lowercased(),
            "accounts": [["account_index": 0, "name": "Legacy", "evm": address, "tron": tron]],
        ]
        _ = try database!.call("migrate", ["activeId": walletID + ":0", "groups": [group]])
        XCTAssertEqual(try summary(database!)["active_id"] as? String, walletID + ":0")

        try begin(database!)
        try stage(database!, [
            row(2, "Platform %_A", "00012"),
            row(3, "Other", "09876"),
            row(4, "Other", "09876"),
            row(5, "Other", "09876", network: 728126428),
        ])
        let counts = try finish(database!)
        XCTAssertEqual(counts, ["new": 1, "alias": 2, "duplicate": 1])
        XCTAssertEqual(try summary(database!)["groups_count"] as? Int, 1)
        _ = try database!.call("commitPreview", ["session": session])
        XCTAssertEqual(try summary(database!)["active_id"] as? String, walletID + ":0")
        XCTAssertEqual(try summary(database!)["groups_count"] as? Int, 2)
        XCTAssertEqual(try search(database!, "platform %_").map { $0["name"] as? String }, ["Original"])
        XCTAssertEqual(try search(database!, "098").count, 2)
        let aliases = try database!.call("aliasPage", ["id": walletID, "after": 0]) as? [[String: Any]]
        XCTAssertEqual(aliases?.compactMap { $0["uid"] as? String }, ["00012", "09876"])
        _ = try database!.call("rename", ["id": walletID, "name": "Renamed"])
        XCTAssertEqual(try search(database!, "0001").first?["name"] as? String, "Renamed")
        XCTAssertNil(try search(database!, "0001").first?["secret"])
        _ = try database!.call("cancelPreview", ["session": session])

        try begin(database!)
        try stage(database!, [row(2, "Other", "09876"), row(3, "Abandoned", "09999")])
        XCTAssertEqual(try finish(database!), ["alias": 1, "duplicate": 1])
        // Simulate quitting after a completed preview and before the commit.
        database = nil
        database = MacWalletDatabase(directory: directory, keychainService: service)
        XCTAssertEqual(try summary(database!)["groups_count"] as? Int, 2)
        XCTAssertThrowsError(try database!.call("commitPreview", ["session": session]))
        XCTAssertTrue(try search(database!, "abandoned").isEmpty)
        let selected = try XCTUnwrap(try summary(database!)["selected"] as? [String: Any])
        XCTAssertEqual(selected["evm"] as? String, address)
        XCTAssertEqual(selected["tron"] as? String, tron)

        // A mid-transaction failure must preserve the entire existing wallet book.
        try begin(database!)
        try stage(database!, [row(2, "Retry", "00200")])
        _ = try finish(database!)
        #if DEBUG
        database!.failNextCommit = true
        XCTAssertThrowsError(try database!.call("commitPreview", ["session": session]))
        XCTAssertTrue(try search(database!, "retry").isEmpty)
        #endif
        _ = try database!.call("commitPreview", ["session": session])
        XCTAssertEqual(try search(database!, "retry").count, 1)

        let secret = Data(key.utf8)
        for name in ["wallet.db", "wallet.db-wal", "wallet.db-shm"] {
            let url = directory.appendingPathComponent(name)
            guard FileManager.default.fileExists(atPath: url.path) else { continue }
            let bytes = try Data(contentsOf: url)
            XCTAssertNil(bytes.range(of: secret))
            XCTAssertFalse(bytes.starts(with: Data("SQLite format 3".utf8)))
        }
    }

    func testManagementCacheRemovalAndDerivationWatermark() throws {
        let token = UUID().uuidString
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(token)
        let service = "asterkeel.management-test." + token
        defer {
            try? FileManager.default.removeItem(at: directory)
            SecItemDelete([
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: "wallet-database-v1",
                kSecAttrSynchronizable as String: false,
            ] as CFDictionary)
        }
        var database: MacWalletDatabase? = MacWalletDatabase(directory: directory, keychainService: service)
        let accounts: [[String: Any]] = (0...2).map {
            ["account_index": $0, "name": "Account \($0)", "evm": address, "tron": tron]
        }
        let group: [String: Any] = [
            "id": walletID, "kind": "mnemonic", "name": "Original",
            "secret": "synthetic recovery phrase", "identity": address.lowercased(),
            "accounts": accounts,
        ]
        _ = try database!.call("migrate", ["activeId": walletID + ":2", "groups": [group]])
        let page = try XCTUnwrap(database!.call("managementPage", [:]) as? [String: Any])
        XCTAssertEqual(page["total"] as? Int, 1)
        let groups = try XCTUnwrap(page["groups"] as? [[String: Any]])
        XCTAssertNil(groups.first?["secret"])
        XCTAssertEqual((groups.first?["accounts"] as? [[String: Any]])?.count, 1)
        let amount = "12" + String(repeating: "0", count: 72)
        let cache: [String: Any] = [
            "id": walletID + ":2", "time": 1000,
            "records": [["chain": 56, "amount": amount, "payload": "[]", "failed": 0, "incomplete": 0]],
        ]
        XCTAssertEqual(try database!.call("saveBalance", cache) as? Bool, true)
        let preview = try XCTUnwrap(database!.call("prepareRemoval", ["account": walletID + ":2"]) as? [String: Any])
        let previewID = try XCTUnwrap(preview["token"] as? String)
        XCTAssertEqual(preview["accounts"] as? Int, 1)
        XCTAssertEqual(preview["active"] as? Bool, true)
        // Refreshes of replaceable balances must not invalidate deletion approval.
        XCTAssertEqual(try database!.call("saveBalance", cache) as? Bool, true)
        let failed: [String: Any] = [
            "id": walletID + ":2", "time": 2000,
            "records": [["chain": 56, "amount": "0", "payload": "[]", "failed": 1, "incomplete": 4]],
        ]
        XCTAssertEqual(try database!.call("saveBalance", failed) as? Bool, true)
        let refreshed = try XCTUnwrap(database!.call("managementPage", [:]) as? [String: Any])
        let cachedGroup = try XCTUnwrap((refreshed["groups"] as? [[String: Any]])?.first)
        XCTAssertEqual(cachedGroup["amount"] as? String, amount)
        XCTAssertEqual((cachedGroup["incomplete"] as? Int ?? 0) & 4, 4)
        XCTAssertEqual(cachedGroup["updated_at"] as? Int, 1000)
        #if DEBUG
        database!.failNextCommit = true
        XCTAssertThrowsError(try database!.call("commitRemoval", ["token": previewID]))
        XCTAssertEqual(try summary(database!)["accounts_count"] as? Int, 3)
        #endif
        _ = try database!.call("commitRemoval", ["token": previewID])
        XCTAssertEqual(try summary(database!)["accounts_count"] as? Int, 2)
        XCTAssertEqual(try summary(database!)["active_id"] as? String, walletID + ":0")
        let next = try XCTUnwrap(database!.call("derive", ["id": walletID]) as? [String: Any])
        XCTAssertEqual(next["next_index"] as? Int, 3)
        XCTAssertThrowsError(try database!.call("prepareRemoval", ["account": walletID + ":0"]))
        XCTAssertTrue(try XCTUnwrap(database!.call("balanceDetails", ["id": walletID]) as? [[String: Any]]).isEmpty)
        XCTAssertEqual(try database!.call("saveBalance", cache) as? Bool, false)
        let all = try XCTUnwrap(database!.call("prepareRemoval", ["query": "orig"]) as? [String: Any])
        _ = try database!.call("rename", ["id": walletID, "name": "Renamed"])
        XCTAssertThrowsError(try database!.call("commitRemoval", ["token": try XCTUnwrap(all["token"] as? String)]))
        let final = try XCTUnwrap(database!.call("prepareRemoval", ["ids": [walletID]]) as? [String: Any])
        _ = try database!.call("commitRemoval", ["token": try XCTUnwrap(final["token"] as? String)])
        XCTAssertEqual(try summary(database!)["groups_count"] as? Int, 0)
        XCTAssertNil(try summary(database!)["active_id"])
        database = nil
        database = MacWalletDatabase(directory: directory, keychainService: service)
        XCTAssertEqual(try summary(database!)["groups_count"] as? Int, 0)
        XCTAssertEqual(try database!.call("needsMigration", [:]) as? Bool, false)
    }

    func testManagementPaginationAndRankingAtScale() throws {
        let count = Int(ProcessInfo.processInfo.environment["ASTERKEEL_MANAGEMENT_ROWS"] ?? "146")!
        let token = UUID().uuidString
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(token)
        let service = "asterkeel.management-scale." + token
        defer {
            try? FileManager.default.removeItem(at: directory)
            SecItemDelete([
                kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                kSecAttrAccount as String: "wallet-database-v1", kSecAttrSynchronizable as String: false,
            ] as CFDictionary)
        }
        let database = MacWalletDatabase(directory: directory, keychainService: service)
        _ = try database.call("migrate", ["groups": []])
        let start = Date()
        for offset in stride(from: 0, to: count, by: 5000) {
            let groups: [[String: Any]] = (offset..<min(offset + 5000, count)).map { index in
                let identity = "0x" + String(repeating: "0", count: 40 - String(index + 1, radix: 16).count) + String(index + 1, radix: 16)
                return [
                    "id": "fixture-\(index)", "kind": "privateKey", "secret": key,
                    "network_id": index.isMultiple(of: 2) ? 56 : 728126428, "identity": identity,
                    "accounts": [["account_index": 0, "name": "Account", "evm": identity, "tron": tron]],
                ]
            }
            let names = (offset..<min(offset + 5000, count)).map { String(format: "Fixture %06d", $0) }
            let results = try XCTUnwrap(database.call("addPrivate", ["groups": groups, "names": names]) as? [String])
            XCTAssertTrue(results.allSatisfy { $0 == "new" })
        }
        for index in stride(from: 0, to: count, by: max(1, count / 100)) {
            _ = try database.call("saveBalance", [
                "id": "fixture-\(index):0", "time": 1000,
                "records": [["chain": index.isMultiple(of: 2) ? 56 : 728126428,
                    "amount": "\(index + 1)" + String(repeating: "0", count: 72),
                    "payload": "[]", "failed": 0, "incomplete": 0]],
            ])
        }
        var timings: [Double] = []
        for index in 0..<30 {
            let watch = Date()
            let args: [String: Any] = index.isMultiple(of: 2)
                ? ["query": "fixture", "chain": 56, "sort": "value"]
                : ["sort": "name", "offset": 50]
            let page = try XCTUnwrap(database.call("managementPage", args) as? [String: Any])
            XCTAssertEqual((page["groups"] as? [[String: Any]])?.count, 50)
            timings.append(Date().timeIntervalSince(watch) * 1000)
        }
        timings.sort()
        let previewStart = Date()
        let removal = try XCTUnwrap(database.call("prepareRemoval", ["chain": 56]) as? [String: Any])
        XCTAssertEqual(removal["wallets"] as? Int, (count + 1) / 2)
        _ = try database.call("commitRemoval", ["token": try XCTUnwrap(removal["token"] as? String)])
        XCTAssertEqual(try summary(database)["groups_count"] as? Int, count / 2)
        let size = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.fileSizeKey])
            .reduce(0) { $0 + ((try? $1.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) }
        print("management rows=\(count) query-p95-ms=\(timings[28]) removal-ms=\(Date().timeIntervalSince(previewStart) * 1000) total-seconds=\(Date().timeIntervalSince(start)) disk-bytes=\(size)")
    }

    func testCustomDerivationPathsPersistAndDuplicateInsertionRollsBack() throws {
        let token = UUID().uuidString
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("asterkeel-paths-" + token)
        let service = "com.example.stoneWallet.wallet-database.test." + token
        defer {
            try? FileManager.default.removeItem(at: directory)
            SecItemDelete([
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: "wallet-database-v1",
                kSecAttrSynchronizable as String: false,
            ] as CFDictionary)
        }
        var database: MacWalletDatabase? = MacWalletDatabase(directory: directory, keychainService: service)
        let group: [String: Any] = [
            "id": "root", "kind": "mnemonic", "name": "Root", "secret": "synthetic-test-phrase",
            "identity": "synthetic-root",
            "accounts": [["account_index": 0, "name": "First", "evm": address, "tron": tron]],
        ]
        _ = try database!.call("migrate", ["activeId": "root:0", "groups": [group]])
        let entry: [String: Any] = [
            "account_index": 1, "name": "Custom", "evm": "synthetic-evm", "tron": "synthetic-tron",
            "legacy_address_mode": 1,
            "evm_path": "m/44'/60'/0'/0/2", "tron_path": "m/44'/195'/0'/0/925183485",
        ]
        _ = try database!.call("addDerived", ["id": "root", "account": entry])
        database = nil
        database = MacWalletDatabase(directory: directory, keychainService: service)
        let selected = try XCTUnwrap(try summary(database!)["selected"] as? [String: Any])
        XCTAssertEqual(selected["legacy_address_mode"] as? Int, 1)
        XCTAssertEqual(selected["evm_path"] as? String, entry["evm_path"] as? String)
        XCTAssertEqual(selected["tron_path"] as? String, entry["tron_path"] as? String)
        let defaults = try XCTUnwrap(database!.call("derive", ["id": "root"]) as? [String: Any])
        XCTAssertEqual(defaults["next_index"] as? Int, 2)
        XCTAssertEqual(defaults["next_evm_path"] as? String, "m/44'/60'/0'/0/3")
        XCTAssertEqual(defaults["next_tron_path"] as? String, "m/44'/195'/0'/0/2")
        var duplicate = entry
        duplicate["account_index"] = 2
        for (column, value) in [("evm", "another-evm"), ("tron", "another-tron")] {
            var candidate = duplicate
            candidate[column] = value
            XCTAssertThrowsError(try database!.call("addDerived", ["id": "root", "account": candidate])) { error in
                XCTAssertEqual((error as? WalletDatabaseError)?.code, "derive_duplicate")
            }
        }
        XCTAssertEqual(try summary(database!)["accounts_count"] as? Int, 2)
        XCTAssertEqual(try summary(database!)["active_id"] as? String, "root:1")
        let page = try search(database!, "Custom")
        let visible = try XCTUnwrap((page.first?["accounts"] as? [[String: Any]])?.first)
        XCTAssertEqual(visible["tron_path"] as? String, entry["tron_path"] as? String)
        XCTAssertEqual(page.first?["next_evm_path"] as? String, "m/44'/60'/0'/0/3")
    }

    func testRecoveryTasksEncryptSecretsAndExportPrivateFiles() throws {
        let token = UUID().uuidString
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("asterkeel-recovery-" + token)
        let service = "com.example.stoneWallet.wallet-database.test." + token
        defer {
            try? FileManager.default.removeItem(at: directory)
            SecItemDelete([
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: "wallet-database-v1",
                kSecAttrSynchronizable as String: false,
            ] as CFDictionary)
        }
        var database: MacWalletDatabase? = MacWalletDatabase(directory: directory, keychainService: service)
        let phrase = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"
        let data = try JSONSerialization.data(withJSONObject: ["mnemonic": phrase, "cursor": 125])
        let payload = String(decoding: data, as: UTF8.self)
        _ = try database!.call("recovery.save", ["id": "task", "payload": payload, "updated_at": 1])
        database = nil
        database = MacWalletDatabase(directory: directory, keychainService: service)
        XCTAssertEqual(try database!.call("recovery.list", [:]) as? [String], [payload])
        let file = directory.appendingPathComponent("result.json")
        _ = try database!.call("recovery.export", ["path": file.path, "payload": "{\"matches\":[]}"])
        let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
        XCTAssertEqual((attributes[.posixPermissions] as? NSNumber)?.intValue, 0o600)
        database = nil
        let bytes = try Data(contentsOf: directory.appendingPathComponent("wallet.db"))
        XCTAssertNil(bytes.range(of: Data(phrase.utf8)))
    }

    func testUnauthenticatedPoolExportDoesNotOpenDatabase() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let database = MacWalletDatabase(directory: directory, keychainService: directory.lastPathComponent)
        let fakeApproval: [String: Any] = [
            "service": "https://example.test", "platform": "shop", "seed_id": "seed",
            "mnemonicExportAuthenticated": true,
        ]
        XCTAssertThrowsError(try database.call("pool.exportMnemonic", fakeApproval)) { error in
            XCTAssertEqual((error as? WalletDatabaseError)?.code, "seed_auth_failed")
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: directory.path))
    }

    private final class LegacyItems {
        let master = "wallet-database-v1"
        let device = "omni-pool-device-rsa"
        var records = ["wallet-database-v1": Data(repeating: 0x42, count: 32)]
        var protected = Set<String>()
        var cancel = false
        var unlocksOthers = false
        var revisions: [String: Date] = [:]
        var prompts: [String] = []
        var reads: [String] = []

        func lookup(_ query: CFDictionary, _ result: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus {
            let attributes = query as NSDictionary
            let account = attributes[kSecAttrAccount] as? String
            if attributes[kSecReturnAttributes] as? Bool == true {
                func metadata(_ name: String) -> [String: Any] {
                    let date = Date(timeIntervalSince1970: 1234)
                    return [kSecAttrAccount as String: name, kSecAttrCreationDate as String: date,
                            kSecAttrModificationDate as String: revisions[name] ?? date]
                }
                if let account {
                    guard records[account] != nil else { return errSecItemNotFound }
                    result?.pointee = metadata(account) as NSDictionary
                    return errSecSuccess
                }
                let names = records.keys.filter { $0 != master && $0 != device }
                result?.pointee = names.map(metadata) as NSArray
                return names.isEmpty ? errSecItemNotFound : errSecSuccess
            }
            guard let account, let data = records[account] else { return errSecItemNotFound }
            reads.append(account)
            if protected.contains(account) {
                var allowed = DarwinBoolean(false)
                guard SecKeychainGetUserInteractionAllowed(&allowed) == errSecSuccess,
                      allowed.boolValue else { return errSecInteractionNotAllowed }
                prompts.append(account)
                if cancel { return errSecUserCanceled }
                if unlocksOthers { protected.removeAll() }
            }
            result?.pointee = data as CFData
            return errSecSuccess
        }

        func open(_ directory: URL) -> MacWalletDatabase {
            MacWalletDatabase(directory: directory, keychainService: directory.lastPathComponent, keychainLookup: lookup)
        }

        func addDevice() throws -> Data {
            let attrs: [String: Any] = [kSecAttrKeyType as String: kSecAttrKeyTypeRSA, kSecAttrKeySizeInBits as String: 3072]
            let key = try XCTUnwrap(SecKeyCreateRandomKey(attrs as CFDictionary, nil))
            records[device] = try XCTUnwrap(SecKeyCopyExternalRepresentation(key, nil)) as Data
            let publicKey = try XCTUnwrap(SecKeyCopyPublicKey(key))
            return try XCTUnwrap(SecKeyCopyExternalRepresentation(publicKey, nil)) as Data
        }
    }

    func testSingleUnlockMigratesSettingsAndKeepsTheAuthorizedDevice() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let old = LegacyItems()
        let publicKey = try old.addDevice()
        let profile = "stone_wallet.v1.omni_s3.connection.test"
        let progress = "stone_wallet.v2.omni_connection.test.platform.a.s3"
        let value = "合成凭据-🦊\u{0}-synthetic-only"
        old.records[profile] = Data(value.utf8)
        old.records[progress] = Data()
        old.records["another.application"] = Data("unrelated".utf8)
        old.protected = [old.master]
        var database: MacWalletDatabase? = old.open(directory)
        let status = try XCTUnwrap(database!.call("storage.status", ["authorize": true]) as? [String: Any])
        XCTAssertEqual(status["pending"] as? [String], [])
        XCTAssertEqual(old.prompts, [old.master])
        XCTAssertFalse(old.reads.contains("another.application"))
        let readsAfterImport = old.reads.count
        XCTAssertEqual(try database!.call("storage.read", ["key": profile]) as? String, value)
        XCTAssertEqual(try database!.call("storage.read", ["key": progress]) as? String, "")
        for _ in 0..<16 {
            let identity = try XCTUnwrap(database!.call("pool.device", [:]) as? FlutterStandardTypedData)
            XCTAssertEqual(identity.data, publicKey)
            let message = FlutterStandardTypedData(bytes: Data("synthetic request".utf8))
            let signature = try XCTUnwrap(database!.call("pool.sign", ["message": message, "public_key": identity]) as? FlutterStandardTypedData)
            XCTAssertEqual(try database!.call("pool.verify", ["key": identity, "signature": signature, "message": message]) as? Bool, true)
            _ = try database!.call("storage.write", ["key": progress, "value": "synced"])
        }
        XCTAssertEqual(old.reads.count, readsAfterImport)
        XCTAssertThrowsError(try database!.call("storage.read", ["key": old.device]))
        XCTAssertThrowsError(try database!.call("pool.sign", [
            "message": FlutterStandardTypedData(bytes: Data()), "public_key": FlutterStandardTypedData(bytes: Data([1])),
        ]))
        _ = try database!.call("storage.delete", ["key": profile])
        database = nil
        old.protected = [old.device, profile, progress]
        database = old.open(directory)
        XCTAssertNil(try database!.call("storage.read", ["key": profile]))
        XCTAssertEqual(try database!.call("storage.read", ["key": progress]) as? String, "synced")
        XCTAssertEqual((try database!.call("pool.device", [:]) as? FlutterStandardTypedData)?.data, publicKey)
        XCTAssertEqual(old.reads.suffix(from: readsAfterImport), [old.master])
        XCTAssertEqual(old.records[profile], Data(value.utf8))
        database = nil
        let bytes = try Data(contentsOf: directory.appendingPathComponent("wallet.db"))
        XCTAssertNil(bytes.range(of: Data(value.utf8)))
        XCTAssertNil(bytes.range(of: try XCTUnwrap(old.records[old.device])))
    }

    func testCancelledUnlockDoesNotPromptAgainForQueuedOrRetriedOperations() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let old = LegacyItems()
        old.protected = [old.master]
        old.cancel = true
        let database = old.open(directory)
        XCTAssertThrowsError(try database.call("pool.device", [:]))
        XCTAssertTrue(old.prompts.isEmpty)
        for method in ["storage.status", "storage.retry", "storage.read", "pool.device", "summary"] {
            XCTAssertThrowsError(try database.call(method, ["authorize": true, "key": "stone_wallet.test"]))
        }
        XCTAssertEqual(old.prompts, [old.master])
        XCTAssertFalse(FileManager.default.fileExists(atPath: directory.appendingPathComponent("wallet.db").path))
        old.protected = []
        let status = try XCTUnwrap(database.call("storage.retry", [:]) as? [String: Any])
        XCTAssertEqual(status["pending"] as? [String], [])
        XCTAssertEqual(old.prompts.count, 1)
    }

    func testSingleUnlockCanBeRequestedImmediatelyAfterCancellation() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let old = LegacyItems()
        let legacy = "stone_wallet.v1.omni_s3.connection.example"
        old.records[legacy] = Data("fixture".utf8)
        old.protected = [old.master, legacy]
        let database = old.open(directory)
        func expectLocked(_ method: String, _ arguments: [String: Any] = [:]) {
            XCTAssertThrowsError(try database.call(method, arguments)) {
                XCTAssertEqual(($0 as? WalletDatabaseError)?.code, "wallet_unlock_required")
            }
        }

        expectLocked("storage.status")
        XCTAssertTrue(old.prompts.isEmpty)
        old.cancel = true
        expectLocked("storage.authorize")
        expectLocked("storage.status", ["authorize": true])
        expectLocked("storage.retry")
        XCTAssertEqual(old.prompts, [old.master])

        old.cancel = false
        let opened = try XCTUnwrap(database.call("storage.authorize", [:]) as? [String: Any])
        XCTAssertEqual(opened["pending"] as? [String], [legacy])
        _ = try database.call("storage.retry", ["authorize": true])
        XCTAssertEqual(old.prompts, [old.master, old.master])
        let imported = try XCTUnwrap(database.call("storage.authorize", [:]) as? [String: Any])
        XCTAssertEqual(imported["pending"] as? [String], [])
        XCTAssertEqual(old.prompts, [old.master, old.master, legacy])
    }

    func testSingleUnlockChecksAnAlreadyAccessibleDatabaseWithoutPromptingForLegacyItems() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let old = LegacyItems()
        let legacy = "stone_wallet.test.legacy"
        old.records[legacy] = Data("fixture".utf8)
        old.protected = [old.master, legacy]
        var database: MacWalletDatabase? = old.open(directory)
        XCTAssertThrowsError(try database!.call("storage.status", [:]))
        old.protected.remove(old.master)
        let result = try XCTUnwrap(database!.call("storage.authorize", [:]) as? [String: Any])
        XCTAssertEqual(result["pending"] as? [String], [legacy])
        XCTAssertTrue(old.prompts.isEmpty)

        database = nil
        old.records.removeValue(forKey: old.master)
        database = old.open(directory)
        XCTAssertThrowsError(try database!.call("storage.authorize", [:])) {
            XCTAssertEqual(($0 as? WalletDatabaseError)?.code, "wallet_keychain")
        }
        XCTAssertTrue(old.prompts.isEmpty)
    }

    func testSingleUnlockResumesEveryLegacyItemMadeReadableByOneApproval() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let old = LegacyItems()
        let publicKey = try old.addDevice()
        let profile = "stone_wallet.v1.omni_s3.connection.example"
        old.records[profile] = Data("synthetic-profile".utf8)
        old.protected = [old.device, profile]
        old.unlocksOthers = true
        let database = old.open(directory)
        let status = try XCTUnwrap(database.call("storage.status", ["authorize": true]) as? [String: Any])
        XCTAssertEqual(status["pending"] as? [String], [])
        XCTAssertEqual(old.prompts, [old.device])
        XCTAssertEqual(try database.call("storage.read", ["key": profile]) as? String, "synthetic-profile")
        XCTAssertEqual((try database.call("pool.device", [:]) as? FlutterStandardTypedData)?.data, publicKey)
    }

    func testLegacyLoginKeychainItemsImportFromTheirOriginalServices() throws {
        let token = UUID().uuidString
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(token)
        let service = "com.example.stoneWallet.wallet-database.test." + token
        let settings = service + ".settings"
        let old = LegacyItems()
        let publicKey = try old.addDevice()
        let profile = "stone_wallet.test.s3"
        var previous = DarwinBoolean(false)
        XCTAssertEqual(SecKeychainGetUserInteractionAllowed(&previous), errSecSuccess)
        XCTAssertEqual(SecKeychainSetUserInteractionAllowed(false), errSecSuccess)
        defer {
            for name in [service, settings] {
                SecItemDelete([kSecClass: kSecClassGenericPassword, kSecAttrService: name] as CFDictionary)
            }
            _ = SecKeychainSetUserInteractionAllowed(previous.boolValue)
            try? FileManager.default.removeItem(at: directory)
        }
        func add(_ value: Data, _ account: String, _ scope: String) throws {
            let status = SecItemAdd([
                kSecClass: kSecClassGenericPassword, kSecAttrService: scope, kSecAttrAccount: account,
                kSecAttrSynchronizable: false, kSecValueData: value,
            ] as CFDictionary, nil)
            guard status == errSecSuccess else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
        }
        try add(try XCTUnwrap(old.records[old.master]), old.master, service)
        try add(try XCTUnwrap(old.records[old.device]), old.device, service)
        try add(Data("synthetic-s3".utf8), profile, settings)
        try add(Data([0xff]), "other.app", settings)
        var database: MacWalletDatabase? = MacWalletDatabase(directory: directory, keychainService: service)
        let result = try XCTUnwrap(database!.call("storage.status", [:]) as? [String: Any])
        XCTAssertEqual(result["pending"] as? [String], [])
        XCTAssertEqual(try database!.call("storage.read", ["key": profile]) as? String, "synthetic-s3")
        XCTAssertEqual((try database!.call("pool.device", [:]) as? FlutterStandardTypedData)?.data, publicKey)
        database = nil
        XCTAssertEqual(SecItemDelete([kSecClass: kSecClassGenericPassword, kSecAttrService: settings] as CFDictionary), errSecSuccess)
        database = MacWalletDatabase(directory: directory, keychainService: service)
        XCTAssertEqual(try database!.call("storage.read", ["key": profile]) as? String, "synthetic-s3")
        XCTAssertEqual((try database!.call("pool.device", [:]) as? FlutterStandardTypedData)?.data, publicKey)
    }

    func testProtectedLegacyItemsWaitSilentlyAndPartialImportCanResume() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let old = LegacyItems()
        let publicKey = try old.addDevice()
        let config = "stone_wallet.v2.omni_connection.example"
        let s3 = "stone_wallet.v1.omni_s3.connection.example"
        old.records[config] = Data("old-config".utf8)
        old.records[s3] = Data("s3-profile".utf8)
        old.protected = [old.device, s3]
        var database: MacWalletDatabase? = old.open(directory)
        let pending = try XCTUnwrap(database!.call("storage.status", [:]) as? [String: Any])
        XCTAssertEqual(pending["pending"] as? [String], [old.device, s3])
        XCTAssertThrowsError(try database!.call("pool.device", [:]))
        XCTAssertThrowsError(try database!.call("storage.write", ["key": s3, "value": "new"]))
        _ = try database!.call("storage.retry", [:])
        XCTAssertTrue(old.prompts.isEmpty)
        let one = try XCTUnwrap(database!.call("storage.retry", ["authorize": true]) as? [String: Any])
        XCTAssertEqual(one["pending"] as? [String], [s3])
        XCTAssertEqual(one["can_authorize"] as? Bool, false)
        _ = try database!.call("storage.retry", ["authorize": true])
        XCTAssertEqual(old.prompts, [old.device])
        database = nil
        // The previous version can still update its originals after an interrupted upgrade.
        old.records[config] = Data("newer-config".utf8)
        old.protected = []
        database = old.open(directory)
        XCTAssertEqual(try database!.call("storage.read", ["key": config]) as? String, "newer-config")
        XCTAssertEqual((try database!.call("pool.device", [:]) as? FlutterStandardTypedData)?.data, publicKey)
        XCTAssertEqual(old.prompts.count, 1)
    }

    func testEstablishedWalletWorksWhileIndependentPermissionsArePending() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let old = LegacyItems()
        var database: MacWalletDatabase? = old.open(directory)
        let group: [String: Any] = [
            "id": walletID, "kind": "privateKey", "name": "Existing", "secret": key, "network_id": 56,
            "identity": address.lowercased(), "accounts": [["account_index": 0, "name": "Account", "evm": address, "tron": tron]],
        ]
        _ = try database!.call("migrate", ["groups": [group], "activeId": walletID + ":0"])
        database = nil
        var handle: OpaquePointer?
        XCTAssertEqual(sqlite3_open(directory.appendingPathComponent("wallet.db").path, &handle), SQLITE_OK)
        let syntheticPassphrase = String(repeating: "B", count: 32)
        XCTAssertEqual(Data(syntheticPassphrase.utf8), old.records[old.master])
        XCTAssertEqual(sqlite3_exec(handle, "PRAGMA key = '\(syntheticPassphrase)'", nil, nil, nil), SQLITE_OK)
        XCTAssertEqual(sqlite3_exec(handle, "DROP TABLE wallet_storage; PRAGMA user_version=7", nil, nil, nil), SQLITE_OK)
        XCTAssertEqual(sqlite3_close(handle), SQLITE_OK)

        let callback = "stone_wallet.v1.omni_callback.example"
        let protected = (0..<23).map { String(format: "stone_wallet.v1.omni_refill.%02d", $0) } + [callback]
        let preference = "stone_wallet.v1.app_preferences"
        let deleted = "stone_wallet.test.removed"
        old.records[preference] = Data("before".utf8)
        old.records[deleted] = Data("old setting".utf8)
        for name in protected { old.records[name] = Data("original".utf8) }
        old.protected = Set(protected)
        database = old.open(directory)
        func status(_ authorize: Bool = false) throws -> [String: Any] {
            try XCTUnwrap(database!.call("storage.status", ["authorize": authorize]) as? [String: Any])
        }
        let first = try status(true)
        XCTAssertEqual(first["wallet_available"] as? Bool, true)
        XCTAssertEqual(first["omni_available"] as? Bool, false)
        XCTAssertEqual((first["pending"] as? [String])?.count, 23)
        XCTAssertEqual(try summary(database!)["active_id"] as? String, walletID + ":0")
        XCTAssertThrowsError(try database!.call("pool.device", [:]))
        XCTAssertThrowsError(try database!.call("storage.delete", ["key": protected[1]]))
        _ = try database!.call("storage.write", ["key": preference, "value": "after"])
        _ = try database!.call("storage.delete", ["key": deleted])
        database = nil
        database = old.open(directory)
        XCTAssertEqual((try status(true)["pending"] as? [String])?.count, 22)
        XCTAssertEqual(old.prompts, Array(protected.prefix(2)))
        XCTAssertEqual(try database!.call("storage.read", ["key": preference]) as? String, "after")
        XCTAssertNil(try database!.call("storage.read", ["key": deleted]))
        database = nil
        old.records[protected[0]] = Data("updated elsewhere".utf8)
        old.revisions[protected[0]] = Date(timeIntervalSince1970: 2345)
        database = old.open(directory)
        XCTAssertEqual((try status()["pending"] as? [String])?.count, 23)
        XCTAssertThrowsError(try database!.call("storage.read", ["key": protected[0]]))
        old.protected = [callback]
        let onlyCallback = try XCTUnwrap(database!.call("storage.retry", [:]) as? [String: Any])
        XCTAssertEqual(onlyCallback["pending"] as? [String], [callback])
        XCTAssertEqual(onlyCallback["omni_available"] as? Bool, true)
        old.protected = []
        _ = try database!.call("storage.retry", [:])
        XCTAssertEqual(try database!.call("storage.read", ["key": protected[0]]) as? String, "updated elsewhere")
        XCTAssertEqual(try database!.call("storage.read", ["key": preference]) as? String, "after")
        XCTAssertNil(try database!.call("storage.read", ["key": deleted]))
        XCTAssertEqual(try summary(database!)["groups_count"] as? Int, 1)
    }

    func testPlatformPoolsUseIndependentIndicesAndPersistentDeviceKey() throws {
        let token = UUID().uuidString
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("asterkeel-pools-" + token)
        let directory = root.appendingPathComponent("Wallet")
        let service = "com.example.stoneWallet.wallet-database.test." + token
        defer {
            try? FileManager.default.removeItem(at: root)
            for account in ["wallet-database-v1", "omni-pool-device-rsa"] {
                SecItemDelete([
                    kSecClass as String: kSecClassGenericPassword,
                    kSecAttrService as String: service,
                    kSecAttrAccount as String: account,
                    kSecAttrSynchronizable as String: false,
                ] as CFDictionary)
            }
        }
        let mnemonic = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"
        let scope: [String: Any] = ["service": "https://example.test", "platform": "shop"]
        let sibling: [String: Any] = ["service": "https://example.test", "platform": "other"]
        var database: MacWalletDatabase? = MacWalletDatabase(directory: directory, keychainService: service)
        let folder = try XCTUnwrap(database!.call("pool.defaultBackupDirectory", scope) as? String)
        XCTAssertEqual(try database!.call("pool.defaultBackupDirectory", sibling) as? String, folder)
        XCTAssertNotEqual(try database!.call("pool.defaultBackupDirectory", ["service":"different"]) as? String, folder)
        let access = try XCTUnwrap(database!.call("pool.beginBackupAccess", ["managed":true, "directory":folder]) as? [String: Any])
        XCTAssertNil(access["bookmark"])
        _ = try database!.call("pool.endBackupAccess", access)
        XCTAssertEqual(try database!.call("pool.backupRevision", scope) as? String, "0/0/0")
        let create: [String: Any] = [
            "id": "seed", "mnemonic": mnemonic, "identity": "synthetic-identity",
            "bsc_next": 0, "tron_next": 0,
        ]
        _ = try database!.call("pool.create", scope.merging(create) { _, b in b })
        XCTAssertEqual(try database!.call("pool.backupRevision", scope) as? String, "1/0/0")
        XCTAssertThrowsError(try database!.call("pool.create", sibling.merging(create) { _, b in b }))
        XCTAssertEqual(try database!.call("pool.hasSeed", sibling) as? Bool, false)
        _ = try database!.call("pool.saveSnapshot", sibling.merging([
            "payload": #"{"inventory":[{"chain":"bsc","available":3,"allocated":7,"threshold":5}],"addresses":[],"synced_at":"2026-11-18T12:00:00Z"}"#,
        ]) { _, other in other })
        let requestedScopes = ["scopes": #"[{"service":"https://example.test","platform":"other"},{"service":"https://different.test","platform":"other"}]"#]
        let legacyOverview = try XCTUnwrap(database!.call("pool.inventoryOverview", requestedScopes) as? [[String: Any]])
        XCTAssertEqual(legacyOverview.count, 1)
        XCTAssertEqual(legacyOverview.first?["checked_at"] as? String, "2026-11-18T12:00:00Z")
        XCTAssertTrue((legacyOverview.first?["inventory"] as? String)?.contains(#""available":3"#) == true)
        XCTAssertNil(legacyOverview.first?["payload"])
        for (count, time) in [(11, "2026-11-19T12:00:00Z"), (4, "2026-11-19T11:00:00Z")] {
            _ = try database!.call("pool.saveInventory", sibling.merging([
                "inventory": "[{\"chain\":\"bsc\",\"available\":\(count)}]",
                "checked_at": time,
            ]) { _, new in new })
        }
        let refreshedOverview = try XCTUnwrap(database!.call("pool.inventoryOverview", requestedScopes) as? [[String: Any]])
        XCTAssertEqual(refreshedOverview.count, 1)
        XCTAssertEqual(refreshedOverview.first?["checked_at"] as? String, "2026-11-19T12:00:00Z")
        XCTAssertTrue((refreshedOverview.first?["inventory"] as? String)?.contains(#""available":11"#) == true)
        let originalSnapshot = try database!.call("pool.snapshot", sibling) as? String
        XCTAssertTrue(originalSnapshot?.contains(#""available":3"#) == true)
        XCTAssertEqual(try database!.call("pool.localPlatforms", [
            "service": "https://example.test",
        ]) as? [String], ["other", "shop"])
        XCTAssertEqual(try database!.call("pool.localPlatforms", [
            "service": "https://different.test",
        ]) as? [String], [])
        let batch = scope.merging([
            "id": "batch", "seed": "seed", "chain": "bsc", "first_index": 0,
            "count": 2, "payload": #"{"addresses":[{"address":"fixture-1"},{"address":"fixture-2"}]}"#,
        ]) { _, b in b }
        _ = try database!.call("pool.generate", batch)
        XCTAssertTrue((try database!.call("pool.backupRevision", scope) as? String)?.hasPrefix("1/1/") == true)
        XCTAssertEqual(try database!.call("pool.backupRevision", sibling) as? String, "0/0/0")
        XCTAssertThrowsError(try database!.call("pool.generate", batch))
        let currentSnapshot = scope.merging(["payload": #"{"inventory":[],"addresses":[]}"#]) { _, new in new }
        _ = try database!.call("pool.saveSnapshot", currentSnapshot)
        _ = try database!.call("pool.markUploaded", scope.merging([
            "ids": [["id": "batch"]], "sync_addresses": true,
        ]) { _, new in new })
        XCTAssertEqual(try database!.call("pool.needsAddressSync", sibling) as? Bool, false)
        let collision = batch.merging(["first_index": 2]) { _, b in b }
        XCTAssertThrowsError(try database!.call("pool.generate", collision))
        let active = try XCTUnwrap(database!.call("pool.active", scope) as? [String: Any])
        XCTAssertEqual(active["bsc_next"] as? Int, 2)
        XCTAssertEqual(active["tron_next"] as? Int, 0)
        let seedIndex = try XCTUnwrap(database!.call("pool.seedSummaries", scope) as? [[String: Any]])
        XCTAssertEqual(seedIndex.first?["id"] as? String, "seed")
        XCTAssertNil(seedIndex.first?["mnemonic"])
        let export = scope.merging(["seed_id": "seed"]) { _, new in new }
        XCTAssertEqual(try database!.call("pool.exportMnemonic", export, mnemonicExportAuthenticated: true) as? String, mnemonic)
        let wrongPlatform = sibling.merging(["seed_id": "seed"]) { _, new in new }
        XCTAssertNil(try database!.call("pool.exportMnemonic", wrongPlatform, mnemonicExportAuthenticated: true))
        let otherService: [String: Any] = ["service": "https://different.test", "platform": "shop", "seed_id": "seed"]
        XCTAssertNil(try database!.call("pool.exportMnemonic", otherService, mnemonicExportAuthenticated: true))
        let historicalPhrase = "legal winner thank year wave sausage worth useful legal winner thank yellow"
        let historicalSeed = create.merging([
            "id": "previous-seed", "identity": "previous-identity", "mnemonic": historicalPhrase,
            "tron_next": 99,
        ]) { _, new in new }
        let replacement = create.merging([
            "id": "replacement-seed", "identity": "replacement-identity",
        ]) { _, new in new }
        _ = try database!.call("pool.restore", sibling.merging([
            "seeds": [historicalSeed], "batches": [[String: Any]](), "active": replacement,
        ]) { _, new in new })
        let restoredSeedIndex = try XCTUnwrap(database!.call("pool.seedSummaries", sibling) as? [[String: Any]])
        XCTAssertEqual(restoredSeedIndex.compactMap { $0["id"] as? String }, ["replacement-seed", "previous-seed"])
        XCTAssertEqual(restoredSeedIndex.last?["tron_next"] as? Int, 99)
        XCTAssertEqual(try database!.call("pool.exportMnemonic", sibling.merging([
            "seed_id": "previous-seed",
        ]) { _, new in new }, mnemonicExportAuthenticated: true) as? String, historicalPhrase)
        let publicKey = try XCTUnwrap(database!.call("pool.device", [:]) as? FlutterStandardTypedData)
        let input = FlutterStandardTypedData(bytes: Data("synthetic request".utf8))
        let proof = try XCTUnwrap(database!.call("pool.sign", ["message": input]) as? FlutterStandardTypedData)
        XCTAssertEqual(try database!.call("pool.verify", [
            "key": publicKey, "message": input, "signature": proof,
        ]) as? Bool, true)
        let logId = try XCTUnwrap(database!.call("pool.logStart", scope.merging([
            "operation": "upload", "batch_id": "batch", "started_at": "2026-11-19T10:52:00Z",
        ]) { _, new in new }) as? Int)
        let event = #"{"type":"request","method":"POST","request_id":"fixture"}"#
        _ = try database!.call("pool.logEvent", scope.merging([
            "id": logId, "payload": event,
        ]) { _, new in new })
        XCTAssertEqual(try database!.call("pool.logEvents", sibling.merging([
            "id": logId,
        ]) { _, new in new }) as? [String], [])
        database = nil
        database = MacWalletDatabase(directory: directory, keychainService: service)
        let reopened = try XCTUnwrap(database!.call("pool.device", [:]) as? FlutterStandardTypedData)
        XCTAssertEqual(reopened.data, publicKey.data)
        let list = try XCTUnwrap(database!.call("pool.list", scope) as? [[String: Any]])
        XCTAssertEqual(list.first?["backed_up"] as? Int, 0)
        XCTAssertEqual(list.first?["uploaded"] as? Int, 1)
        XCTAssertEqual(list.first?["address_count"] as? Int, 2)
        XCTAssertEqual(list.count, 1)
        XCTAssertEqual(try database!.call("pool.needsAddressSync", scope) as? Bool, true)
        _ = try database!.call("pool.saveSnapshot", currentSnapshot)
        XCTAssertEqual(try database!.call("pool.needsAddressSync", scope) as? Bool, false)
        let history = try XCTUnwrap(database!.call("pool.logRuns", scope.merging([
            "before": Int.max,
        ]) { _, new in new }) as? [[String: Any]])
        XCTAssertEqual(history.first?["outcome"] as? String, "interrupted")
        XCTAssertEqual(try database!.call("pool.logEvents", scope.merging([
            "id": logId,
        ]) { _, new in new }) as? [String], [event])
        let bytes = try Data(contentsOf: directory.appendingPathComponent("wallet.db"))
        XCTAssertNil(bytes.range(of: Data(mnemonic.utf8)))
        XCTAssertFalse(bytes.starts(with: Data("SQLite format 3".utf8)))
    }

    private func row(_ line: Int, _ platform: String, _ uid: String, network: Int = 56) -> [String: Any] {
        [
            "line": line, "status": "valid", "platform": platform, "uid": uid, "network": network,
            "identity": network == 56 ? address.lowercased() : tron, "evm": address,
            "tron": tron, "address": network == 56 ? address : tron, "secret": key,
        ]
    }

    private func summary(_ database: MacWalletDatabase) throws -> [String: Any] {
        try XCTUnwrap(database.call("summary", [:]) as? [String: Any])
    }

    private func search(_ database: MacWalletDatabase, _ query: String) throws -> [[String: Any]] {
        try XCTUnwrap(database.call("walletPage", ["query": query]) as? [[String: Any]])
    }

    private func begin(_ database: MacWalletDatabase) throws {
        _ = try database.call("beginPreview", ["session": session, "accountName": "Account 1"])
    }

    private func stage(_ database: MacWalletDatabase, _ rows: [[String: Any]]) throws {
        _ = try database.call("stage", ["session": session, "rows": rows])
    }

    private func finish(_ database: MacWalletDatabase) throws -> [String: Int] {
        let rows = try XCTUnwrap(database.call("finishPreview", ["session": session]) as? [[String: Any]])
        return Dictionary(uniqueKeysWithValues: try rows.map { row in
            (try XCTUnwrap(row["status"] as? String), try XCTUnwrap(row["count"] as? Int))
        })
    }
}
