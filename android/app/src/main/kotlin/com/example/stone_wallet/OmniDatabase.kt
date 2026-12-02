package com.example.stone_wallet

import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.sqlite.SQLiteBlobTooBigException
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import android.net.Uri
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.MessageDigest
import java.security.Signature
import java.security.interfaces.RSAPublicKey
import java.security.spec.X509EncodedKeySpec
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.Mac
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec

internal class OmniFailure(val code: String) : RuntimeException(code)
internal typealias OmniRow = Map<String, Any?>

internal class OmniDatabase(private val context: Context) :
    SQLiteOpenHelper(context, "omni.db", null, 1) {
    override fun onConfigure(db: SQLiteDatabase) = db.setForeignKeyConstraintsEnabled(true)

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL("""
            CREATE TABLE seeds(
                service TEXT NOT NULL, platform TEXT NOT NULL, id TEXT NOT NULL,
                mnemonic TEXT NOT NULL, identity TEXT NOT NULL, active INTEGER NOT NULL,
                bsc_next INTEGER NOT NULL, tron_next INTEGER NOT NULL,
                PRIMARY KEY(service, platform, id), UNIQUE(service, platform, identity)
            )
        """.trimIndent())
        db.execSQL("CREATE UNIQUE INDEX active_seed ON seeds(service, platform) WHERE active=1")
        db.execSQL("""
            CREATE TABLE batches(
                service TEXT NOT NULL, platform TEXT NOT NULL, id TEXT NOT NULL,
                seed TEXT NOT NULL, chain TEXT NOT NULL, first_index INTEGER NOT NULL,
                payload TEXT NOT NULL, address_count INTEGER NOT NULL,
                backed_up INTEGER NOT NULL, uploaded INTEGER NOT NULL,
                PRIMARY KEY(service, platform, id),
                FOREIGN KEY(service, platform, seed) REFERENCES seeds(service, platform, id)
                    ON DELETE CASCADE
            )
        """.trimIndent())
        db.execSQL("""
            CREATE TABLE snapshots(
                service TEXT NOT NULL, platform TEXT NOT NULL, payload TEXT NOT NULL,
                PRIMARY KEY(service, platform)
            )
        """.trimIndent())
        db.execSQL("""
            CREATE TABLE inventory(
                service TEXT NOT NULL, platform TEXT NOT NULL,
                inventory TEXT NOT NULL, checked_at TEXT NOT NULL,
                PRIMARY KEY(service, platform)
            )
        """.trimIndent())
        db.execSQL("CREATE TABLE settings(name TEXT PRIMARY KEY, value TEXT NOT NULL)")
        db.execSQL("""
            CREATE TABLE grants(
                id TEXT PRIMARY KEY, service TEXT NOT NULL, platform TEXT NOT NULL,
                kind TEXT NOT NULL, generation TEXT NOT NULL, sealed TEXT NOT NULL,
                UNIQUE(service, platform, kind)
            )
        """.trimIndent())
        db.execSQL("CREATE TABLE pauses(kind TEXT PRIMARY KEY)")
        db.execSQL("CREATE TABLE overview(id INTEGER PRIMARY KEY CHECK(id=1), payload TEXT NOT NULL)")
        db.execSQL("""
            CREATE TABLE background_status(id TEXT PRIMARY KEY, status TEXT NOT NULL, updated_at INTEGER NOT NULL)
        """.trimIndent())
        db.execSQL("""
            CREATE TABLE runs(
                id INTEGER PRIMARY KEY AUTOINCREMENT, service TEXT NOT NULL, platform TEXT NOT NULL,
                operation TEXT NOT NULL, batch_id TEXT, started_at TEXT NOT NULL,
                outcome TEXT NOT NULL DEFAULT 'started', elapsed_ms INTEGER, error_code TEXT
            )
        """.trimIndent())
        db.execSQL("CREATE INDEX run_scope ON runs(service, platform, id)")
        db.execSQL("""
            CREATE TABLE events(
                id INTEGER PRIMARY KEY AUTOINCREMENT, run_id INTEGER NOT NULL, payload TEXT NOT NULL,
                FOREIGN KEY(run_id) REFERENCES runs(id) ON DELETE CASCADE
            )
        """.trimIndent())
        db.execSQL("CREATE INDEX event_run ON events(run_id, id)")
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        throw OmniFailure("omni_storage")
    }

    fun call(method: String, args: OmniRow): Any? {
        val key = args["wallet_key"] as? ByteArray
        try {
            val db = writableDatabase
            if (method.startsWith("background.")) return admin(db, method, args, key)
            if (key?.size != 32) throw OmniFailure("wallet_password_locked")
            return when (method) {
                "storage.read", "storage.write", "storage.delete" -> storage(db, method, args, key)
                "pool.device" -> publicDeviceKey()
                "pool.sign" -> sign(args)
                "pool.verify" -> verify(args)
                "pool.defaultBackupDirectory" -> directory("Omni Backups/" + digest(args.string("service")).take(24))
                "pool.s3StagingDirectory" -> directory("Omni Backup Staging")
                "pool.beginBackupAccess" -> backupAccess(args)
                "pool.endBackupAccess", "pool.selectBackupDirectory", "pool.closeBackupDirectory" -> null
                "pool.backupBookmark" -> args.string("path").toByteArray()
                "pool.openBackupDirectory" -> backupAccess(mapOf(
                    "directory" to args.bytes("bookmark").toString(Charsets.UTF_8), "readOnly" to true,
                ))
                "pool.localPlatforms" -> localPlatforms(db, args.string("service"))
                "pool.inventoryOverview" -> inventoryOverview(db, args)
                "pool.removalPlan", "pool.removeScope" -> removal(db, method, args, key)
                else -> {
                    val scope = arrayOf(args.string("service"), args.string("platform"))
                    if (method in walletMutations && hasRefill(db, scope)) {
                        throw OmniFailure("background_owned")
                    }
                    val seedKey = derive(key, "seeds\n" + scope.joinToString("\n"))
                    try { pool(db, method, args, scope, seedKey) } finally { seedKey.fill(0) }
                }
            }.let { if (it == Unit) null else it }
        } finally {
            key?.fill(0)
        }
    }

    private fun storage(db: SQLiteDatabase, method: String, args: OmniRow, key: ByteArray): Any? {
        val name = args.string("key")
        if (!name.startsWith("stone_wallet.")) throw OmniFailure("omni_storage")
        val encryptionKey = derive(key, "setting\n$name")
        try {
            if (method == "storage.read") return setting(db, name, encryptionKey)
            return db.transaction {
                val value = if (method == "storage.write") args.string("value") else null
                invalidateGrants(db, name, value)
                if (name == projectsKey) saveOverview(db, value)
                saveSetting(db, name, encryptionKey, value)
                null
            }
        } finally {
            encryptionKey.fill(0)
        }
    }

    private fun setting(db: SQLiteDatabase, name: String, key: ByteArray): String? =
        db.rows("SELECT value FROM settings WHERE name=?", name)
            .firstOrNull()?.string("value")?.let { open(key, name, it) }

    private fun saveSetting(db: SQLiteDatabase, name: String, key: ByteArray, value: String?) {
        if (value == null) {
            db.delete("settings", "name=?", arrayOf(name))
        } else {
            db.execSQL("INSERT OR REPLACE INTO settings VALUES (?,?)", arrayOf(name, seal(key, name, value)))
        }
    }

    private fun pool(db: SQLiteDatabase, method: String, args: OmniRow, scope: Array<String>, seedKey: ByteArray): Any? {
        val filter = "service=? AND platform=?"
        val seedColumns = "id,mnemonic,identity,bsc_next,tron_next"
        return when (method) {
            "pool.active" -> db.rows("SELECT $seedColumns FROM seeds WHERE $filter AND active=1", *scope)
                .firstOrNull()?.let { decryptedSeed(it, seedKey) }
            "pool.hasSeed" -> db.rows("SELECT 1 FROM seeds WHERE $filter AND active=1", *scope).isNotEmpty()
            "pool.derivationProgress" -> db.rows(
                "SELECT bsc_next,tron_next FROM seeds WHERE $filter AND active=1", *scope,
            ).firstOrNull()
            "pool.seedSummaries" -> db.rows("""
                SELECT id,active,bsc_next,tron_next FROM seeds WHERE $filter ORDER BY active DESC,rowid DESC
            """.trimIndent(), *scope)
            "pool.exportMnemonic" -> db.rows(
                "SELECT id,mnemonic FROM seeds WHERE $filter AND id=?", *scope, args.string("seed_id"),
            ).firstOrNull()?.let { decryptedSeed(it, seedKey)["mnemonic"] }
            "pool.backupRevision" -> backupRevision(db, scope)
            "pool.create" -> db.transaction {
                ensureEmpty(db, scope)
                insertSeed(db, scope, args, seedKey, true)
            }
            "pool.generate" -> generate(db, scope, args)
            "pool.list" -> db.rows("""
                SELECT id,chain,first_index,backed_up,uploaded,address_count FROM batches
                WHERE $filter ORDER BY rowid DESC
            """.trimIndent(), *scope)
            "pool.batch" -> db.rows("SELECT * FROM batches WHERE $filter AND id=?", *scope, args.string("id"))
                .firstOrNull()
            "pool.backup" -> mapOf(
                "seeds" to db.rows("SELECT $seedColumns FROM seeds WHERE $filter ORDER BY id", *scope)
                    .map { decryptedSeed(it, seedKey) },
                "batches" to db.rows("""
                    SELECT id,seed,chain,first_index,payload FROM batches WHERE $filter ORDER BY rowid
                """.trimIndent(), *scope),
            )
            "pool.markBackedUp", "pool.markUploaded" -> db.transaction {
                val column = if (method == "pool.markBackedUp") "backed_up" else "uploaded"
                for (row in args.records("ids")) {
                    db.execSQL(
                        "UPDATE batches SET $column=1 WHERE $filter AND id=?",
                        arrayOf(*scope, row.string("id")),
                    )
                }
                if (method == "pool.markUploaded" && args["sync_addresses"] == true) {
                    snapshot(db, scope)?.let { payload ->
                        saveSnapshot(db, scope, JSONObject(payload).put("address_sync_pending", true).toString())
                    }
                }
            }
            "pool.restore" -> db.transaction {
                ensureEmpty(db, scope)
                for (seed in args.records("seeds")) insertSeed(db, scope, seed, seedKey, false)
                for (batch in args.records("batches")) insertBatch(db, scope, batch, true)
                insertSeed(db, scope, args.record("active"), seedKey, true)
            }
            "pool.snapshot" -> snapshot(db, scope)
            "pool.needsAddressSync" -> snapshot(db, scope)
                ?.let { JSONObject(it).optBoolean("address_sync_pending") } ?: false
            "pool.saveSnapshot" -> db.transaction {
                saveSnapshot(db, scope, args.string("payload"))
                val inventory = args["inventory"] as? String
                val checkedAt = args["checked_at"] as? String
                if (inventory != null && checkedAt != null) saveInventory(db, scope, inventory, checkedAt)
            }
            "pool.saveInventory" -> saveInventory(db, scope, args.string("inventory"), args.string("checked_at"))
            "pool.logStart" -> logStart(db, scope, args)
            "pool.logEvent" -> db.execSQL("""
                INSERT INTO events(run_id,payload) SELECT id,? FROM runs
                WHERE $filter AND id=? AND outcome='started'
            """.trimIndent(), arrayOf(args.string("payload"), *scope, args.number("id")))
            "pool.logFinish" -> db.execSQL("""
                UPDATE runs SET outcome=?,elapsed_ms=?,error_code=? WHERE $filter AND id=? AND outcome='started'
            """.trimIndent(), arrayOf(
                args.string("outcome"), args.number("elapsed_ms"), args["error_code"], *scope, args.number("id"),
            ))
            "pool.logRuns" -> db.rows("""
                SELECT id,operation,batch_id,started_at,outcome,elapsed_ms,error_code FROM runs
                WHERE $filter AND id<? ORDER BY id DESC LIMIT 21
            """.trimIndent(), *scope, args.number("before").toString())
            "pool.logEvents" -> db.rows("""
                SELECT e.payload FROM events e JOIN runs r ON r.id=e.run_id
                WHERE r.service=? AND r.platform=? AND r.id=? ORDER BY e.id
            """.trimIndent(), *scope, args.number("id").toString()).map { it.string("payload") }
            else -> throw OmniFailure("omni_storage")
        }
    }

    private fun ensureEmpty(db: SQLiteDatabase, scope: Array<String>) {
        if (db.rows("SELECT 1 FROM seeds WHERE service=? AND platform=?", *scope).isNotEmpty()) {
            throw OmniFailure("wallet_changed")
        }
    }

    private fun insertSeed(db: SQLiteDatabase, scope: Array<String>, row: OmniRow, key: ByteArray, active: Boolean) {
        val id = row.string("id")
        db.execSQL("INSERT INTO seeds VALUES (?,?,?,?,?,?,?,?)", arrayOf(
            *scope, id, seal(key, id, row.string("mnemonic")), row.string("identity"),
            if (active) 1 else 0, row.number("bsc_next"), row.number("tron_next"),
        ))
    }

    private fun decryptedSeed(row: OmniRow, key: ByteArray): OmniRow =
        row + ("mnemonic" to open(key, row.string("id"), row.string("mnemonic")))

    private fun insertBatch(db: SQLiteDatabase, scope: Array<String>, args: OmniRow, backedUp: Boolean) {
        val payload = args.string("payload")
        db.execSQL("INSERT INTO batches VALUES (?,?,?,?,?,?,?,?,?,?)", arrayOf(
            *scope, args.string("id"), args.string("seed"), args.string("chain"),
            args.number("first_index"), payload, JSONObject(payload).getJSONArray("addresses").length(),
            if (backedUp) 1 else 0, 0,
        ))
    }

    private fun generate(db: SQLiteDatabase, scope: Array<String>, args: OmniRow) = db.transaction {
        val column = when (args.string("chain")) {
            "bsc" -> "bsc_next"
            "tron" -> "tron_next"
            else -> throw OmniFailure("omni_storage")
        }
        val start = args.number("first_index")
        val count = args.number("count")
        if (count !in 1L..1000L || start !in 0L..(0x80000000L - count)) {
            throw OmniFailure("omni_storage")
        }
        val changed = db.update(
            "seeds", ContentValues().apply { put(column, start + count) },
            "service=? AND platform=? AND id=? AND active=1 AND $column=?",
            arrayOf(*scope, args.string("seed"), start.toString()),
        )
        if (changed != 1) throw OmniFailure("wallet_changed")
        insertBatch(db, scope, args, false)
    }

    private fun backupRevision(db: SQLiteDatabase, scope: Array<String>): String {
        val seedCount = db.rows("SELECT count(*) AS count FROM seeds WHERE service=? AND platform=?", *scope)
            .single().number("count")
        val batch = db.rows("""
            SELECT count(*) AS count, coalesce(max(rowid),0) AS last FROM batches WHERE service=? AND platform=?
        """.trimIndent(), *scope).single()
        return listOf(seedCount, batch.number("count"), batch.number("last")).joinToString("/")
    }

    private fun localPlatforms(db: SQLiteDatabase, service: String): List<String> = db.rows("""
        SELECT platform FROM seeds WHERE service=? UNION SELECT platform FROM snapshots WHERE service=?
        UNION SELECT platform FROM inventory WHERE service=? UNION SELECT platform FROM runs WHERE service=?
        ORDER BY platform
    """.trimIndent(), service, service, service, service).map { it.string("platform") }

    private fun inventoryOverview(db: SQLiteDatabase, args: OmniRow): List<OmniRow> {
        val scopes = JSONArray(args.string("scopes"))
        return (0 until scopes.length()).mapNotNull { index ->
            val scope = scopes.getJSONObject(index).let { arrayOf(it.getString("service"), it.getString("platform")) }
            db.rows("SELECT * FROM inventory WHERE service=? AND platform=?", *scope).firstOrNull()
                ?: snapshot(db, scope)?.let { value ->
                    val data = JSONObject(value)
                    val inventory = data.optJSONObject("inventory") ?: return@let null
                    val checkedAt = listOf("inventory_checked_at", "health_checked_at", "synced_at")
                        .firstOrNull { data.has(it) && !data.isNull(it) }?.let(data::getString)
                    mapOf("service" to scope[0], "platform" to scope[1],
                        "inventory" to inventory.toString(), "checked_at" to checkedAt)
                }
        }
    }

    private fun snapshot(db: SQLiteDatabase, scope: Array<String>): String? {
        val filter = "FROM snapshots WHERE service=? AND platform=?"
        return try {
            db.rows("SELECT payload $filter", *scope).firstOrNull()?.string("payload")
        } catch (_: SQLiteBlobTooBigException) {
            // Android's CursorWindow may fit only part of a large inventory.
            val size = db.rows("SELECT length(payload) AS size $filter", *scope).single().number("size")
            buildString {
                for (start in 1L..size step 131_072L) {
                    val chunk = db.rows(
                        "SELECT substr(payload, ?, 131072) AS payload $filter", start.toString(), *scope,
                    ).single().string("payload")
                    append(chunk)
                }
            }
        }
    }

    private fun saveSnapshot(db: SQLiteDatabase, scope: Array<String>, payload: String) =
        db.execSQL("INSERT OR REPLACE INTO snapshots VALUES (?,?,?)", arrayOf(*scope, payload))

    private fun saveInventory(db: SQLiteDatabase, scope: Array<String>, inventory: String, checkedAt: String) =
        db.execSQL("""
            INSERT OR REPLACE INTO inventory
            SELECT ?,?,?,? WHERE NOT EXISTS (
                SELECT 1 FROM inventory WHERE service=? AND platform=? AND julianday(checked_at)>julianday(?)
            )
        """.trimIndent(), arrayOf(*scope, inventory, checkedAt, *scope, checkedAt))

    private fun logStart(db: SQLiteDatabase, scope: Array<String>, args: OmniRow): Long = db.transaction {
        val id = db.insertOrThrow("runs", null, ContentValues().apply {
            put("service", scope[0])
            put("platform", scope[1])
            put("operation", args.string("operation"))
            put("batch_id", args["batch_id"] as? String)
            put("started_at", args.string("started_at"))
        })
        db.execSQL("""
            DELETE FROM runs WHERE id IN (
                SELECT id FROM runs WHERE service=? AND platform=? ORDER BY id DESC LIMIT -1 OFFSET 200
            )
        """.trimIndent(), scope)
        id
    }

    private fun removal(db: SQLiteDatabase, method: String, args: OmniRow, key: ByteArray): Any? =
        db.transaction {
            val service = args.string("service")
            val platform = args["platform"] as? String
            val saved = storage(db, "storage.read", mapOf("key" to projectsKey), key) as? String
                ?: throw OmniFailure("removal_changed")
            val document = JSONObject(saved)
            val projects = document.getJSONArray("projects")
            val index = (0 until projects.length()).firstOrNull {
                val connection = projects.getJSONObject(it).getJSONObject("connection")
                connection.getString("url") + "#" + connection.getString("fingerprint") == service
            } ?: throw OmniFailure("removal_changed")
            val project = projects.getJSONObject(index)
            val directory = listOf("platforms", "business_platforms").flatMap { name ->
                val rows = project.optJSONArray(name) ?: JSONArray()
                (0 until rows.length()).map { rows.getJSONObject(it).getString("code") }
            }.toSet()
            if (platform != null && !directory.contains(platform)) throw OmniFailure("removal_changed")
            if (db.rows("SELECT platform FROM grants WHERE service=? AND kind='refill'", service)
                    .any { platform == null || it["platform"] == platform }) {
                throw OmniFailure("removal_jobs")
            }
            val codes = platform?.let { listOf(it) } ?: (directory + localPlatforms(db, service)).sorted()
            val summaries = codes.map { code ->
                val rows = db.rows("""
                    SELECT id,bsc_next,tron_next FROM seeds WHERE service=? AND platform=? ORDER BY id
                """.trimIndent(), service, code)
                val addresses = rows.sumOf { it.number("bsc_next") + it.number("tron_next") }
                mapOf("code" to code, "seeds" to rows.size, "addresses" to addresses)
            }
            val revision = digest(JSONArray(codes.map { code ->
                listOf(code, backupRevision(db, arrayOf(service, code)))
            }).toString())
            if (method == "pool.removalPlan") return@transaction mapOf("revision" to revision, "platforms" to summaries)
            if (args.string("revision") != revision) throw OmniFailure("removal_changed")

            val scope = listOfNotNull(service, platform).toTypedArray()
            val clause = if (platform == null) "service=?" else "service=? AND platform=?"
            for (table in listOf("seeds", "snapshots", "inventory", "runs")) db.delete(table, clause, scope)
            val connectionKey = "stone_wallet.v2.omni_connection." + digest(service)
            for (code in codes) {
                val hash = digest("$service\n$code")
                val progress = "$connectionKey.platform.$hash"
                for (name in listOf("stone_wallet.v1.omni_refill.$hash", progress, "$progress.s3")) {
                    db.delete("settings", "name=?", arrayOf(name))
                }
            }
            if (platform == null) {
                projects.remove(index)
                db.delete("settings", "name IN (?,?)", arrayOf(connectionKey, "stone_wallet.v1.omni_s3.connection." + digest(service)))
            } else {
                val removed = project.optJSONArray("removed_platforms") ?: JSONArray()
                removed.put(platform)
                project.put("removed_platforms", removed)
                for (name in listOf("platforms", "business_platforms")) {
                    val rows = project.optJSONArray(name) ?: continue
                    for (i in rows.length() - 1 downTo 0) {
                        if (rows.getJSONObject(i).getString("code") == platform) rows.remove(i)
                    }
                }
            }
            storage(db, "storage.write", mapOf("key" to projectsKey, "value" to document.toString()), key)
            null
        }

    private val projectsKey = "stone_wallet.v1.omni_projects"
    private val kinds = setOf("presence", "refill", "sweep")
    private val walletMutations = setOf(
        "pool.create", "pool.restore", "pool.generate", "pool.markBackedUp", "pool.markUploaded",
    )

    fun hasGrants(): Boolean = readableDatabase.rows("SELECT 1 FROM grants LIMIT 1").isNotEmpty()

    private fun hasRefill(db: SQLiteDatabase, scope: Array<String>) =
        db.rows("SELECT 1 FROM grants WHERE service=? AND platform=? AND kind='refill'", *scope).isNotEmpty()

    private fun pauseKind(args: OmniRow): String =
        args.string("kind").also { if (it !in kinds) throw OmniFailure("background_scope") }

    private fun paused(db: SQLiteDatabase, kind: String) =
        db.rows("SELECT 1 FROM pauses WHERE kind=?", kind).isNotEmpty()

    private fun admin(db: SQLiteDatabase, method: String, args: OmniRow, key: ByteArray?): Any? {
        when (method) {
            "background.isPaused" -> return paused(db, pauseKind(args))
            "background.pauseKind" -> {
                db.execSQL("INSERT OR IGNORE INTO pauses VALUES (?)", arrayOf(pauseKind(args)))
                return null
            }
            "background.status", "background.lockState", "background.lockOverview" ->
                return backgroundStatus(db, method)
            "background.settings" -> return null
        }
        if (key?.size != 32) throw OmniFailure("wallet_password_locked")
        when (method) {
            "background.captureConnections" -> saveOverview(
                db, storage(db, "storage.read", mapOf("key" to projectsKey), key) as? String,
            )
            "background.resumeJobs" -> {
                db.delete("pauses", null, null)
                if (hasGrants() && !OmniService.running) OmniService.start(context)
            }
            "background.put" -> putGrant(db, args, key)
            "background.revoke" -> revoke(db, args.string("id"))
            "background.install" -> OmniService.start(context)
            else -> throw OmniFailure("background_unavailable")
        }
        return null
    }

    private fun backgroundStatus(db: SQLiteDatabase, method: String): OmniRow {
        val grants = db.rows("SELECT id,service,platform,kind FROM grants ORDER BY id")
        val runs = db.rows("SELECT id,status,updated_at FROM background_status ORDER BY id")
        val now = System.currentTimeMillis()
        val online = OmniService.running && runs.any {
            it["id"] == "worker" && now - it.number("updated_at") < 20_000
        }
        val pauses = kinds.associateWith { kind -> paused(db, kind) }
        val jobs = kinds.associateWith { kind ->
            when {
                grants.none { it["kind"] == kind } -> "off"
                pauses[kind] == true -> "paused"
                online -> "online"
                else -> "waiting"
            }
        }
        if (method == "background.lockState") return jobs
        if (method == "background.status") return mapOf(
            "service" to if (OmniService.running) "enabled" else "off",
            "grants" to grants, "runs" to runs,
            "presencePaused" to pauses["presence"], "refillPaused" to pauses["refill"],
            "sweepPaused" to pauses["sweep"],
        )
        val heartbeat = runs.filter { run ->
            run["status"] == "heartbeat_sent" && grants.any {
                it["id"] == run["id"] && it["kind"] == "presence"
            }
        }.maxOfOrNull { it.number("updated_at") }
        val activity = runs.singleOrNull { it["id"] == "activity" }
        val overview = db.rows("SELECT payload FROM overview WHERE id=1").firstOrNull()
            ?.string("payload")?.let { jsonRecord(JSONObject(it)) }
        return mapOf(
            "jobs" to jobs, "idle" to (online && activity?.get("status") == "idle"),
            "connections" to overview,
            "last_heartbeat" to if (online) heartbeat else null,
            "phase" to if (online) activity?.get("status") else null,
            "started_at" to if (online) activity?.get("updated_at") else null,
        )
    }

    private fun saveOverview(db: SQLiteDatabase, value: String?) {
        val projects = value?.let { JSONObject(it).getJSONArray("projects") } ?: JSONArray()
        val active = (0 until projects.length()).map(projects::getJSONObject).filterNot { it.optBoolean("archived") }
        val checked = active.mapNotNull { project ->
            if (project.isNull("checked_at")) null else project.getString("checked_at")
        }
        val summary = JSONObject()
            .put("configured", active.size)
            .put("connected", active.count { it.optString("status") == "connected" })
            .put("checked", checked.size)
            .put("last_checked", checked.maxOrNull())
        db.execSQL("INSERT OR REPLACE INTO overview VALUES (1,?)", arrayOf(summary.toString()))
    }

    private fun projectConnection(project: JSONObject): JSONObject = project.getJSONObject("connection")

    private fun projectByService(document: JSONObject, service: String): JSONObject? {
        val projects = document.getJSONArray("projects")
        return (0 until projects.length()).map(projects::getJSONObject).firstOrNull { project ->
            val c = projectConnection(project)
            c.getString("url") + "#" + c.getString("fingerprint") == service
        }
    }

    private fun allowsProject(project: JSONObject?, platform: String): Boolean {
        if (project == null || project.optBoolean("archived")) return false
        val platforms = project.getJSONArray("platforms")
        return (0 until platforms.length()).any { platforms.getJSONObject(it).getString("code") == platform }
    }

    private fun putGrant(db: SQLiteDatabase, args: OmniRow, key: ByteArray) = db.transaction {
        val service = args.string("service")
        val platform = args.string("platform")
        val kind = args.string("kind")
        val id = args.string("id")
        if (kind !in setOf("presence", "refill") || id != "$kind:" + digest("$service\n$platform")) {
            throw OmniFailure("background_scope")
        }
        val document = storage(db, "storage.read", mapOf("key" to projectsKey), key) as? String
            ?: throw OmniFailure("background_scope")
        val project = projectByService(JSONObject(document), service)
        if (!allowsProject(project, platform)) throw OmniFailure("background_scope")
        val connection = projectConnection(project!!)
        val data = JSONObject().put("connection", connection)
        if (kind == "refill") {
            val scope = arrayOf(service, platform)
            if (db.rows("SELECT 1 FROM seeds WHERE service=? AND platform=? AND active=1", *scope).isEmpty()) {
                throw OmniFailure("background_scope")
            }
            val projectText = args.string("project")
            val scoped = projectByService(JSONObject(projectText), service)
            if (!allowsProject(scoped, platform) || !sameConnection(projectConnection(scoped!!), connection)) {
                throw OmniFailure("background_scope")
            }
            val serviceId = digest(service)
            val scopeId = digest("$service\n$platform")
            val connectionSetting = "stone_wallet.v2.omni_connection.$serviceId"
            val progress = "$connectionSetting.platform.$scopeId"
            val requested = stringList(args["settings"])
            val writable = stringList(args["writable"])
            if (requested.toSet() != setOf(connectionSetting, "stone_wallet.v1.omni_refill.$scopeId",
                    "stone_wallet.v1.omni_s3.connection.$serviceId") ||
                writable.any { it != progress && it != "$progress.s3" &&
                    !it.matches(Regex("stone_wallet\\.v1\\.omni_s3\\.[a-f0-9]{64}\\.$scopeId")) }) {
                throw OmniFailure("background_scope")
            }
            val settingKeys = JSONObject()
            for (name in requested + writable) {
                val material = derive(key, "setting\n$name")
                try {
                    settingKeys.put(name, Base64.encodeToString(material, Base64.NO_WRAP))
                } finally {
                    material.fill(0)
                }
            }
            val seedKey = derive(key, "seeds\n$service\n$platform")
            try {
                data.put("seed_key", Base64.encodeToString(seedKey, Base64.NO_WRAP))
            } finally {
                seedKey.fill(0)
            }
            data.put("project", projectText).put("keys", settingKeys).put("writable", JSONArray(writable))
        }
        revoke(db, id)
        db.execSQL("INSERT INTO grants VALUES (?,?,?,?,?,?)", arrayOf(
            id, service, platform, kind, UUID.randomUUID().toString(), wrapGrant(id, data.toString()),
        ))
    }

    private fun sameConnection(a: JSONObject, b: JSONObject): Boolean =
        listOf("url", "device", "public_key", "fingerprint").all { a.optString(it) == b.optString(it) }

    private fun invalidateGrants(db: SQLiteDatabase, name: String, value: String?) {
        for (row in db.rows("SELECT id,service,platform,kind,sealed FROM grants")) {
            val id = row.string("id")
            val data = unwrapGrant(id, row.string("sealed"))
            if (name == projectsKey) {
                val project = value?.let { projectByService(JSONObject(it), row.string("service")) }
                if (!allowsProject(project, row.string("platform")) ||
                    !sameConnection(projectConnection(project!!), data.getJSONObject("connection"))) {
                    revoke(db, id)
                }
            } else if (data.optJSONObject("keys")?.has(name) == true &&
                !jsonStrings(data.getJSONArray("writable")).contains(name)) {
                revoke(db, id)
            }
        }
    }

    private fun revoke(db: SQLiteDatabase, id: String) {
        db.delete("grants", "id=?", arrayOf(id))
        db.delete("background_status", "id=?", arrayOf(id))
    }

    private fun report(db: SQLiteDatabase, id: String, state: String) {
        if (state.length > 128) throw OmniFailure("background_scope")
        db.execSQL("INSERT OR REPLACE INTO background_status VALUES (?,?,?)", arrayOf(
            id, state, System.currentTimeMillis(),
        ))
    }

    fun workerCall(method: String, args: OmniRow, selected: Pair<String, String>?): Any? {
        val db = writableDatabase
        fun grant(id: String) = db.rows("SELECT * FROM grants WHERE id=?", id).firstOrNull()
        when (method) {
            "background.jobs" -> return db.rows("SELECT id,kind FROM grants WHERE kind='refill' ORDER BY id")
            "background.presenceJobs" -> return if (paused(db, "presence")) emptyList<String>()
                else db.rows("SELECT id FROM grants WHERE kind='presence' ORDER BY id").map { it.string("id") }
            "background.presence", "background.presenceSign" -> {
                val id = args.string("id")
                val row = grant(id)
                if (row?.get("kind") != "presence" || paused(db, "presence") ||
                    (!paused(db, "refill") && hasRefill(db, arrayOf(row.string("service"), row.string("platform"))))) {
                    if (method == "background.presence") return null
                    throw OmniFailure("background_paused")
                }
                val connection = unwrapGrant(id, row.string("sealed")).getJSONObject("connection")
                val platform = row.string("platform")
                if (method == "background.presence") return mapOf(
                    "connection" to jsonRecord(connection), "platform" to platform, "public_key" to publicDeviceKey(),
                )
                validatePresence(args.bytes("message"), connection, platform)
                return sign(args)
            }
            "background.presenceVerify" -> return verify(args)
            "background.select" -> {
                val row = grant(args.string("id"))?.takeIf { it["kind"] == "refill" } ?: return null
                return row - "sealed" + mapOf("rule" to "", "revision" to "", "sponsors" to emptyList<OmniRow>())
            }
            "background.report" -> {
                val id = args.string("id")
                if (id == "worker" || grant(id) != null) report(db, id, args.string("status"))
                return null
            }
            "background.activity" -> {
                report(db, "activity", args["phase"] as? String ?: "idle")
                return null
            }
        }
        val (id, generation) = selected ?: throw OmniFailure("background_scope")
        if (args["grant_id"] != null &&
            (args["grant_id"] != id || args["grant_generation"] != generation)) {
            throw OmniFailure("background_scope")
        }
        val row = grant(id)?.takeIf { it["generation"] == generation && it["kind"] == "refill" }
            ?: throw OmniFailure("background_scope")
        val isPaused = paused(db, "refill")
        if (method == "background.isPaused") return isPaused
        if (isPaused) throw OmniFailure("background_paused")
        if (method == "background.check") return null

        val service = row.string("service")
        val platform = row.string("platform")
        val data = unwrapGrant(id, row.string("sealed"))
        if (method.startsWith("storage.")) {
            val name = args.string("key")
            if (name == projectsKey) {
                if (method == "storage.read") return data.getString("project")
                val projectText = args.string("value")
                val project = projectByService(JSONObject(projectText), service)
                if (project == null || !sameConnection(projectConnection(project), data.getJSONObject("connection"))) {
                    throw OmniFailure("background_scope")
                }
                data.put("project", projectText)
                db.execSQL("UPDATE grants SET sealed=? WHERE id=? AND generation=?",
                    arrayOf(wrapGrant(id, data.toString()), id, generation))
                return null
            }
            val keys = data.getJSONObject("keys")
            if (!keys.has(name) && method == "storage.read") return null
            if (!keys.has(name) || method != "storage.read" && name !in jsonStrings(data.getJSONArray("writable"))) {
                throw OmniFailure("background_scope")
            }
            val material = Base64.decode(keys.getString(name), Base64.NO_WRAP)
            try {
                if (method == "storage.read") return setting(db, name, material)
                saveSetting(db, name, material, if (method == "storage.delete") null else args.string("value"))
                return null
            } finally {
                material.fill(0)
            }
        }

        return when (method) {
            "pool.device" -> publicDeviceKey()
            "pool.sign" -> sign(args)
            "pool.verify" -> verify(args)
            "pool.localPlatforms" -> if (args["service"] == service) listOf(platform) else emptyList<String>()
            "pool.s3StagingDirectory" -> directory("Omni Backup Staging")
            "pool.beginBackupAccess" -> backupAccess(args)
            "pool.endBackupAccess", "pool.closeBackupDirectory" -> null
            "pool.openBackupDirectory" -> backupAccess(mapOf(
                "directory" to args.bytes("bookmark").toString(Charsets.UTF_8), "readOnly" to true,
            ))
            "pool.defaultBackupDirectory" -> {
                if (args["service"] != service) throw OmniFailure("background_scope")
                directory("Omni Backups/" + digest(service).take(24))
            }
            else -> {
                if (args["service"] != service || args["platform"] != platform || method !in workerPoolMethods) {
                    throw OmniFailure("background_scope")
                }
                val seedKey = Base64.decode(data.getString("seed_key"), Base64.NO_WRAP)
                try {
                    pool(db, method, args, arrayOf(service, platform), seedKey)
                } finally {
                    seedKey.fill(0)
                }
            }
        }.let { if (it == Unit) null else it }
    }

    private val workerPoolMethods = setOf(
        "pool.active", "pool.hasSeed", "pool.backupRevision", "pool.list", "pool.batch",
        "pool.generate", "pool.backup", "pool.markBackedUp", "pool.markUploaded", "pool.needsAddressSync",
        "pool.snapshot", "pool.saveSnapshot", "pool.saveInventory", "pool.logStart", "pool.logEvent", "pool.logFinish",
    )

    private fun validatePresence(message: ByteArray, connection: JSONObject, platform: String) {
        if (message.size > 2048) throw OmniFailure("background_scope")
        val fields = message.toString(Charsets.UTF_8).split('\n')
        if (fields.size != 9) throw OmniFailure("background_scope")
        val uri = Uri.parse(fields[5])
        val now = System.currentTimeMillis() / 1000
        val timestamp = fields[7].toLongOrNull()
        if (fields[0] != "omnivault-vault-request" || fields[1] != "1" ||
            fields[2] != connection.getString("device") || fields[4] != "POST" ||
            uri.scheme != null || uri.authority != null || uri.fragment != null ||
            uri.encodedPath != "/internal/v2/vault/health" || uri.queryParameterNames != setOf("platform") ||
            uri.getQueryParameters("platform") != listOf(platform) ||
            fields[6] != digest("""{"state":"monitoring","error_code":""}""") ||
            timestamp == null || timestamp !in (now - 60)..(now + 60) ||
            !fields[8].matches(Regex("[a-f0-9]{48}"))) {
            throw OmniFailure("background_scope")
        }
    }

    private fun wrappingKey(): SecretKey {
        val alias = "asterkeel-omni-background-v1"
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey(alias, null) as? SecretKey)?.let { return it }
        val spec = KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").run {
            init(spec)
            generateKey()
        }
    }

    private fun wrapGrant(id: String, value: String): String =
        encodeWithKey(wrappingKey(), "grant:$id", value)

    private fun unwrapGrant(id: String, value: String): JSONObject =
        JSONObject(decodeWithKey(wrappingKey(), "grant:$id", value))

    private fun directory(name: String): String {
        val dir = File(context.filesDir, name)
        if (!dir.isDirectory && !dir.mkdirs()) throw OmniFailure("backup_directory")
        return dir.path
    }

    private fun backupAccess(args: OmniRow): OmniRow {
        val dir = File(args.string("directory")).canonicalFile
        val roots = listOfNotNull(context.filesDir, context.cacheDir, context.getExternalFilesDir(null))
        if (!roots.any { root ->
                val path = root.canonicalPath
                dir.path == path || dir.path.startsWith(path + File.separator)
            } || !dir.isDirectory || (args["readOnly"] != true && !dir.canWrite())) {
            throw OmniFailure("backup_directory")
        }
        return mapOf("path" to dir.path, "token" to UUID.randomUUID().toString())
    }

    private fun deviceEntry(): KeyStore.PrivateKeyEntry {
        val alias = "asterkeel-omni-device-v1"
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = store.getEntry(alias, null)
        if (existing != null) return existing as KeyStore.PrivateKeyEntry
        val spec = KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_SIGN)
            .setKeySize(3072)
            .setDigests(KeyProperties.DIGEST_SHA256)
            .setSignaturePaddings(KeyProperties.SIGNATURE_PADDING_RSA_PSS)
            .build()
        KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_RSA, "AndroidKeyStore").apply {
            initialize(spec)
            generateKeyPair()
        }
        return store.getEntry(alias, null) as KeyStore.PrivateKeyEntry
    }

    private fun publicDeviceKey(entry: KeyStore.PrivateKeyEntry = deviceEntry()): ByteArray {
        val key = entry.certificate.publicKey as RSAPublicKey
        return der(0x30, der(0x02, key.modulus.toByteArray()) + der(0x02, key.publicExponent.toByteArray()))
    }

    private fun sign(args: OmniRow): ByteArray {
        val entry = deviceEntry()
        val expected = args["public_key"] as? ByteArray
        if (expected != null && !MessageDigest.isEqual(expected, publicDeviceKey(entry))) {
            throw OmniFailure("wallet_keychain")
        }
        return Signature.getInstance("SHA256withRSA/PSS").run {
            initSign(entry.privateKey)
            update(args.bytes("message"))
            sign()
        }
    }

    private fun verify(args: OmniRow): Boolean {
        val algorithm = byteArrayOf(0x30, 0x0d, 0x06, 0x09, 0x2a, 0x86.toByte(), 0x48,
            0x86.toByte(), 0xf7.toByte(), 0x0d, 0x01, 0x01, 0x01, 0x05, 0x00)
        val spki = der(0x30, algorithm + der(0x03, byteArrayOf(0) + args.bytes("key")))
        val key = KeyFactory.getInstance("RSA").generatePublic(X509EncodedKeySpec(spki)) as RSAPublicKey
        if (key.modulus.bitLength() < 3072) return false
        return Signature.getInstance("SHA256withRSA/PSS").run {
            initVerify(key)
            update(args.bytes("message"))
            verify(args.bytes("signature"))
        }
    }
}

