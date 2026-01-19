package ru.pixeltoo.knot

import android.app.Activity
import android.app.Application
import android.os.Bundle
import io.flutter.plugin.common.MethodChannel

class AppLifecycleHandler(private val methodChannel: MethodChannel) : Application.ActivityLifecycleCallbacks {
    
    private var isAppInForeground = false
    private var activityCount = 0
    
    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {
        // Не используется
    }
    
    override fun onActivityStarted(activity: Activity) {
        activityCount++
        if (!isAppInForeground) {
            isAppInForeground = true
            methodChannel.invokeMethod("onResume", null)
        }
    }
    
    override fun onActivityResumed(activity: Activity) {
        // Активность возобновлена
    }
    
    override fun onActivityPaused(activity: Activity) {
        // Активность приостановлена
    }
    
    override fun onActivityStopped(activity: Activity) {
        activityCount--
        if (activityCount == 0 && isAppInForeground) {
            isAppInForeground = false
            methodChannel.invokeMethod("onPause", null)
        }
    }
    
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {
        // Не используется
    }
    
    override fun onActivityDestroyed(activity: Activity) {
        if (activityCount == 0) {
            methodChannel.invokeMethod("onDetached", null)
        }
    }
}