import Foundation
import CryptoKit
import FlutterMacOS
import Security
import SQLCipher

/// Runs the real SQLCipher implementation against a disposable database and a unique test Keychain item.
@main
struct FundNativeStorageCheck {
    static func require(_ condition: Bool, _ reason: String) throws {
        if !condition { throw NSError(domain: "FundNativeStorageCheck", code: 1, userInfo: [NSLocalizedDescriptionKey: reason]) }
    }
    static func digest(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func main() throws {
        let token = UUID().uuidString
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("asterkeel-funds-test-" + token)
        let service = "asterkeel.synthetic.funds-test." + token
        let keyQuery: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service, kSecAttrAccount as String: "wallet-database-v1",
            kSecAttrSynchronizable as String: false]
        defer {
            SecItemDelete(keyQuery as CFDictionary)
            var scoped = keyQuery
            scoped[kSecAttrAccount as String] = "omni-background-v1"
            SecItemDelete(scoped as CFDictionary)
            try? FileManager.default.removeItem(at: directory)
        }
        let phrase = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"
        var database: MacWalletDatabase? = MacWalletDatabase(directory: directory, keychainService: service)
        let group: [String: Any] = ["id": "synthetic-group", "name": "Synthetic", "kind": "mnemonic", "secret": phrase,
            "identity": "synthetic-identity", "accounts": [["account_index": 0, "name": "Synthetic account",
                "evm": "0x1111111111111111111111111111111111111111", "tron": "TMVQGm1qAQYVdetCeGRRkTWYYrLXuHK2HC",
                "evm_path": "m/44'/60'/0'/0/0", "tron_path": "m/44'/195'/0'/0/0"]]]
        _ = try database!.call("migrate", ["groups": [group], "activeId": "synthetic-group:0"])
        database = nil
        // Recreate the schema-6 boundary while retaining the wallet and its original encryption key.
        var lookup = keyQuery
        lookup[kSecReturnData as String] = true
        var keyResult: CFTypeRef?
        try require(SecItemCopyMatching(lookup as CFDictionary, &keyResult) == errSecSuccess, "test encryption key not found")
        var key = keyResult as! Data
        defer { key.resetBytes(in: key.indices) }
        var handle: OpaquePointer?
        try require(sqlite3_open_v2(directory.appendingPathComponent("wallet.db").path, &handle, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK, "test database open failed")
        try require(key.withUnsafeBytes { sqlite3_key(handle, $0.baseAddress, Int32($0.count)) } == SQLITE_OK, "SQLCipher key failed")
        try require(sqlite3_exec(handle, "DROP TABLE fund_source_locks; DROP TABLE fund_records; DROP TABLE wallet_storage; PRAGMA user_version=6", nil, nil, nil) == SQLITE_OK, "schema-6 fixture failed")
        sqlite3_close(handle)
        database = MacWalletDatabase(directory: directory, keychainService: service)
        let owner = try database!.call("funds.walletAccount", ["id": "synthetic-group:0"]) as! [String: Any]
        try require(owner["secret"] as? String == phrase, "migration changed a wallet secret")
        let gasGroup: [String: Any] = ["id": "synthetic-gas", "name": "", "kind": "privateKey",
            "network_id": 56, "identity": "0x2222222222222222222222222222222222222222",
            "secret": String(repeating: "0", count: 63) + "2",
            "accounts": [["account_index": 0, "name": "Gas account",
                "evm": "0x2222222222222222222222222222222222222222", "tron": "TMVQGm1qAQYVdetCeGRRkTWYYrLXuHK2HC"]]]
        let gasPayload = #"{"account":"56:0x2222222222222222222222222222222222222222","topUpCap":"100","dailyCap":"1000"}"#
        var gasArgs: [String: Any] = ["groups": [gasGroup], "names": ["Gas wallet"], "select": false, "gasWallet": gasPayload]
        do {
            _ = try database!.call("addPrivate", gasArgs)
            throw NSError(domain: "FundNativeStorageCheck", code: 4)
        } catch is WalletDatabaseError {
            let summaryAfterFailure = try database!.call("summary", [:]) as! [String: Any]
            let gasAfterFailure = try database!.call("funds.get", ["kind": "gas_wallet", "id": "56"])
            try require(summaryAfterFailure["groups_count"] as? Int == 1, "failed gas configuration left a new wallet")
            try require(gasAfterFailure == nil, "failed gas configuration left a record")
        }
        gasArgs["gasWalletTime"] = 1
        let added = try database!.call("addPrivate", gasArgs) as? [String]
        let summaryAfterSetup = try database!.call("summary", [:]) as! [String: Any]
        try require(added == ["new"], "gas wallet was not added")
        try require(summaryAfterSetup["active_id"] as? String == "synthetic-group:0", "adding a gas wallet changed the active account")
        let oneDollar = "1" + String(repeating: "0", count: 72)
        let twoDollars = "2" + String(repeating: "0", count: 72)
        _ = try database!.call("saveBalance", ["id": "synthetic-group:0", "time": 1,
            "records": [["chain": 56, "amount": oneDollar, "payload": "[]", "failed": 0, "incomplete": 0]]])
        _ = try database!.call("saveBalance", ["id": "synthetic-gas:0", "time": 1,
            "records": [["chain": 56, "amount": twoDollars, "payload": "[]", "failed": 0, "incomplete": 2]]])
        let summaryPage = try database!.call("managementPage", ["summary": true, "offset": 50]) as! [String: Any]
        let summaryTotals = summaryPage["summary"] as! [String: Any]
        try require(summaryTotals["amount"] as? String == "3" + String(repeating: "0", count: 72)
                    && summaryTotals["accounts"] as? Int == 2 && summaryTotals["valued"] as? Int == 2
                    && summaryTotals["coverage"] as? Int == 2, "account summary was limited by pagination or lost coverage")
        let mnemonicPage = try database!.call("managementPage", ["summary": true, "kind": "mnemonic", "chain": 56, "enabled": [56]]) as! [String: Any]
        let mnemonicTotals = mnemonicPage["summary"] as! [String: Any]
        try require(mnemonicTotals["amount"] as? String == oneDollar && mnemonicTotals["accounts"] as? Int == 1,
                    "account summary did not respect category and chain filters")
        let payload = "{\"hash\":\"synthetic-hash\",\"state\":\"signed\"}"
        _ = try database!.call("funds.write", ["records": [["kind": "transaction", "id": "signed", "payload": payload]],
            "time": 1, "lock_batch": "batch-a", "sources": ["wallet:synthetic-group:0", "56:synthetic-address"]])
        do {
            _ = try database!.call("funds.write", ["records": [["kind": "transaction", "id": "must-rollback", "payload": "{}"]],
                "time": 2, "lock_batch": "batch-b", "sources": ["wallet:synthetic-group:0"]])
            throw NSError(domain: "FundNativeStorageCheck", code: 2)
        } catch let error as WalletDatabaseError { try require(error.code == "fund_source_busy", "wrong lock failure") }
        let rolledBack = try database!.call("funds.get", ["kind": "transaction", "id": "must-rollback"])
        try require(rolledBack == nil, "conflicting lock failed to roll back the journal")
        let removal = try database!.call("prepareRemoval", ["ids": ["synthetic-group"], "excluded": []]) as! [String: Any]
        do {
            _ = try database!.call("commitRemoval", ["token": removal["token"]!])
            throw NSError(domain: "FundNativeStorageCheck", code: 3)
        } catch let error as WalletDatabaseError { try require(error.code == "fund_source_busy", "active source deletion was not blocked") }
        database = nil
        database = MacWalletDatabase(directory: directory, keychainService: service)
        let durable = try database!.call("funds.get", ["kind": "transaction", "id": "signed"]) as? String
        try require(durable == payload, "signed journal did not survive reopening")
        let durableGas = try database!.call("funds.get", ["kind": "gas_wallet", "id": "56"]) as? String
        let durableGasAccount = try database!.call("funds.walletAccount", ["id": "synthetic-gas:0"]) as? [String: Any]
        try require(durableGas == gasPayload && durableGasAccount?["kind"] as? String == "privateKey", "gas wallet and configuration did not survive reopening")
        _ = try database!.call("funds.write", ["records": [], "time": 3, "release_batch": "batch-a"])
        let newRemoval = try database!.call("prepareRemoval", ["ids": ["synthetic-group"], "excluded": []]) as! [String: Any]
        _ = try database!.call("commitRemoval", ["token": newRemoval["token"]!])
        let summary = try database!.call("summary", [:]) as! [String: Any]
        try require(summary["groups_count"] as? Int == 1, "released source could not be removed")
        // A migrated wallet's signing secret and Omni seed require the inner wallet key.
        _ = try database!.call("addMnemonic", group)
        let poolID = "synthetic-pool-seed"
        _ = try database!.call("pool.create", ["id": poolID, "service": "test", "platform": "test",
            "mnemonic": phrase, "identity": "synthetic-pool-identity", "bsc_next": 0, "tron_next": 0])
        let walletKey = FlutterStandardTypedData(bytes: Data(repeating: 0x36, count: 32))
        _ = try database!.call("security.enroll", ["key": walletKey, "envelope": "test-envelope"])
        _ = try database!.call("security.lock", [:])
        do {
            _ = try database!.call("funds.poolSeed", ["id": poolID, "service": "test", "platform": "test"])
            throw NSError(domain: "FundNativeStorageCheck", code: 4)
        } catch let error as WalletDatabaseError {
            try require(error.code == "wallet_password_locked", "locked database revealed an Omni seed")
        }
        database = nil
        database = MacWalletDatabase(directory: directory, keychainService: service)
        do {
            let wrong = FlutterStandardTypedData(bytes: Data(repeating: 0xaa, count: 32))
            _ = try database!.call("security.unlock", ["key": wrong])
            throw NSError(domain: "FundNativeStorageCheck", code: 5)
        } catch let error as WalletDatabaseError {
            try require(error.code == "wallet_protection_invalid", "incorrect inner key did not fail")
        }
        _ = try database!.call("security.unlock", ["key": walletKey])
        let actualSeed = try database!.call("funds.poolSeed", ["id": poolID, "service": "test", "platform": "test"])
        try require(actualSeed as? String == phrase, "Omni seed changed when encrypted")
        let actualSecret = try database!.call("exportWalletSecret", ["id": "synthetic-group"])
        try require(actualSecret as? String == phrase, "wallet secret changed when encrypted")
        let scope: [String: Any] = ["service": "test", "platform": "test"]
        let refill: [String: Any] = [
            "id": "refill:test", "kind": "refill", "service": "test", "platform": "test",
            "project": "{\"version\":1,\"projects\":[]}", "settings": [], "writable": []
        ]
        let sweep: [String: Any] = [
            "id": "sweep:test", "kind": "sweep", "service": "test", "platform": "test",
            "project": "{\"version\":1,\"projects\":[]}", "settings": [], "writable": [],
            "rule": "test", "revision": "synthetic-approved-rule", "sponsors": []
        ]
        _ = try database!.call("pool.device", [:])
        let pin = String(repeating: "b", count: 64)
        let presenceService = "https://example.invalid#" + pin
        let presenceID = "presence:" + digest(presenceService + "\nwatch")
        let monitoring = #"{"state":"monitoring","error_code":""}"#
        func presenceMessage(_ route: String, body: String = monitoring) -> [String: Any] {
            let message = ["omnivault-vault-request", "1", "synthetic-device", String(repeating: "a", count: 64),
                "POST", route, digest(body), String(Int(Date().timeIntervalSince1970)), String(repeating: "a", count: 48)]
                .joined(separator: "\n")
            return ["id": presenceID, "message": FlutterStandardTypedData(bytes: Data(message.utf8))]
        }
        let health = "/internal/v2/vault/health?platform=watch"
        _ = try database!.call("storage.write", [
            "key": "stone_wallet.v1.omni_projects",
            "value": """
                {"projects":[
                  {"name":"private-test-name","archived":false,"status":"connected","checked_at":"2026-11-28T09:23:00.000Z",
                   "connection":{"url":"https://example.invalid","device":"synthetic-device","fingerprint":"\(pin)","public_key":"fixture"},
                   "platforms":[{"code":"watch"},{"code":"neighbor"}]},
                  {"name":"another-secret","archived":false,"status":"unavailable","checked_at":"2026-11-28T09:25:00.000Z"},
                  {"name":"archived","archived":true,"status":"connected","checked_at":"2026-11-28T09:26:00.000Z"}
                ]}
                """,
        ])
        _ = try database!.call("background.put", refill)
        _ = try database!.call("background.put", sweep)
        _ = try database!.call("background.put", [
            "id": presenceID, "kind": "presence", "service": presenceService, "platform": "watch",
        ])
        let foregroundLease = try database!.call("background.acquireExecution", [:]) as? Bool
        try require(foregroundLease == true, "foreground could not acquire the scheduler lease")
        var worker: MacWalletDatabase? = MacWalletDatabase(directory: directory, keychainService: service, backgroundWorker: true)
        let unlockedPresence = try worker!.call("background.presenceJobs", [:]) as? [String]
        try require(unlockedPresence == [], "presence conflicted with foreground heartbeats")
        _ = try worker!.call("background.select", ["id": "sweep:test"])
        let overlappingLease = try worker!.call("background.acquireExecution", [:]) as? Bool
        try require(overlappingLease == false, "foreground and worker held the scheduler lease together")
        _ = try worker!.call("background.select", ["id": "refill:test"])
        _ = try database!.call("security.lock", [:])
        let lockedPresence = try worker!.call("background.presenceJobs", [:]) as? [String]
        try require(lockedPresence == [presenceID], "locking did not hand off presence")
        let descriptor = try worker!.call("background.presence", ["id": presenceID]) as? [String: Any]
        try require(Set(descriptor?.keys.map { $0 } ?? []) == ["connection", "public_key", "platform"],
                    "presence received data outside the device and platform scope")
        let heartbeat = presenceMessage(health)
        let signature = try worker!.call("background.presenceSign", heartbeat)
        try require(signature is FlutterStandardTypedData, "authorized heartbeat could not be signed while locked")
        let verified = try worker!.call("background.presenceVerify", [
            "key": descriptor!["public_key"]!, "message": heartbeat["message"]!, "signature": signature!,
        ]) as? Bool
        try require(verified == true, "heartbeat signature did not match the wallet's registered RSA device key")
        for request in [
            presenceMessage("/internal/v2/vault/refill?platform=watch"),
            presenceMessage("/internal/v2/vault/health?platform=other"),
            presenceMessage(health, body: #"{"state":"ready","error_code":""}"#),
        ] {
            do {
                _ = try worker!.call("background.presenceSign", request)
                throw NSError(domain: "FundNativeStorageCheck", code: 10)
            } catch let error as WalletDatabaseError {
                try require(error.code == "background_scope", "presence signed a request outside its scope")
            }
        }
        do {
            _ = try worker!.call("background.select", ["id": presenceID])
            throw NSError(domain: "FundNativeStorageCheck", code: 10)
        } catch let error as WalletDatabaseError {
            try require(error.code == "background_scope", "presence gained general background access")
        }
        let overview = try database!.call("background.lockOverview", [:]) as? [String:Any]
        let connections = overview?["connections"] as? [String:Any]
        try require(connections?.count == 4 && connections?["configured"] as? Int == 2 &&
                    connections?["checked"] as? Int == 2 && connections?["connected"] as? Int == 1 &&
                    connections?["last_checked"] as? String == "2026-11-28T09:25:00.000Z",
                    "locked overview did not sanitize the directory summary")
        _ = try worker!.call("background.activity", ["phase": "checkingInventory"])
        do {
            _ = try worker!.call("background.activity", ["phase": "collecting"])
            throw NSError(domain: "FundNativeStorageCheck", code: 6)
        } catch let error as WalletDatabaseError {
            try require(error.code == "background_scope", "refill worker could report collection activity")
        }
        _ = try worker!.call("background.activity", [:])
        let active = try worker!.call("pool.active", scope) as? [String:Any]
        try require(active?["mnemonic"] as? String == phrase, "worker cannot refill an authorized scope while the wallet is locked")
        for method in ["summary", "security.unlock", "funds.walletAccount", "pool.exportMnemonic"] {
            do {
                _ = try worker!.call(method, ["id": "synthetic-group:0", "key": walletKey], mnemonicExportAuthenticated: true)
                throw NSError(domain: "FundNativeStorageCheck", code: 6)
            } catch let error as WalletDatabaseError {
                try require(error.code == "background_scope", "worker accessed a foreground secret method")
            }
        }
        do {
            let duplicate = MacWalletDatabase(directory: directory, keychainService: service, backgroundWorker: true)
            _ = try duplicate.call("background.jobs", [:])
            throw NSError(domain: "FundNativeStorageCheck", code: 7)
        } catch let error as WalletDatabaseError {
            try require(error.code == "background_already_running", "more than one worker could own the journal")
        }
        _ = try database!.call("storage.write", ["key": "stone_wallet.automation.paused", "value": "true"])
        do {
            _ = try worker!.call("background.check", [:])
            throw NSError(domain: "FundNativeStorageCheck", code: 8)
        } catch let error as WalletDatabaseError {
            try require(error.code == "background_paused", "locked emergency pause did not stop the worker")
        }
        do {
            _ = try database!.call("storage.write", ["key": "stone_wallet.automation.paused", "value": "false"])
            throw NSError(domain: "FundNativeStorageCheck", code: 8)
        } catch let error as WalletDatabaseError {
            try require(error.code == "wallet_password_locked", "locked wallet bypassed global pause")
        }
        _ = try database!.call("security.unlock", ["key": walletKey])
        _ = try database!.call("background.resumeJobs", [:])
        _ = try database!.call("security.lock", [:])
        let refillState = try database!.call("background.lockState", [:]) as? [String:String]
        try require(refillState?.count == 3 && refillState?["refill"] == "waiting", "locked status exposed grant information")
        _ = try database!.call("background.pauseKind", ["kind": "refill"])
        do {
            _ = try worker!.call("background.check", [:])
            throw NSError(domain: "FundNativeStorageCheck", code: 8)
        } catch let error as WalletDatabaseError {
            try require(error.code == "background_paused", "locked refill pause did not stop refill")
        }
        _ = try worker!.call("background.select", ["id": "sweep:test"])
        _ = try worker!.call("background.check", [:])
        _ = try database!.call("background.pauseKind", ["kind": "sweep"])
        do {
            _ = try worker!.call("background.acquireExecution", [:])
            throw NSError(domain: "FundNativeStorageCheck", code: 8)
        } catch let error as WalletDatabaseError {
            try require(error.code == "background_paused", "locked sweep pause still allowed execution")
        }
        do {
            _ = try database!.call("background.resumeJobs", [:])
            throw NSError(domain: "FundNativeStorageCheck", code: 8)
        } catch let error as WalletDatabaseError {
            try require(error.code == "wallet_password_locked", "locked wallet resumed jobs")
        }
        _ = try database!.call("background.pauseKind", ["kind": "presence"])
        let pausedPresence = try worker!.call("background.presenceJobs", [:]) as? [String]
        try require(pausedPresence == [], "pause did not stop the independent heartbeat")
        database = nil
        database = MacWalletDatabase(directory: directory, keychainService: service)
        let pausedState = try database!.call("background.lockState", [:]) as? [String:String]
        try require(pausedState == ["presence": "paused", "refill": "paused", "sweep": "paused"], "pauses were not durable after the foreground restarted")
        _ = try database!.call("security.unlock", ["key": walletKey])
        _ = try database!.call("background.resumeJobs", [:])
        let resumedWhileUnlocked = try worker!.call("background.presenceJobs", [:]) as? [String]
        try require(resumedWhileUnlocked == [], "resuming jobs started presence while the foreground was unlocked")
        _ = try worker!.call("background.select", ["id": "refill:test"])
        database = nil // Foreground app exits. The worker keeps its separate connection and lock.
        let exitedPresence = try worker!.call("background.presenceSign", presenceMessage(health))
        try require(exitedPresence is FlutterStandardTypedData, "foreground exit stopped authorized heartbeats")
        _ = try worker!.call("background.check", [:])
        _ = try worker!.call("pool.generate", [
            "service": "test", "platform": "test", "id": "synthetic-refill-batch", "seed": poolID,
            "chain": "bsc", "first_index": 0, "count": 1, "payload": #"{"addresses":[{"address":"synthetic"}]}"#
        ])
        database = MacWalletDatabase(directory: directory, keychainService: service)
        _ = try database!.call("security.unlock", ["key": walletKey])
        let progress = try database!.call("pool.derivationProgress", scope) as? [String: Any]
        try require(progress?["bsc_next"] as? Int == 1 && progress?["tron_next"] as? Int == 0 &&
                    progress?["mnemonic"] == nil, "Omni did not expose independent public derivation progress")
        let poolBatches = try database!.call("pool.list", scope) as? [[String: Any]]
        try require(poolBatches?.first?["first_index"] as? Int == 0 &&
                    poolBatches?.first?["address_count"] as? Int == 1, "Omni batch lost its derivation range")
        database = nil
        _ = try worker!.call("background.select", ["id": "sweep:test"])
        let workerLease = try worker!.call("background.acquireExecution", [:]) as? Bool
        try require(workerLease == true, "foreground exit did not release the scheduler lease")
        let initial: [[String: Any]] = [
            ["kind": "batch", "id": "background-batch", "payload": "{\"id\":\"background-batch\",\"automaticRule\":\"test\",\"steps\":[\"rent-step\",\"send-step\"]}"],
            ["kind": "step", "id": "rent-step", "payload": "{\"id\":\"rent-step\",\"batch\":\"background-batch\",\"kind\":\"rentOrder\",\"requestStarted\":false}"],
            ["kind": "step", "id": "send-step", "payload": "{\"id\":\"send-step\",\"batch\":\"background-batch\",\"kind\":\"transfer\",\"signed\":{\"hash\":\"original-hash\"}}"]
        ]
        _ = try worker!.call("funds.write", ["records": initial, "time": 4, "lock_batch": "background-batch", "sources": ["56:synthetic"]])
        let claimed = try worker!.call("funds.claimRental", ["id": "rent-step", "time": 5]) as? Bool
        try require(claimed == true, "worker could not durably claim the rental")
        worker = nil // Restart before either network acknowledgement was recorded.
        worker = MacWalletDatabase(directory: directory, keychainService: service, backgroundWorker: true)
        _ = try worker!.call("background.select", ["id": "refill:test"])
        let restartedPresence = try worker!.call("background.presenceSign", presenceMessage(health))
        try require(restartedPresence is FlutterStandardTypedData, "heartbeat did not recover after worker restart")
        let resumed = try worker!.call("pool.active", scope) as? [String:Any]
        try require(resumed?["bsc_next"] as? Int == 1, "refill derivation cursor was not durable")
        _ = try worker!.call("background.select", ["id": "sweep:test"])
        let resumedLease = try worker!.call("background.acquireExecution", [:]) as? Bool
        try require(resumedLease == true, "worker restart could not reacquire the scheduler lease")
        let repeated = try worker!.call("funds.claimRental", ["id": "rent-step", "time": 6]) as? Bool
        try require(repeated == false, "restart acquired a second rental claim")
        let original = try worker!.call("funds.get", ["kind": "step", "id": "send-step"]) as? String
        try require(original?.contains("original-hash") == true, "restart lost the original signed transfer")
        do {
            var modified = initial[2]
            modified["payload"] = (modified["payload"] as! String).replacingOccurrences(of: "original-hash", with: "replacement-hash")
            _ = try worker!.call("funds.write", ["records": [modified], "time": 7])
            throw NSError(domain: "FundNativeStorageCheck", code: 9)
        } catch let error as WalletDatabaseError {
            try require(error.code == "fund_source_busy", "restart overwrote the first signed transfer")
        }
        database = MacWalletDatabase(directory: directory, keychainService: service)
        _ = try database!.call("security.unlock", ["key": walletKey])
        let removedPlatform: [String: Any] = ["service": presenceService, "platform": "watch"]
        let neighbor: [String: Any] = ["service": presenceService, "platform": "neighbor"]
        for (target, id) in [(removedPlatform, "removed-seed"), (neighbor, "neighbor-seed")] {
            _ = try database!.call("pool.create", target.merging([
                "id": id, "mnemonic": phrase, "identity": id, "bsc_next": 0, "tron_next": 0,
            ]) { _, replacement in replacement })
        }
        func plan(_ target: [String: Any]) throws -> [String: Any] {
            let preview = try database!.call("pool.removalPlan", target) as! [String: Any]
            return target.merging(["revision": preview["revision"]!]) { _, replacement in replacement }
        }
        let stale = try plan(removedPlatform)
        _ = try database!.call("pool.generate", removedPlatform.merging([
            "id": "removal-batch", "seed": "removed-seed", "chain": "bsc", "first_index": 0, "count": 1,
            "payload": #"{"addresses":[{"address":"0x0123"}]}"#,
        ]) { _, replacement in replacement })
        do {
            _ = try database!.call("pool.removeScope", stale)
            throw NSError(domain: "FundNativeStorageCheck", code: 11)
        } catch let error as WalletDatabaseError {
            try require(error.code == "removal_changed", "newly generated addresses did not invalidate a removal plan")
        }
        _ = try database!.call("funds.write", ["records": [], "time": 8, "lock_batch": "removal-lock", "sources": ["56:0x0123"]])
        do {
            _ = try database!.call("pool.removalPlan", removedPlatform)
            throw NSError(domain: "FundNativeStorageCheck", code: 11)
        } catch let error as WalletDatabaseError {
            try require(error.code == "removal_busy", "platform with a pending address lock could be removed")
        }
        _ = try database!.call("funds.write", ["records": [], "time": 9, "release_batch": "removal-lock"])
        let neighborGrant = "refill:neighbor"
        _ = try database!.call("background.put", neighbor.merging([
            "id": neighborGrant, "kind": "refill", "project": #"{"version":1,"projects":[]}"#,
            "settings": [], "writable": [],
        ]) { _, replacement in replacement })
        do {
            _ = try database!.call("pool.removalPlan", ["service": presenceService])
            throw NSError(domain: "FundNativeStorageCheck", code: 11)
        } catch let error as WalletDatabaseError {
            try require(error.code == "removal_jobs", "environment removal allowed an authorized refill to continue")
        }
        let approvedRemoval = try plan(removedPlatform)
        _ = try database!.call("pool.removeScope", approvedRemoval)
        let gone = try database!.call("pool.seedSummaries", removedPlatform) as? [[String: Any]]
        let surviving = try database!.call("pool.seedSummaries", neighbor) as? [[String: Any]]
        try require(gone?.isEmpty == true && surviving?.count == 1, "platform removal changed the wrong seeds")
        let book = try database!.call("storage.read", ["key": "stone_wallet.v1.omni_projects"]) as? String
        try require(book?.contains(#""removed_platforms":["watch"]"#) == true,
                    "platform removal was not persisted for future directory refreshes")
        _ = try database!.call("security.lock", [:])
        let removedPresence = try worker!.call("background.presenceJobs", [:]) as? [String]
        try require(removedPresence == [], "removed platform retained its authorized presence grant")
        _ = try database!.call("security.unlock", ["key": walletKey])
        _ = try database!.call("background.revoke", ["id": neighborGrant])
        do {
            _ = try database!.call("funds.write", ["records": [], "time": 10, "lock_batch": "stale-preview",
                "sources": ["pool-seed:removed-seed"]])
            throw NSError(domain: "FundNativeStorageCheck", code: 11)
        } catch let error as WalletDatabaseError {
            try require(error.code == "fund_source_busy", "stale fund preview reused a removed seed")
        }
        let environment = ["service": presenceService]
        _ = try database!.call("pool.removeScope", plan(environment))
        let goneNeighbor = try database!.call("pool.seedSummaries", neighbor) as? [[String: Any]]
        let unaffected = try database!.call("pool.seedSummaries", scope) as? [[String: Any]]
        let walletAfterRemoval = try database!.call("exportWalletSecret", ["id": "synthetic-group"]) as? String
        try require(goneNeighbor?.isEmpty == true && unaffected?.count == 1 && walletAfterRemoval == phrase,
                    "environment removal did not isolate other Omni and regular wallets")
        worker = nil
        database = nil
        let bytes = try Data(contentsOf: directory.appendingPathComponent("wallet.db"))
        try require(!bytes.starts(with: Data("SQLite format".utf8)), "database is not encrypted")
        print("PASS: schema 6→8, original key and wallet preservation, atomic Gas wallet registration, paginated account summaries, journal/locks, deletion protection, reopen recovery, SQLCipher encryption, wallet key enrollment and lock, worker scopes, independent heartbeat, exit, restart, original rental claim and signed hash, scoped Omni removal and stale backup protection")
    }
}