private fun derive(key: ByteArray, context: String): ByteArray = Mac.getInstance("HmacSHA256").run {
    init(SecretKeySpec(key, "HmacSHA256"))
    doFinal("asterkeel-android-omni-v1\n$context".toByteArray())
}

private fun seal(key: ByteArray, context: String, value: String): String =
    encodeWithKey(SecretKeySpec(key, "AES"), context, value)

private fun encodeWithKey(key: SecretKey, context: String, value: String): String = Cipher.getInstance("AES/GCM/NoPadding").run {
    init(Cipher.ENCRYPT_MODE, key)
    updateAAD(context.toByteArray())
    Base64.encodeToString(iv + doFinal(value.toByteArray()), Base64.NO_WRAP)
}

private fun open(key: ByteArray, context: String, value: String): String =
    decodeWithKey(SecretKeySpec(key, "AES"), context, value)

private fun decodeWithKey(key: SecretKey, context: String, value: String): String {
    val bytes = Base64.decode(value, Base64.NO_WRAP)
    return Cipher.getInstance("AES/GCM/NoPadding").run {
        init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, bytes, 0, 12))
        updateAAD(context.toByteArray())
        doFinal(bytes, 12, bytes.size - 12).toString(Charsets.UTF_8)
    }
}

private fun digest(value: String): String = MessageDigest.getInstance("SHA-256")
    .digest(value.toByteArray()).joinToString("") { "%02x".format(it) }

