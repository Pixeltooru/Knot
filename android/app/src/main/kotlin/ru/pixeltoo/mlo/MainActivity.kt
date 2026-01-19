package ru.pixeltoo.knot

import android.os.Bundle
import android.util.Log
import android.app.ActivityManager
import android.content.Context
import android.os.PowerManager
import android.os.Build
import android.view.WindowManager
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val TAG = "🔷 KNOT_CLIENT [ANDROID_ACTIVITY]"
        private const val CHANNEL = "ru.pixeltoo.knot/native"
        private const val LIFECYCLE_CHANNEL = "app_lifecycle"
        private const val MUSIC_PLAYER_CHANNEL = "ru.pixeltoo.knot/music_player"
    }
    
    private var methodChannel: MethodChannel? = null
    private var lifecycleChannel: MethodChannel? = null
    private var musicPlayerChannel: MethodChannel? = null
    private var lifecycleHandler: AppLifecycleHandler? = null
    private var wakeLock: PowerManager.WakeLock? = null
    
    override fun onCreate(savedInstanceState: Bundle?) {
        try {
            Log.i(TAG, "onCreate() called")
            
            // Отключаем системный splash screen
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                splashScreen.setOnExitAnimationListener { splashScreenView ->
                    splashScreenView.remove()
                }
            }
            
            super.onCreate(savedInstanceState)
            
            // Настраиваем WakeLock для работы при выключенном экране
            setupWakeLock()
            
            // Настраиваем окно для работы при заблокированном экране
            setupWindowFlags()
            
            // Запрашиваем отключение оптимизации батареи
            requestBatteryOptimizationDisable()
            
            Log.i(TAG, "onCreate() completed with all optimizations")
        } catch (e: Exception) {
            Log.e(TAG, "Error in onCreate: ${e.message}", e)
            // Don't crash, try to continue
        }
    }
    
    private fun setupWakeLock() {
        try {
            val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = powerManager.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK or 
                PowerManager.ACQUIRE_CAUSES_WAKEUP or
                PowerManager.ON_AFTER_RELEASE,
                "$TAG:WakeLock"
            )
            wakeLock?.acquire(10*60*60*1000L) // 10 hours
            Log.i(TAG, "✅ WakeLock acquired - app will work with screen off")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to setup WakeLock: ${e.message}")
        }
    }
    
    private fun setupWindowFlags() {
        try {
            window.addFlags(
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
            Log.i(TAG, "✅ Window flags set - app will show on lock screen")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to setup window flags: ${e.message}")
        }
    }
    
    private fun requestBatteryOptimizationDisable() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                val packageName = packageName
                
                if (!pm.isIgnoringBatteryOptimizations(packageName)) {
                    val intent = Intent()
                    intent.action = Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS
                    intent.data = Uri.parse("package:$packageName")
                    startActivity(intent)
                    Log.i(TAG, "📱 Requesting battery optimization disable")
                } else {
                    Log.i(TAG, "✅ Battery optimization already disabled")
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to request battery optimization: ${e.message}")
        }
    }
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        try {
            methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            
            // ✅ НОВОЕ: Создаем канал для жизненного цикла приложения
            lifecycleChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LIFECYCLE_CHANNEL)
            
            // ✅ НОВОЕ: Инициализируем обработчик жизненного цикла
            lifecycleHandler = AppLifecycleHandler(lifecycleChannel!!)
            application.registerActivityLifecycleCallbacks(lifecycleHandler)
            Log.i(TAG, "✅ Lifecycle handler registered for WebSocket background support")
            
            // 🎵 НОВОЕ: Создаем канал для музыкального плеера
            musicPlayerChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MUSIC_PLAYER_CHANNEL)
            MusicPlayerService.setMethodChannel(musicPlayerChannel!!)
            setupMusicPlayerChannel()
            Log.i(TAG, "🎵 Music player channel registered")
            
            methodChannel?.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getNetworkInfo" -> {
                        result.success("Network OK")
                    }
                    "getMemoryInfo" -> {
                        try {
                            val memoryInfo = getMemoryInfo()
                            result.success(memoryInfo)
                        } catch (e: Exception) {
                            Log.e(TAG, "Error getting memory info: ${e.message}", e)
                            result.error("MEMORY_ERROR", e.message, null)
                        }
                    }
                    "logError" -> {
                        try {
                            val type = call.argument<String>("type") ?: "UNKNOWN"
                            val message = call.argument<String>("message") ?: ""
                            val timestamp = call.argument<Long>("timestamp") ?: System.currentTimeMillis()
                            
                            Log.e("KNOT_CLIENT_ERROR", "[$type] $message (timestamp: $timestamp)")
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("LOG_ERROR", e.message, null)
                        }
                    }
                    "emergencyMemoryCleanup" -> {
                        try {
                            performEmergencyMemoryCleanup()
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e(TAG, "Emergency cleanup failed: ${e.message}", e)
                            result.error("CLEANUP_ERROR", e.message, null)
                        }
                    }
                    else -> {
                        result.notImplemented()
                    }
                }
            }
            Log.i(TAG, "Flutter engine configured successfully")
        } catch (e: Exception) {
            Log.e(TAG, "Error configuring Flutter engine: ${e.message}", e)
        }
    }
    
    /**
     * 🎵 Настройка канала для музыкального плеера
     */
    private fun setupMusicPlayerChannel() {
        musicPlayerChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "startMusicService" -> {
                    try {
                        val track = call.argument<String>("track") ?: ""
                        val artist = call.argument<String>("artist") ?: ""
                        val isPlaying = call.argument<Boolean>("isPlaying") ?: false
                        
                        startMusicService(track, artist, isPlaying)
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(TAG, "Failed to start music service: ${e.message}", e)
                        result.error("MUSIC_SERVICE_ERROR", e.message, null)
                    }
                }
                "stopMusicService" -> {
                    try {
                        stopMusicService()
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(TAG, "Failed to stop music service: ${e.message}", e)
                        result.error("MUSIC_SERVICE_ERROR", e.message, null)
                    }
                }
                "updateMusicInfo" -> {
                    try {
                        val track = call.argument<String>("track") ?: ""
                        val artist = call.argument<String>("artist") ?: ""
                        val isPlaying = call.argument<Boolean>("isPlaying") ?: false
                        
                        updateMusicService(track, artist, isPlaying)
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(TAG, "Failed to update music info: ${e.message}", e)
                        result.error("MUSIC_SERVICE_ERROR", e.message, null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
    
    /**
     * 🎵 Запуск сервиса музыкального плеера
     */
    private fun startMusicService(track: String, artist: String, isPlaying: Boolean) {
        val intent = Intent(this, MusicPlayerService::class.java).apply {
            putExtra("track", track)
            putExtra("artist", artist)
            putExtra("isPlaying", isPlaying)
        }
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
        Log.i(TAG, "🎵 Music service started: $track - $artist")
    }
    
    /**
     * 🎵 Остановка сервиса музыкального плеера
     */
    private fun stopMusicService() {
        val intent = Intent(this, MusicPlayerService::class.java)
        stopService(intent)
        Log.i(TAG, "🎵 Music service stopped")
    }
    
    /**
     * 🎵 Обновление информации о треке
     */
    private fun updateMusicService(track: String, artist: String, isPlaying: Boolean) {
        val intent = Intent(this, MusicPlayerService::class.java).apply {
            putExtra("track", track)
            putExtra("artist", artist)
            putExtra("isPlaying", isPlaying)
        }
        startService(intent)
        Log.i(TAG, "🎵 Music info updated: $track - $artist (playing: $isPlaying)")
    }
    
    override fun onStart() {
        try {
            Log.i(TAG, "onStart() called")
            super.onStart()
        } catch (e: Exception) {
            Log.e(TAG, "Error in onStart: ${e.message}", e)
        }
    }
    
    override fun onResume() {
        try {
            Log.i(TAG, "onResume() called - App is now visible")
            super.onResume()
        } catch (e: Exception) {
            Log.e(TAG, "Error in onResume: ${e.message}", e)
        }
    }
    
    override fun onPause() {
        try {
            Log.i(TAG, "onPause() called - App going to background")
            super.onPause()
        } catch (e: Exception) {
            Log.e(TAG, "Error in onPause: ${e.message}", e)
        }
    }
    
    override fun onStop() {
        try {
            Log.i(TAG, "onStop() called")
            super.onStop()
        } catch (e: Exception) {
            Log.e(TAG, "Error in onStop: ${e.message}", e)
        }
    }
    
    override fun onDestroy() {
        try {
            Log.i(TAG, "onDestroy() called")
            
            // Освобождаем WakeLock
            wakeLock?.let {
                if (it.isHeld) {
                    it.release()
                    Log.i(TAG, "WakeLock released")
                }
            }
            wakeLock = null
            
            // ✅ НОВОЕ: Отменяем регистрацию обработчика жизненного цикла
            lifecycleHandler?.let {
                try {
                    application.unregisterActivityLifecycleCallbacks(it)
                    Log.i(TAG, "✅ Lifecycle handler unregistered")
                } catch (e: Exception) {
                    Log.w(TAG, "Failed to unregister lifecycle callbacks: ${e.message}")
                }
            }
            lifecycleHandler = null
            lifecycleChannel = null
            
            musicPlayerChannel?.setMethodCallHandler(null)
            musicPlayerChannel = null
            
            methodChannel?.setMethodCallHandler(null)
            methodChannel = null
            super.onDestroy()
        } catch (e: Exception) {
            Log.e(TAG, "Error in onDestroy: ${e.message}", e)
        }
    }
    
    override fun onRestart() {
        try {
            Log.i(TAG, "onRestart() called - App returning from background")
            super.onRestart()
        } catch (e: Exception) {
            Log.e(TAG, "Error in onRestart: ${e.message}", e)
        }
    }
    
    override fun onLowMemory() {
        try {
            Log.w(TAG, "⚠️ LOW MEMORY WARNING - Cleaning up resources")
            super.onLowMemory()
            System.gc()
        } catch (e: Exception) {
            Log.e(TAG, "Error in onLowMemory: ${e.message}", e)
        }
    }
    
    override fun onTrimMemory(level: Int) {
        try {
            Log.w(TAG, "⚠️ TRIM MEMORY called with level: $level")
            super.onTrimMemory(level)
            if (level >= TRIM_MEMORY_MODERATE) {
                System.gc()
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error in onTrimMemory: ${e.message}", e)
        }
    }
    
    private fun getMemoryInfo(): Map<String, Any> {
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memoryInfo = ActivityManager.MemoryInfo()
        activityManager.getMemoryInfo(memoryInfo)
        
        val runtime = Runtime.getRuntime()
        val usedMemory = runtime.totalMemory() - runtime.freeMemory()
        
        return mapOf(
            "usedMemoryMB" to (usedMemory / (1024 * 1024)),
            "availableMemoryMB" to (memoryInfo.availMem / (1024 * 1024)),
            "totalMemoryMB" to (memoryInfo.totalMem / (1024 * 1024)),
            "lowMemory" to memoryInfo.lowMemory,
            "threshold" to (memoryInfo.threshold / (1024 * 1024))
        )
    }
    
    private fun performEmergencyMemoryCleanup() {
        Log.w(TAG, "🚨 Performing emergency memory cleanup...")
        
        // Принудительная сборка мусора
        System.gc()
        Runtime.getRuntime().gc()
        
        // Дополнительная очистка
        try {
            Thread.sleep(100)
            System.gc()
        } catch (e: InterruptedException) {
            Thread.currentThread().interrupt()
        }
        
        Log.w(TAG, "🚨 Emergency memory cleanup completed")
    }
}
