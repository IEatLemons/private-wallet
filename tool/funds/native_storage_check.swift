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
        _ = try database!.call("funds.write", ["records": [], "time": 3, "release_batch": "batch-a"])
        let newRemoval = try database!.call("prepareRemoval", ["ids": ["synthetic-group"], "excluded": []]) as! [String: Any]
        _ = try database!.call("commitRemoval", ["token": newRemoval["token"]!])
        let summary = try database!.call("summary", [:]) as! [String: Any]
        try require(summary["groups_count"] as? Int == 0, "released source could not be removed")
        database = nil
        let bytes = try Data(contentsOf: directory.appendingPathComponent("wallet.db"))
        try require(!bytes.starts(with: Data("SQLite format".utf8)), "database is not encrypted")
        print("PASS: schema 6→8, original key and wallet preservation, atomic journal/locks, deletion protection, reopen recovery, SQLCipher encryption")
    }
}
