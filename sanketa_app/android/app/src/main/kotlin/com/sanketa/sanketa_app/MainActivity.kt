package com.sanketa.sanketa_app

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.ConsumerIrManager
import android.media.MediaRouter
import android.media.projection.MediaProjectionManager
import android.net.wifi.WifiManager
import android.os.Build
import android.provider.Settings
import android.util.DisplayMetrics
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var multicastLock: WifiManager.MulticastLock? = null
    private val consumerIrManager: ConsumerIrManager? by lazy {
        getSystemService(Context.CONSUMER_IR_SERVICE) as? ConsumerIrManager
    }

    private var mirrorPermissionResult: MethodChannel.Result? = null
    private var pendingProjectionResultCode: Int? = null
    private var pendingProjectionData: Intent? = null
    private var nearbyDevicesPermissionResult: MethodChannel.Result? = null
    private var shareIntentChannel: MethodChannel? = null
    private var widgetChannel: MethodChannel? = null
    private var pendingWidgetCommand: String? = null

    companion object {
        private const val MIRROR_REQUEST_CODE = 9001
        private const val NEARBY_DEVICES_REQUEST_CODE = 9002
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sanketa/multicast")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "acquire" -> {
                        acquireMulticastLock()
                        result.success(true)
                    }
                    "release" -> {
                        releaseMulticastLock()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sanketa/ir")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasIrEmitter" -> result.success(
                        consumerIrManager?.hasIrEmitter() == true
                    )
                    "carrierFrequencies" -> {
                        val frequencies = consumerIrManager
                            ?.carrierFrequencies
                            ?.map { range -> (range.minFrequency + range.maxFrequency) / 2 }
                            ?: emptyList()
                        result.success(frequencies)
                    }
                    "transmit" -> transmitIr(call.argument("frequencyHz"), call.argument("pattern"), result)
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sanketa/permissions")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkNearbyDevices" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val granted = ContextCompat.checkSelfPermission(
                                this, Manifest.permission.NEARBY_WIFI_DEVICES
                            ) == PackageManager.PERMISSION_GRANTED
                            result.success(if (granted) "granted" else "denied")
                        } else {
                            result.success("granted")
                        }
                    }
                    "requestNearbyDevices" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val granted = ContextCompat.checkSelfPermission(
                                this, Manifest.permission.NEARBY_WIFI_DEVICES
                            ) == PackageManager.PERMISSION_GRANTED
                            if (granted) {
                                result.success("granted")
                            } else {
                                nearbyDevicesPermissionResult = result
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.NEARBY_WIFI_DEVICES),
                                    NEARBY_DEVICES_REQUEST_CODE
                                )
                            }
                        } else {
                            result.success("granted")
                        }
                    }
                    "checkLocalNetwork" -> result.success("granted")
                    "requestLocalNetwork" -> result.success("granted")
                    else -> result.notImplemented()
                }
            }

        shareIntentChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sanketa/share_intent")
        shareIntentChannel!!.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialSharedUrl" -> {
                    result.success(getSharedUrl(intent))
                }
                else -> result.notImplemented()
            }
        }

        widgetChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sanketa/widget")
        widgetChannel!!.setMethodCallHandler { call, result ->
            when (call.method) {
                "getWidgetCommand" -> {
                    val cmd = pendingWidgetCommand
                    pendingWidgetCommand = null
                    result.success(cmd)
                }
                else -> result.notImplemented()
            }
        }
        pendingWidgetCommand = intent?.getStringExtra("widget_command")

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sanketa/screen_mirror")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> {
                        mirrorPermissionResult = result
                        val pm = getSystemService(MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
                        startActivityForResult(pm.createScreenCaptureIntent(), MIRROR_REQUEST_CODE)
                    }
                    "startMirror" -> {
                        val width = call.argument<Int>("width") ?: 720
                        val height = call.argument<Int>("height") ?: 1280
                        val dpi = call.argument<Int>("dpi") ?: 1
                        val mode = call.argument<String>("mode") ?: "hls"
                        val segmentDir = call.argument<String>("segmentDir")
                            ?: "${cacheDir.absolutePath}/screen_mirror"
                        val projResultCode = pendingProjectionResultCode
                        val projData = pendingProjectionData

                        if (projResultCode == null || projData == null) {
                            result.error("missing_permission", "Call requestPermission first", null)
                            return@setMethodCallHandler
                        }

                        ScreenMirrorService.start(
                            this, projResultCode, projData, width, height, dpi, segmentDir, mode
                        )

                        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                            val wsPort = ScreenMirrorService.lastWsPort
                            android.util.Log.i("SanketaMirror", "Returning to Flutter: segmentDir=$segmentDir wsPort=$wsPort mode=$mode")
                            result.success(mapOf(
                                "segmentDir" to segmentDir,
                                "wsPort" to if (wsPort > 0) wsPort else null,
                            ))
                        }, 500)
                    }
                    "openMiracast" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_CAST_SETTINGS))
                            result.success(true)
                        } catch (e: Exception) {
                            try {
                                startActivity(Intent(Settings.ACTION_WIFI_SETTINGS))
                                result.success(true)
                            } catch (_: Exception) {
                                result.success(false)
                            }
                        }
                    }
                    "discoverDisplays" -> {
                        val router = getSystemService(Context.MEDIA_ROUTER_SERVICE) as? MediaRouter
                        if (router == null) {
                            result.success(emptyList<Map<String, Any?>>())
                            return@setMethodCallHandler
                        }
                        val routes = mutableListOf<Map<String, Any?>>()
                        val count = router.routeCount
                        for (i in 0 until count) {
                            val route = router.getRouteAt(i)
                            if (route == router.defaultRoute) continue
                            val types = route.supportedTypes
                            val isLiveVideo = (types and MediaRouter.ROUTE_TYPE_LIVE_VIDEO) != 0
                            val isLiveAudio = (types and MediaRouter.ROUTE_TYPE_LIVE_AUDIO) != 0
                            val isRemote = (types and MediaRouter.ROUTE_TYPE_USER) != 0
                            if (!isLiveVideo && !isRemote) continue
                            routes.add(mapOf(
                                "name" to (route.name?.toString() ?: "Unknown Display"),
                                "description" to (route.description?.toString()),
                                "isLiveVideo" to isLiveVideo,
                                "isLiveAudio" to isLiveAudio,
                                "isEnabled" to route.isEnabled,
                                "isConnecting" to route.isConnecting,
                                "isSelected" to (router.getSelectedRoute(MediaRouter.ROUTE_TYPE_LIVE_VIDEO) == route),
                                "volume" to route.volume,
                                "maxVolume" to route.volumeMax,
                            ))
                        }
                        result.success(routes)
                    }
                    "stopMirror" -> {
                        ScreenMirrorService.stop(this)
                        pendingProjectionResultCode = null
                        pendingProjectionData = null
                        result.success(null)
                    }
                    "isActive" -> {
                        result.success(false)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun transmitIr(
        frequencyHz: Int?,
        pattern: List<Int>?,
        result: MethodChannel.Result,
    ) {
        val manager = consumerIrManager
        if (manager?.hasIrEmitter() != true) {
            result.error("ir_unavailable", "This device has no IR emitter", null)
            return
        }
        if (frequencyHz == null || frequencyHz <= 0 || pattern.isNullOrEmpty() || pattern.any { it <= 0 }) {
            result.error("invalid_ir_signal", "Frequency and pattern must contain positive values", null)
            return
        }

        try {
            manager.transmit(frequencyHz, pattern.toIntArray())
            result.success(null)
        } catch (error: SecurityException) {
            result.error("ir_permission_denied", error.message, null)
        } catch (error: IllegalArgumentException) {
            result.error("invalid_ir_signal", error.message, null)
        } catch (error: RuntimeException) {
            result.error("ir_transmit_failed", error.message, null)
        }
    }

    private fun acquireMulticastLock() {
        if (multicastLock?.isHeld == true) return
        val wifi = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
        multicastLock = wifi.createMulticastLock("sanketa_discovery").apply {
            setReferenceCounted(false)
            acquire()
        }
    }

    private fun releaseMulticastLock() {
        multicastLock?.let {
            if (it.isHeld) it.release()
        }
        multicastLock = null
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == MIRROR_REQUEST_CODE) {
            val pending = mirrorPermissionResult
            mirrorPermissionResult = null
            if (resultCode == Activity.RESULT_OK && data != null) {
                pendingProjectionResultCode = resultCode
                pendingProjectionData = data
                pending?.success(mapOf(
                    "resultCode" to resultCode,
                    "dataUri" to "stored",
                ))
            } else {
                pending?.error("permission_denied", "User denied screen capture", null)
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == NEARBY_DEVICES_REQUEST_CODE) {
            val pending = nearbyDevicesPermissionResult
            nearbyDevicesPermissionResult = null
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pending?.success(if (granted) "granted" else "denied")
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val widgetCmd = intent.getStringExtra("widget_command")
        if (widgetCmd != null) {
            pendingWidgetCommand = widgetCmd
            widgetChannel?.invokeMethod("onWidgetCommand", widgetCmd)
            return
        }
        val url = getSharedUrl(intent)
        if (url != null) {
            shareIntentChannel?.invokeMethod("onSharedUrl", url)
        }
    }

    private fun getSharedUrl(intent: Intent?): String? {
        if (intent == null) return null
        if (intent.action == Intent.ACTION_SEND && intent.type == "text/plain") {
            return intent.getStringExtra(Intent.EXTRA_TEXT)
        }
        if (intent.action == Intent.ACTION_VIEW) {
            return intent.data?.toString()
        }
        return null
    }

    override fun onDestroy() {
        releaseMulticastLock()
        super.onDestroy()
    }
}
