package ru.pixeltoo.knot

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Activity
import android.app.Application
import android.os.Build
import android.os.Bundle
import android.util.Log
import androidx.lifecycle.ProcessLifecycleOwner
import androidx.lifecycle.LifecycleObserver
import androidx.lifecycle.OnLifecycleEvent
import androidx.lifecycle.Lifecycle
import androidx.multidex.MultiDexApplication

class KnotApplication : MultiDexApplication(), LifecycleObserver, Application.ActivityLifecycleCallbacks {
    companion object {
        private const val TAG = "🔷 KNOT_CLIENT [APPLICATION]"
        @Volatile
        private var instance: KnotApplication? = null
        
        fun getInstance(): KnotApplication? = instance
    }
    
    private var currentActivity: Activity? = null
    private var isAppInForeground = false
    
    override fun onCreate() {
        super.onCreate()
        instance = this
        
        // Регистрируем lifecycle callbacks
        registerActivityLifecycleCallbacks(this)
        ProcessLifecycleOwner.get().lifecycle.addObserver(this)
        
        // Создаём notification channels ДО всего остального
        createNotificationChannels()
        
        // Save original handler before setting new one
        val originalHandler = Thread.getDefaultUncaughtExceptionHandler()
        
        // Set up global exception handler
        Thread.setDefaultUncaughtExceptionHandler { thread, throwable ->
            Log.e(TAG, "💥 UNCAUGHT EXCEPTION in thread ${thread.name}: ${throwable.message}", throwable)
            
            // Log the full stack trace
            throwable.printStackTrace()
            
            // Try to log to system
            try {
                android.util.Log.wtf(TAG, "Fatal exception", throwable)
            } catch (e: Exception) {
                // Ignore if logging fails
            }
            
            // Call original handler if exists
            originalHandler?.uncaughtException(thread, throwable)
        }
        
        Log.i(TAG, "Application initialized successfully")
    }
    
    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val notificationManager = getSystemService(NotificationManager::class.java)
            
            // Channel for background service
            val backgroundChannel = NotificationChannel(
                "knot_background_service",
                "Background Service",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Keeps app connected to receive messages"
                setShowBadge(false)
            }
            
            // Channel for messages
            val messagesChannel = NotificationChannel(
                "knot_messages",
                "Messages",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notifications for new messages"
                enableVibration(true)
                setShowBadge(true)
            }
            
            notificationManager?.createNotificationChannel(backgroundChannel)
            notificationManager?.createNotificationChannel(messagesChannel)
            
            Log.i(TAG, "✅ Notification channels created")
        }
    }
    
    override fun onLowMemory() {
        super.onLowMemory()
        Log.w(TAG, "⚠️ LOW MEMORY - System is running low on memory")
        System.gc()
    }
    
    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        Log.w(TAG, "⚠️ TRIM MEMORY - Level: $level")
        
        when (level) {
            TRIM_MEMORY_RUNNING_CRITICAL -> {
                Log.w(TAG, "Memory critically low while running")
                System.gc()
            }
            TRIM_MEMORY_RUNNING_LOW -> {
                Log.w(TAG, "Memory low while running")
            }
            TRIM_MEMORY_RUNNING_MODERATE -> {
                Log.w(TAG, "Memory moderately low while running")
            }
        }
    }
    
    // ========== Activity Lifecycle Callbacks ==========
    
    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {
        Log.i(TAG, "Activity created: ${activity.javaClass.simpleName}")
    }
    
    override fun onActivityStarted(activity: Activity) {
        currentActivity = activity
        Log.i(TAG, "Activity started: ${activity.javaClass.simpleName}")
    }
    
    override fun onActivityResumed(activity: Activity) {
        currentActivity = activity
        Log.i(TAG, "Activity resumed: ${activity.javaClass.simpleName}")
    }
    
    override fun onActivityPaused(activity: Activity) {
        Log.i(TAG, "Activity paused: ${activity.javaClass.simpleName}")
    }
    
    override fun onActivityStopped(activity: Activity) {
        if (currentActivity == activity) {
            currentActivity = null
        }
        Log.i(TAG, "Activity stopped: ${activity.javaClass.simpleName}")
    }
    
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {
        // Save state if needed
    }
    
    override fun onActivityDestroyed(activity: Activity) {
        Log.i(TAG, "Activity destroyed: ${activity.javaClass.simpleName}")
    }
    
    // ========== Lifecycle Observer Methods ==========
    
    @OnLifecycleEvent(Lifecycle.Event.ON_START)
    fun onEnterForeground() {
        isAppInForeground = true
        Log.i(TAG, "✅ App entered foreground")
    }
    
    @OnLifecycleEvent(Lifecycle.Event.ON_STOP)
    fun onEnterBackground() {
        isAppInForeground = false
        Log.i(TAG, "⚠️ App entered background - keeping services active")
    }
    
    fun getCurrentActivity(): Activity? = currentActivity
    fun isInForeground(): Boolean = isAppInForeground
}
