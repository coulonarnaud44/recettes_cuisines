package com.coulons.recettes_des_coulons

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Reçoit les liens et textes envoyés par le bouton « Partager » des autres applis. */
class MainActivity : FlutterActivity() {
    private var canal: MethodChannel? = null
    private var recu: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Après une rotation ou un retour, l'ancien partage ne doit pas revenir
        if (savedInstanceState == null) recu = texte(intent)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "recettes/partage").apply {
            setMethodCallHandler { appel, resultat ->
                if (appel.method == "prendre") {
                    resultat.success(recu)
                    recu = null
                } else {
                    resultat.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val nouveau = texte(intent) ?: return
        recu = nouveau
        canal?.invokeMethod("nouveau", null)
    }

    private fun texte(intent: Intent?): String? {
        if (intent?.action != Intent.ACTION_SEND) return null
        // Relancée depuis les applis récentes, l'activité reçoit encore l'ancien partage
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return null
        return intent.getStringExtra(Intent.EXTRA_TEXT)
    }
}
