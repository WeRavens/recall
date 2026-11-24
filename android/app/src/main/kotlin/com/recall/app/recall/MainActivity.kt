package com.recall.app.recall

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.recall.app/os_bridge"
        private val KNOWN_PATCHER_PACKAGES = listOf(
            "com.chelpus.lackypatch",
            "com.dimonvideo.luckypatcher",
            "com.forpda.lp",
            "com.android.vending.billing.InAppBillingService.COIN",
            "com.android.vending.billing.InAppBillingService.LACK",
            "com.android.vending.billing.InAppBillingService.LUCK",
            "com.android.vending.billing.InAppBillingService.CLON",
            "uret.jasi2169.patcher",
            "madkite.freedom",
            "org.creeplays.hack",
        )
    }

    private var methodChannel: MethodChannel? = null
    private var pendingSharedText: String? = null
    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pendingSharedText = extractTextFromIntent(intent)
        initSoundPool()
    }

    private fun initSoundPool() {
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val pool = SoundPool.Builder()
            .setMaxStreams(4)
            .setAudioAttributes(attrs)
            .build()
        soundIds["flip"] = pool.load(this, R.raw.membalik_kartu, 1)
        soundIds["correct"] = pool.load(this, R.raw.review_benar, 1)
        soundIds["wrong"] = pool.load(this, R.raw.review_salah, 1)
        soundIds["streak"] = pool.load(this, R.raw.streak, 1)
        soundIds["reminder"] = pool.load(this, R.raw.pengingat_review, 1)
        soundPool = pool
    }

    override fun onDestroy() {
        soundPool?.release()
        soundPool = null
        soundIds.clear()
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val incoming = extractTextFromIntent(intent)
        if (!incoming.isNullOrBlank()) {
            pendingSharedText = incoming
            methodChannel?.invokeMethod("onSharedText", incoming)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialSharedText" -> {
                    val text = pendingSharedText
                    pendingSharedText = null
                    result.success(text)
                }
                "updateHomeWidget" -> {
                    val dueCount = call.argument<Int>("dueCount") ?: 0
                    val streakDays = call.argument<Int>("streakDays") ?: 0
                    val totalCards = call.argument<Int>("totalCards") ?: 0
                    val prefs = getSharedPreferences(
                        RecallHomeWidgetProvider.PREFS_NAME,
                        Context.MODE_PRIVATE,
                    )
                    prefs.edit()
                        .putInt(RecallHomeWidgetProvider.KEY_DUE_COUNT, dueCount)
                        .putInt(RecallHomeWidgetProvider.KEY_STREAK_DAYS, streakDays)
                        .putInt(RecallHomeWidgetProvider.KEY_TOTAL_CARDS, totalCards)
                        .apply()
                    RecallHomeWidgetProvider.updateAllWidgets(this)
                    result.success(true)
                }
                "checkDeviceIntegrity" -> {
                    val hasPatcher = hasKnownPatcherInstalled()
                    val packageValid = applicationContext.packageName == "com.recall.app.recall"
                    result.success(
                        mapOf(
                            "hasPatcher" to hasPatcher,
                            "packageValid" to packageValid,
                        ),
                    )
                }
                "playSoundEffect" -> {
                    val key = call.argument<String>("sound")
                    val soundId = if (key != null) soundIds[key] else null
                    if (soundId != null) {
                        soundPool?.play(soundId, 1f, 1f, 1, 0, 1f)
                    }
                    result.success(soundId != null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun hasKnownPatcherInstalled(): Boolean {
        val pm = packageManager
        for (pkg in KNOWN_PATCHER_PACKAGES) {
            try {
                pm.getPackageInfo(pkg, PackageManager.GET_ACTIVITIES)
                return true
            } catch (_: PackageManager.NameNotFoundException) {
                // Not installed
            } catch (_: Exception) {
                // Ignore query restrictions
            }
        }
        return false
    }

    private fun extractTextFromIntent(intent: Intent?): String? {
        if (intent == null) return null
        val text: CharSequence? = when (intent.action) {
            Intent.ACTION_PROCESS_TEXT -> intent.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)
            Intent.ACTION_SEND -> intent.getStringExtra(Intent.EXTRA_TEXT)
            else -> null
        }
        val cleaned = text?.toString()?.trim()
        return if (cleaned.isNullOrEmpty()) null else cleaned
    }
}
