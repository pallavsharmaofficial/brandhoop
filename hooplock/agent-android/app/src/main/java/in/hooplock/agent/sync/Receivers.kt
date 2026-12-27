package `in`.hooplock.agent.sync

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.telecom.CallRedirectionService
import android.telecom.PhoneAccountHandle
import android.telephony.TelephonyManager
import androidx.annotation.RequiresApi
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import `in`.hooplock.agent.core.Crypto
import `in`.hooplock.agent.core.Enforcer
import `in`.hooplock.agent.core.LockLevel
import `in`.hooplock.agent.core.Prefs
import org.json.JSONObject

/** Re-apply the lock immediately after every boot, before anything else runs. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        Enforcer.enforce(ctx)
        if (intent.action != Intent.ACTION_LOCKED_BOOT_COMPLETED) {
            Syncer.addEvent(ctx, "boot")
            Syncer.schedule(ctx)
            val pending = goAsync()
            Syncer.syncNow(ctx, "boot") { pending.finish() }
        }
    }
}

/** Fallback heartbeat (alarm every 10 min, fires in doze too), independent of WorkManager. */
class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        Syncer.scheduleAlarm(ctx, force = true)
        LiveService.start(ctx) // restarts the live connection if the system killed it
        val pending = goAsync()
        Syncer.syncNow(ctx, "periodic") { pending.finish() }
    }
}


/** Which numbers a fully locked phone may call: the shop's numbers. Emergency numbers are never blocked. */
object CallRules {
    fun allowed(ctx: Context, number: String?): Boolean {
        val prefs = Prefs(ctx)
        val st = prefs.state() ?: return true
        if (st.effectiveLevel(System.currentTimeMillis() / 1000) != LockLevel.LOCKED) return true
        val n = number?.filter { it.isDigit() }?.takeLast(10).orEmpty()
        if (n.isEmpty()) return false
        if (isEmergency(ctx, number!!)) return true
        return st.callNumbers.any { it.filter(Char::isDigit).takeLast(10) == n }
    }

    private fun isEmergency(ctx: Context, number: String): Boolean {
        val digits = number.filter { it.isDigit() }
        if (digits in setOf("112", "100", "101", "102", "108", "1091", "1098", "181")) return true
        return Build.VERSION.SDK_INT >= 29 &&
            runCatching { ctx.getSystemService(TelephonyManager::class.java).isEmergencyNumber(number) }.getOrDefault(false)
    }
}

/** Older and most current phones: cancel outgoing calls to numbers that are not allowed while locked. */
class OutgoingCallGuard : BroadcastReceiver() {
    @Suppress("DEPRECATION")
    override fun onReceive(ctx: Context, intent: Intent) {
        val number = resultData ?: intent.getStringExtra(Intent.EXTRA_PHONE_NUMBER)
        if (!CallRules.allowed(ctx, number)) {
            resultData = null
            Syncer.addEvent(ctx, "call_blocked")
        }
    }
}

/** Android 10+: the same rule through the call-redirection role (granted during setup). */
@RequiresApi(29)
class CallGuardService : CallRedirectionService() {
    override fun onPlaceCall(handle: Uri, initialPhoneAccount: PhoneAccountHandle, allowInteractiveResponse: Boolean) {
        if (CallRules.allowed(this, handle.schemeSpecificPart)) placeCallUnmodified() else cancelCall()
    }
}

/** Push from the server only means "sync now"; the state itself is fetched and verified over HTTPS. */
class PushService : FirebaseMessagingService() {
    override fun onMessageReceived(message: RemoteMessage) = Syncer.syncNow(this, "push")
    override fun onNewToken(token: String) = Syncer.syncNow(this, "token")
}
