package com.nicasoph.nicadict

import android.content.ActivityNotFoundException
import android.content.Intent
import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// Réplica de MainActivity.kt: la UI vive en Flutter; este canal nativo
/// expone los intents de TTS que flutter_tts 4.x no publica (instalar datos
/// de voz / abrir los ajustes de TTS del sistema).
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "nica_dict/tts",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "installData" -> result.success(
                    startActivitySafely(Intent(TextToSpeech.Engine.ACTION_INSTALL_TTS_DATA))
                )
                "openSettings" -> result.success(
                    startActivitySafely(Intent("com.android.settings.TTS_SETTINGS"))
                )
                else -> result.notImplemented()
            }
        }
    }

    private fun startActivitySafely(intent: Intent): Boolean {
        return try {
            startActivity(intent)
            true
        } catch (e: ActivityNotFoundException) {
            false
        }
    }
}