package com.example.stone_wallet

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

internal object OmniRuntime {
    val executor = Executors.newSingleThreadExecutor()
    private var database: OmniDatabase? = null

    // Order grant changes and cursor commits across the UI and worker engines.
    fun database(context: Context): OmniDatabase =
        database ?: OmniDatabase(context.applicationContext).also { database = it }

    fun register(context: Context, engine: FlutterEngine, worker: Boolean): MethodChannel {
        var selected: Pair<String, String>? = null
        return MethodChannel(engine.dartExecutor.binaryMessenger, "asterkeel/android_omni").also { channel ->
            channel.setMethodCallHandler { call, result ->
                val args = (call.arguments as? Map<*, *>)?.entries
                    ?.associate { (key, value) -> (key as String) to value }
                    .orEmpty()
                executor.execute {
                    try {
                        val db = database(context)
                        val value = if (worker) {
                            db.workerCall(call.method, args, selected).also { response ->
                                if (call.method == "background.select") {
                                    selected = (response as? Map<*, *>)?.let {
                                        Pair(it["id"] as String, it["generation"] as String)
                                    }
                                }
                            }
                        } else {
                            db.call(call.method, args)
                        }
                        if (!worker && (call.method == "background.revoke" ||
                                call.method in setOf("pool.removeScope", "storage.write", "storage.delete"))) {
                            OmniService.stopIfIdle(context, db)
                        }
                        result.success(value)
                    } catch (failure: OmniFailure) {
                        result.error(failure.code, null, null)
                    } catch (_: Exception) {
                        result.error("omni_storage", null, null)
                    }
                }
            }
        }
    }
}
