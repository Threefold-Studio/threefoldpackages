// The Android side of the comfort signals (SOP R11.57): Battery Saver and the
// thermal status, read on request and pushed to Dart whenever one changes.
// Android has no Reduce Transparency setting, so that signal is always false.
package co.threefoldstudio.threefold_ui

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.PowerManager
import io.flutter.embedding.engine.plugins.FlutterPlugin

class ThreefoldUiPlugin : FlutterPlugin, ComfortSignalsHostApi {
    private var context: Context? = null
    private var powerManager: PowerManager? = null
    private var flutterApi: ComfortSignalsFlutterApi? = null
    private var receiver: BroadcastReceiver? = null
    private var thermalListener: PowerManager.OnThermalStatusChangedListener? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val ctx = binding.applicationContext
        context = ctx
        powerManager = ctx.getSystemService(Context.POWER_SERVICE) as? PowerManager
        flutterApi = ComfortSignalsFlutterApi(binding.binaryMessenger)
        ComfortSignalsHostApi.setUp(binding.binaryMessenger, this)

        // Broadcasts and the main executor both run on the main thread, which
        // Flutter channels require.
        val r = object : BroadcastReceiver() {
            override fun onReceive(c: Context?, intent: Intent?) = push()
        }
        val filter = IntentFilter(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ctx.registerReceiver(r, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            ctx.registerReceiver(r, filter)
        }
        receiver = r

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val pm = powerManager
            if (pm != null) {
                val l = PowerManager.OnThermalStatusChangedListener { push() }
                pm.addThermalStatusListener(ctx.mainExecutor, l)
                thermalListener = l
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        receiver?.let { context?.unregisterReceiver(it) }
        receiver = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            thermalListener?.let { powerManager?.removeThermalStatusListener(it) }
        }
        thermalListener = null
        ComfortSignalsHostApi.setUp(binding.binaryMessenger, null)
        flutterApi = null
        powerManager = null
        context = null
    }

    override fun read(): ComfortReading = current()

    private fun current(): ComfortReading {
        val pm = powerManager
        val thermal = if (pm != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            level(pm.currentThermalStatus)
        } else {
            ThermalLevel.NOMINAL
        }
        return ComfortReading(
            reduceTransparency = false,
            lowPowerMode = pm?.isPowerSaveMode ?: false,
            thermal = thermal,
        )
    }

    private fun push() {
        // Nothing to do if Dart is not listening yet; it reads on start.
        flutterApi?.changed(current()) {}
    }

    companion object {
        /**
         * Folds Android's seven thermal statuses into iOS's four steps. Light
         * and moderate throttling count as fair; severe as serious; critical,
         * emergency and shutdown as critical.
         */
        fun level(status: Int): ThermalLevel = when {
            status <= PowerManager.THERMAL_STATUS_NONE -> ThermalLevel.NOMINAL
            status <= PowerManager.THERMAL_STATUS_MODERATE -> ThermalLevel.FAIR
            status == PowerManager.THERMAL_STATUS_SEVERE -> ThermalLevel.SERIOUS
            else -> ThermalLevel.CRITICAL
        }
    }
}
