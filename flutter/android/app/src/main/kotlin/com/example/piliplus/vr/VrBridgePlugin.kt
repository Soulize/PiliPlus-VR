package com.example.piliplus.vr

import android.app.Activity
import android.content.Intent
import android.content.ComponentName
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

class VrBridgePlugin(private val activity: Activity) : MethodChannel.MethodCallHandler, PluginRegistry.ActivityResultListener {

    private var pendingResult: MethodChannel.Result? = null

    companion object {
        private const val CHANNEL_NAME = "com.example.piliplus/vr_bridge"
        private const val REQUEST_CODE_VR = 9182

        fun isQuestDevice(): Boolean = Build.MANUFACTURER.contains("Oculus", ignoreCase = true) ||
            Build.BRAND.contains("oculus", ignoreCase = true) || Build.MODEL.contains("Quest", ignoreCase = true)

        fun registerWith(flutterEngine: FlutterEngine, activity: Activity) {
            val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            val plugin = VrBridgePlugin(activity)
            channel.setMethodCallHandler(plugin)
        }
    }

    private val settings by lazy {
        activity.getSharedPreferences("pili_vr", Activity.MODE_PRIVATE)
    }

    private fun launcher(name: String) =
        ComponentName(activity, "com.example.piliplus.$name")

    private val launchers = listOf(
        "TabletLauncher", "PhoneLauncher", "TabletMediumLauncher",
        "TabletSmallLauncher", "PhoneMediumLauncher", "PhoneSmallLauncher"
    )

    private fun selectLauncher(index: Int) {
        val selected = launchers[index]
        val manager = activity.packageManager
        val flags = PackageManager.DONT_KILL_APP
        val on = PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        val off = PackageManager.COMPONENT_ENABLED_STATE_DISABLED
        if (Build.VERSION.SDK_INT >= 33) {
            manager.setComponentEnabledSettings(launchers.map { name ->
                PackageManager.ComponentEnabledSetting(launcher(name), if (name == selected) on else off, flags)
            })
        } else {
            manager.setComponentEnabledSetting(launcher(selected), on, flags)
            for (name in launchers) {
                if (name != selected) manager.setComponentEnabledSetting(launcher(name), off, flags)
            }
        }
    }

    private fun readSettings(): Map<String, Any?> {
        val values = mutableMapOf<String, Any?>()
        values.putAll(settings.all)
        values["launch_mode"] = launchers.indexOfFirst {
            activity.packageManager.getComponentEnabledSetting(launcher(it)) == PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        }.coerceAtLeast(0)
        if (!settings.contains("limit_4k")) {
            values["limit_4k"] = java.io.File(activity.filesDir, "vr_limit_4k").exists() ||
                (VrState.readHiveBool(activity, "vrLimit4k")
                    ?: activity.getSharedPreferences("vr_player_prefs", Activity.MODE_PRIVATE)
                        .getBoolean("limit_4k", false))
        }
        return values
    }

