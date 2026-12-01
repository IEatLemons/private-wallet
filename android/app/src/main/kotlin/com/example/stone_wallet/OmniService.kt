package com.example.stone_wallet

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

internal class OmniService : Service() {
    private var engine: FlutterEngine? = null
    private var channel: MethodChannel? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try {
            if (Build.VERSION.SDK_INT >= 34) {
                startForeground(NOTIFICATION_ID, notification(), ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
            } else {
                startForeground(NOTIFICATION_ID, notification())
            }
        } catch (_: RuntimeException) {
            stopSelf()
            return START_NOT_STICKY
        }
        if (engine == null && !running) {
            running = true
            OmniRuntime.executor.execute {
                val granted = runCatching { OmniRuntime.database(applicationContext).hasGrants() }.getOrDefault(false)
                Handler(mainLooper).post {
                    if (running && granted) startEngine() else stopSelf()
                }
            }
        }
        return START_STICKY
    }

    private fun startEngine() {
        try {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(applicationContext)
            loader.ensureInitializationComplete(applicationContext, null)
            val worker = FlutterEngine(applicationContext, null, false)
            engine = worker
            channel = OmniRuntime.register(applicationContext, worker, worker = true)
            worker.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "omniBackgroundMain"),
            )
        } catch (_: RuntimeException) {
            stopSelf()
        }
    }

    private fun notification(): Notification {
        val title = getString(R.string.omni_worker_title)
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL_ID, title, NotificationManager.IMPORTANCE_LOW),
            )
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        return builder
            .setSmallIcon(android.R.drawable.stat_notify_sync_noanim)
            .setContentTitle(title)
            .setContentText(getString(R.string.omni_worker_description))
            .setContentIntent(open)
            .setOngoing(true)
            .build()
    }

    override fun onDestroy() {
        running = false
        channel?.setMethodCallHandler(null)
        channel = null
        engine?.destroy()
        engine = null
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL_ID = "omni_background"
        private const val NOTIFICATION_ID = 4812
        @Volatile var running = false
            private set

        fun start(context: Context) {
            val intent = Intent(context, OmniService::class.java)
            try {
                if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(intent)
                else context.startService(intent)
            } catch (_: RuntimeException) {
                throw OmniFailure("background_install_failed")
            }
        }

        fun stopIfIdle(context: Context, database: OmniDatabase) {
            if (running && !database.hasGrants()) context.stopService(Intent(context, OmniService::class.java))
        }
    }
}

internal class OmniBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED && intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        val pending = goAsync()
        OmniRuntime.executor.execute {
            try {
                if (OmniRuntime.database(context).hasGrants()) OmniService.start(context)
            } catch (_: Exception) {
                // The app can restart the existing grants from its visible UI.
            } finally {
                pending.finish()
            }
        }
    }
}
