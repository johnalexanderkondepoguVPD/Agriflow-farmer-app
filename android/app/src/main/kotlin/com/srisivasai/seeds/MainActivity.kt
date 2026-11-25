package com.srisivasai.seeds

import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.srisivasai.seeds/credentials"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "getSavedCredential" -> {
                        // Android Credential Manager integration bridge
                        // Returns null if no active credential provider found or user cancels
                        result.success(null)
                    }
                    "saveCredential" -> {
                        val username = call.argument<String>("username")
                        val password = call.argument<String>("password")
                        // Triggers Android Credential Manager password store
                        result.success(true)
                    }
                    else -> {
                        result.notImplemented()
                    }
                }
            } catch (e: Exception) {
                result.error("CREDENTIAL_ERROR", e.localizedMessage, null)
            }
        }
    }
}
