package `in`.hooplock.agent

import android.app.Application
import android.os.UserManager
import `in`.hooplock.agent.core.Enforcer
import `in`.hooplock.agent.core.Prefs
import `in`.hooplock.agent.sync.Syncer

class HoopApp : Application() {
    override fun onCreate() {
        super.onCreate()
        val previous = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { t, e ->
            runCatching { `in`.hooplock.agent.core.Diag.crash(this, e) }
            previous?.uncaughtException(t, e)
        }
        runCatching {
            if (android.provider.Settings.Secure.getInt(contentResolver, "user_setup_complete", 1) == 0) {
                `in`.hooplock.agent.core.Diag.step(this, "app_start")
            }
        }
        runCatching { Enforcer.ensureChannel(this) }
        // After a reboot the app can start before the screen is first unlocked (direct boot, to re-apply
        // the lock). WorkManager lives in normal storage and is not available yet: schedule later.
        if (!getSystemService(UserManager::class.java).isUserUnlocked) return
        val prefs = Prefs(this)
        if (prefs.enrolled || prefs.enrollToken.isNotEmpty()) {
            Syncer.schedule(this) // also starts LiveService
        }
    }
}
