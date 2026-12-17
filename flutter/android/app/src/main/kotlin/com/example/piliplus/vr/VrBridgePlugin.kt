package com.example.piliplus.vr

import android.app.Activity
import android.content.Intent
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

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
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