private fun der(tag: Int, value: ByteArray): ByteArray {
    val size = value.size
    val length = when {
        size < 128 -> byteArrayOf(size.toByte())
        size < 256 -> byteArrayOf(0x81.toByte(), size.toByte())
        else -> byteArrayOf(0x82.toByte(), (size shr 8).toByte(), size.toByte())
    }
    return byteArrayOf(tag.toByte()) + length + value
}

private fun SQLiteDatabase.rows(sql: String, vararg args: String): List<OmniRow> =
    rawQuery(sql, args).use { cursor ->
        buildList {
            while (cursor.moveToNext()) add(cursor.columnNames.mapIndexed { i, name ->
                name to when (cursor.getType(i)) {
                    Cursor.FIELD_TYPE_NULL -> null
                    Cursor.FIELD_TYPE_INTEGER -> cursor.getLong(i)
                    Cursor.FIELD_TYPE_FLOAT -> cursor.getDouble(i)
                    Cursor.FIELD_TYPE_BLOB -> cursor.getBlob(i)
                    else -> cursor.getString(i)
                }
            }.toMap())
        }
    }

private inline fun <T> SQLiteDatabase.transaction(action: () -> T): T {
    beginTransaction()
    try {
        return action().also { setTransactionSuccessful() }
    } finally {
        endTransaction()
    }
}

private fun OmniRow.string(key: String): String = this[key] as? String ?: throw OmniFailure("omni_storage")
private fun OmniRow.number(key: String): Long = (this[key] as? Number)?.toLong() ?: throw OmniFailure("omni_storage")
private fun OmniRow.bytes(key: String): ByteArray = this[key] as? ByteArray ?: throw OmniFailure("omni_storage")

private fun OmniRow.record(key: String): OmniRow =
    (this[key] as? Map<*, *>)?.entries?.associate { (key, value) -> (key as String) to value }
        ?: throw OmniFailure("omni_storage")

private fun OmniRow.records(key: String): List<OmniRow> =
    (this[key] as? List<*>)?.map { mapOf("row" to it).record("row") } ?: throw OmniFailure("omni_storage")

private fun stringList(value: Any?): List<String> =
    (value as? List<*>)?.map { it as? String ?: throw OmniFailure("background_scope") }
        ?: throw OmniFailure("background_scope")

private fun jsonStrings(value: JSONArray): List<String> = (0 until value.length()).map(value::getString)

private fun jsonRecord(value: JSONObject): OmniRow =
    value.keys().asSequence().associateWith { key -> value.get(key).takeUnless { it == JSONObject.NULL } }