    private fun saveSetting(key: String, value: Any) {
        val edit = settings.edit()
        when (key) {
            "launch_mode" -> return selectLauncher(value as Int)
            "control_scale_pct" -> edit.putInt(key, (value as Int).coerceIn(70, 140))
            "control_distance_cm" -> edit.putInt(key, (value as Int).coerceIn(90, 220))
            "settings_scale_pct" -> edit.putInt(key, (value as Int).coerceIn(70, 180))
            "control_pitch_deg" -> edit.putInt(key, (value as Int).coerceIn(-30, 15))
            "shift_right_cm", "shift_up_cm" -> edit.putInt(key, (value as Int).coerceIn(-200, 200))
            "auto_enter_vr" -> return VrState.setAutoEnter(activity, value as Boolean)
            "intro_curtain", "limit_4k", "default_passthrough", "danmaku_enabled",
            "subtitle_enabled", "fixed_danmaku_enabled", "danmaku_vout", "sbs_uncompressed",
            "ai_depth_enabled", "show_depth_map" -> edit.putBoolean(key, value as Boolean)
            "screen_fov", "screen_dist" -> {
                edit.putFloat(key, (value as Number).toFloat())
                edit.putInt("prefs_version", 4)
            }
            "projection_idx", "stereo_arrangement", "stereo_mode", "synth_3d_level",
            "depth_rate", "pitch_idx", "screen_curve_idx", "danmaku_dist_idx",
            "danmaku_span_idx", "danmaku_density_idx", "danmaku_size_idx",
            "subtitle_size_idx", "sub_prot_idx", "ai_edge_enhance_idx" ->
                edit.putInt(key, value as Int)
            else -> throw IllegalArgumentException("Unknown VR setting: $key")
        }
        edit.apply()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getVrSettings" -> result.success(readSettings())
            "restoreVrPlaybackDefaults" -> {
                val edit = settings.edit()
                for (key in listOf("intro_curtain", "default_passthrough", "stereo_mode",
                    "synth_3d_level", "sub_prot_idx", "ai_depth_enabled", "depth_rate",
                    "ai_edge_enhance_idx")) {
                    edit.remove(key)
                }
                edit.apply()
                VrState.setAutoEnter(activity, true)
                VrState.aiDepthEnabled = true
                result.success(readSettings())
            }
            "setVrSetting" -> {
                saveSetting(requireNotNull(call.argument<String>("key")),
                    requireNotNull(call.argument<Any>("value")))
                result.success(null)
            }
            "openVrPlayer" -> {
                if (isQuestDevice()) {
                    result.success(VrState.enterVR(activity))
                    return
                }
                val videoUrl = call.argument<String>("videoUrl")
                if (videoUrl.isNullOrEmpty()) {
                    result.error("INVALID_URL", "Video URL is required", null)
                    return
                }

                val audioUrl = call.argument<String>("audioUrl")
                val title = call.argument<String>("title") ?: "Bilibili VR"
                val positionMs = (call.argument<Number>("positionMs"))?.toLong() ?: 0L
                val vrMode = call.argument<String>("vrMode") ?: "cinema"

                val bvid = call.argument<String>("bvid") ?: ""
                val aid = (call.argument<Number>("aid"))?.toLong() ?: 0L
                val cid = (call.argument<Number>("cid"))?.toLong() ?: 0L
                val desc = call.argument<String>("desc") ?: ""
                val ownerName = call.argument<String>("ownerName") ?: ""
                val ownerFace = call.argument<String>("ownerFace") ?: ""
                val viewCount = call.argument<String>("viewCount") ?: ""
                val likeCount = call.argument<String>("likeCount") ?: ""
                val cookie = call.argument<String>("cookie") ?: ""

                val intent = Intent(activity, LegacyVrPlayerActivity::class.java).apply {
                    putExtra("video_url", videoUrl)
                    putExtra("audio_url", audioUrl)
                    putExtra("video_title", title)
                    putExtra("start_position", positionMs)
                    putExtra("vr_mode", vrMode)
                    putExtra("bvid", bvid)
                    putExtra("aid", aid)
                    putExtra("cid", cid)
                    putExtra("desc", desc)
                    putExtra("owner_name", ownerName)
                    putExtra("owner_face", ownerFace)
                    putExtra("view_count", viewCount)
                    putExtra("like_count", likeCount)
                    putExtra("cookie", cookie)
                }

                // VrPlayerActivity is singleTask with its own taskAffinity, so it starts in a
                // different task and Android would answer startActivityForResult with
                // RESULT_CANCELED straight away. Publish the session instead and let the Dart
                // side poll getVrSession until it ends.
                VrSession.begin(activity, bvid, positionMs)
                activity.startActivity(intent)
                result.success(true)
            }
            "routeVrOutput" -> {
                val handle = call.argument<String>("handle")?.toLongOrNull()
                val vr = VrState.vrActivity as? VrPlayerActivity
                result.success(handle != null && vr != null &&
                    vr.routeVrOutput(handle, call.argument<Boolean>("loading") == true))
            }
            "isVrPlaybackActive" -> result.success(VrState.vrActive || VrState.vrStarting)
            "getVrSession" -> {
                if (isQuestDevice()) {
                    val state = VrSession.read(activity).toMutableMap()
                    state["active"] = VrState.vrActive || VrState.vrStarting
                    val position = MpvBridge.getProp(VrState.mpvHandle, "time-pos")?.toDoubleOrNull()
                    if (position != null) state["lastPosition"] = (position * 1000).toLong()
                    result.success(state)
                } else result.success(VrSession.read(activity))
            }
            "isQuestDevice" -> {
                result.success(isQuestDevice())
            }
            else -> {
                result.notImplemented()
            }
        }
    }

    /**
     * Only fires if the VR activity ever shares the caller's task; kept because it is a free
     * extra path to record the exit position.
     */
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE_VR) return false
        val lastPos = data?.getLongExtra("last_position", 0L) ?: 0L
        val lastBvid = data?.getStringExtra("last_bvid") ?: ""
        if (lastPos > 0) {
            VrSession.update(activity, lastBvid, lastPos)
        }
        val map = HashMap<String, Any?>()
        map["lastPosition"] = lastPos
        map["lastBvid"] = lastBvid
        pendingResult?.success(map)
        pendingResult = null
        return true
    }
}
