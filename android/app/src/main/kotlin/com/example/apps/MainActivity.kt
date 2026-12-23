package com.example.apps

import android.content.ComponentName
import android.content.pm.PackageManager
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // Cada icono es un activity-alias del manifiesto: "Icon_" + nombre.
    private val icons = listOf(
        "cat", "computer", "amber", "green", "blue", "white", "nyan", "anime",
        "simple", "gothic", "fear", "panda", "happy",
        "nekodark", "nekolight", "nekoflag", "nekoflagdark",
    )

    /** Icono elegido que se aplica al salir de la app. */
    private var pending: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "todoapp/screen")
            .setMethodCallHandler { call, result ->
                if (call.method == "awake") {
                    val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                    if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "todoapp/icon")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "get" -> result.success(pending ?: current())
                    "set" -> {
                        val name = call.arguments as? String
                        if (name in icons) {
                            pending = name
                            result.success(null)
                        } else {
                            result.error("unknown_icon", name, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // Algunos telefonos cierran la app al cambiar el icono; por eso se
    // espera a que ya no este en pantalla.
    override fun onStop() {
        super.onStop()
        val name = pending ?: return
        pending = null
        if (name != current()) apply(name)
    }

    // "com.example.apps" es el namespace, que no cambia con applicationId.
    private fun alias(name: String) = ComponentName(packageName, "com.example.apps.Icon_$name")

    private fun current(): String = icons.firstOrNull {
        packageManager.getComponentEnabledSetting(alias(it)) ==
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED
    } ?: icons.first()

    private fun apply(name: String) {
        // Primero se activa el nuevo para que siempre haya un icono.
        setEnabled(name, true)
        icons.filter { it != name }.forEach { setEnabled(it, false) }
    }

    private fun setEnabled(name: String, on: Boolean) {
        packageManager.setComponentEnabledSetting(
            alias(name),
            if (on) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.DONT_KILL_APP,
        )
    }
}
