package `in`.hooplock.agent.sync

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.Network
import android.os.Build
import android.os.IBinder
import android.os.UserManager
import android.util.Log
import `in`.hooplock.agent.R
import `in`.hooplock.agent.core.Api
import `in`.hooplock.agent.core.Prefs
import `in`.hooplock.agent.ui.StatusActivity

/**
 * Keeps HoopLock running in the background (foreground service with a quiet notification) and holds
 * one long-poll request to the server (/agent/v1/wait). When the shop locks or unlocks, the server
 * answers that request immediately and the phone syncs: seconds instead of the 10-15 minute heartbeat.
 *
 * Also syncs the moment the screen turns on and when the internet comes back, so a phone that was
 * asleep or offline picks up a lock as soon as the customer uses it.
 * Device Owner apps may start a foreground service from the background, and HoopLock blocks
 * "Force stop" for itself (Policy.applyBase), so this stays up. START_STICKY + the heartbeat alarm
 * restart it if the system ever kills it.
 */
class LiveService : Service() {
    @Volatile private var running = false
    private var loop: Thread? = null
    private val wake = Object()
    private var lastScreenSync = 0L

    private val screen = object : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) {
            val now = System.currentTimeMillis()
            if (now - lastScreenSync < 20_000) return
            lastScreenSync = now
            Syncer.syncNow(c, "screen")
            poke()
        }
    }

    private val net = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) {
            Syncer.syncNow(this@LiveService, "network")
            poke()
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        goForeground()
        runCatching {
            registerReceiver(screen, IntentFilter().apply {
                addAction(Intent.ACTION_SCREEN_ON); addAction(Intent.ACTION_USER_PRESENT)
            })
        }
        runCatching { getSystemService(ConnectivityManager::class.java).registerDefaultNetworkCallback(net) }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        goForeground()
        if (loop?.isAlive != true) {
            running = true
            loop = Thread(::run, "hooplock-live").also { it.start() }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        running = false
        poke()
        runCatching { unregisterReceiver(screen) }
        runCatching { getSystemService(ConnectivityManager::class.java).unregisterNetworkCallback(net) }
        super.onDestroy()
    }

    private fun poke() = synchronized(wake) { wake.notifyAll() }

    private fun pause(ms: Long) = synchronized(wake) { runCatching { wake.wait(ms) } }

    private fun run() {
        var failures = 0
        while (running) {
            val prefs = Prefs(this)
            if (!prefs.enrolled || prefs.releasedDone) { stopSelf(); return }
            val cm = getSystemService(ConnectivityManager::class.java)
            if (cm.activeNetwork == null) { pause(120_000); continue } // network callback wakes us
            try {
                val seq = prefs.lastSeq
                val changed = Api(prefs).waitChange(seq, WAIT_SECONDS)
                failures = 0
                if (changed) {
                    Syncer.syncBlocking(this, "live")
                    // Something was pending that a sync did not clear (e.g. no location fix yet): don't spin.
                    if (Prefs(this).lastSeq == seq) pause(30_000)
                }
            } catch (t: Throwable) {
                failures++
                Log.w(TAG, "live wait failed ($failures): ${t.message}")
                pause((5_000L shl (failures - 1).coerceAtMost(4)).coerceAtMost(60_000))
            }
        }
    }

    private fun goForeground() {
        val nm = getSystemService(NotificationManager::class.java)
        if (nm.getNotificationChannel(CHANNEL) == null) {
            nm.createNotificationChannel(NotificationChannel(CHANNEL, getString(R.string.live_channel), NotificationManager.IMPORTANCE_MIN)
                .apply { setShowBadge(false) })
        }
        val pi = PendingIntent.getActivity(this, 2, Intent(this, StatusActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        val n = Notification.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_lock)
            .setContentTitle(getString(R.string.app_name))
            .setContentText(getString(R.string.live_text))
            .setOngoing(true)
            .setContentIntent(pi)
            .build()
        runCatching {
            if (Build.VERSION.SDK_INT >= 34) startForeground(NOTE_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
            else startForeground(NOTE_ID, n)
        }.onFailure { Log.w(TAG, "foreground failed: ${it.message}") }
    }

    companion object {
        private const val TAG = "HoopLock"
        private const val CHANNEL = "live"
        private const val NOTE_ID = 7
        private const val WAIT_SECONDS = 50

        /** Safe to call often (boot, alarm, app start, after enrolment). */
        fun start(ctx: Context) {
            val app = ctx.applicationContext
            runCatching {
                if (!app.getSystemService(UserManager::class.java).isUserUnlocked) return
                val p = Prefs(app)
                if (!p.enrolled || p.releasedDone) return
                app.startForegroundService(Intent(app, LiveService::class.java))
            }.onFailure { Log.w(TAG, "live service start failed: ${it.message}") }
        }

        fun stop(ctx: Context) { runCatching { ctx.stopService(Intent(ctx, LiveService::class.java)) } }
    }
}
