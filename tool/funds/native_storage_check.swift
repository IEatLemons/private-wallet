import Foundation
import Security
import SQLCipher

/// Runs the real SQLCipher implementation against a disposable database and a unique test Keychain item.
@main
struct FundNativeStorageCheck {
    static func require(_ condition: Bool, _ reason: String) throws {
        if !condition { throw NSError(domain: "FundNativeStorageCheck", code: 1, userInfo: [NSLocalizedDescriptionKey: reason]) }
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
        database = nil
        let bytes = try Data(contentsOf: directory.appendingPathComponent("wallet.db"))
        try require(!bytes.starts(with: Data("SQLite format".utf8)), "database is not encrypted")
        print("PASS: schema 6→8, original key and wallet preservation, atomic Gas wallet registration, journal/locks, deletion protection, reopen recovery, SQLCipher encryption")
    }
}
