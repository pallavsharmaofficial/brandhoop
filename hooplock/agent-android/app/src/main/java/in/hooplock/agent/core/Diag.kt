package `in`.hooplock.agent.core

import android.content.Context
import android.os.Build
import android.provider.Settings
import android.util.Log
import `in`.hooplock.agent.BuildConfig
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/**
 * Setup breadcrumbs sent to the server (POST /agent/v1/diag, logged as "agent diag").
 * QR setup runs before debugging can be switched on, so this is the only way to see how far the
 * phone got and why it failed. Only runs until the phone is enrolled; never blocks the caller.
 * Steps before the server address is known (it arrives in the QR extras) are queued in prefs.
 */
object Diag {
    private const val KEY = "diag_queue"

    fun step(ctx: Context, step: String, data: JSONObject = JSONObject()) {
        val app = ctx.applicationContext ?: ctx
        runCatching {
            val prefs = Prefs(app)
            if (prefs.enrolled && step != "crash" && step != "enrolled") return
            val e = JSONObject()
                .put("step", step)
                .put("at", System.currentTimeMillis())
                .put("setupDone", setupDone(app))
                .put("data", data)
            Log.i("HoopLock", "diag $step $data")
            val q = queue(app).put(e)
            save(app, q)
        }
        Thread { flush(app) }.start()
    }

    /** Records a step and waits up to [waitMs] for it to reach the server (call before finish()). */
    fun stepAndWait(ctx: Context, step: String, data: JSONObject = JSONObject(), waitMs: Long = 3000) {
        val app = ctx.applicationContext ?: ctx
        runCatching {
            val prefs = Prefs(app)
            if (prefs.enrolled) return
            val e = JSONObject().put("step", step).put("at", System.currentTimeMillis())
                .put("setupDone", setupDone(app)).put("data", data)
            Log.i("HoopLock", "diag $step $data")
            save(app, queue(app).put(e))
            val t = Thread { flush(app) }
            t.start(); t.join(waitMs)
        }
    }

    /** Synchronous variant for the crash handler (the process dies right after). */
    fun crash(ctx: Context, t: Throwable) {
        runCatching {
            step(ctx, "crash", JSONObject().put("error", t.toString()).put("stack", Log.getStackTraceString(t).take(3000)))
            flush(ctx.applicationContext ?: ctx)
        }
    }

    @Synchronized
    fun flush(ctx: Context) {
        runCatching {
            val server = Prefs(ctx).server.trimEnd('/').ifEmpty { BuildConfig.DIAG_URL.trimEnd('/') }
            if (!server.startsWith("https://")) return
            val q = queue(ctx)
            if (q.length() == 0) return
            val body = JSONObject()
                .put("brand", Build.BRAND).put("manufacturer", Build.MANUFACTURER).put("model", Build.MODEL)
                .put("sdk", Build.VERSION.SDK_INT).put("release", Build.VERSION.RELEASE)
                .put("agent", BuildConfig.VERSION_NAME).put("token", Prefs(ctx).enrollToken.take(6))
                .put("events", q)
            val c = URL("$server/agent/v1/diag").openConnection() as HttpURLConnection
            try {
                c.requestMethod = "POST"; c.connectTimeout = 8_000; c.readTimeout = 8_000; c.doOutput = true
                c.setRequestProperty("content-type", "application/json")
                c.outputStream.use { it.write(body.toString().toByteArray()) }
                if (c.responseCode in 200..299) save(ctx, JSONArray())
            } finally { c.disconnect() }
        }.onFailure { Log.w("HoopLock", "diag flush failed: ${it.message}") }
    }

    private fun setupDone(ctx: Context): Boolean =
        runCatching { Settings.Secure.getInt(ctx.contentResolver, "user_setup_complete", 0) == 1 }.getOrDefault(true)

    private fun prefs(ctx: Context) =
        (if (Build.VERSION.SDK_INT >= 24) ctx.createDeviceProtectedStorageContext() else ctx)
            .getSharedPreferences("hooplock_diag", Context.MODE_PRIVATE)

    private fun queue(ctx: Context): JSONArray =
        runCatching { JSONArray(prefs(ctx).getString(KEY, "[]")) }.getOrDefault(JSONArray()).let {
            // keep the newest 40
            if (it.length() <= 40) it else JSONArray().apply { for (i in it.length() - 40 until it.length()) put(it.get(i)) }
        }

    private fun save(ctx: Context, q: JSONArray) { prefs(ctx).edit().putString(KEY, q.toString()).commit() }

    /** What the setup wizard handed us, without secrets. */
    fun describe(intent: android.content.Intent?): JSONObject {
        val o = JSONObject().put("action", intent?.action ?: "")
        runCatching {
            val ex = intent?.extras ?: return o
            val keys = JSONArray()
            for (k in ex.keySet()) keys.put(k.removePrefix("android.app.extra."))
            o.put("extras", keys)
            if (Build.VERSION.SDK_INT >= 31) {
                ex.getIntegerArrayList("android.app.extra.PROVISIONING_ALLOWED_PROVISIONING_MODES")?.let { o.put("allowedModes", JSONArray(it)) }
            }
            if (ex.containsKey("android.app.extra.PROVISIONING_TRIGGER")) o.put("trigger", ex.get("android.app.extra.PROVISIONING_TRIGGER").toString())
        }
        return o
    }
}
