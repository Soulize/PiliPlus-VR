package com.example.piliplus

import android.content.Intent
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.view.WindowManager.LayoutParams
import com.ryanheise.audioservice.AudioServiceActivity
import com.example.piliplus.vr.VrBridgePlugin
import com.example.piliplus.vr.VrState
import com.example.piliplus.vr.VrModeButton
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class PhoneActivity : MainActivity()

open class MainActivity : AudioServiceActivity() {
    private var vrBridgePlugin: VrBridgePlugin? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val plugin = VrBridgePlugin(this)
        vrBridgePlugin = plugin
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example.piliplus/vr_bridge")
        channel.setMethodCallHandler(plugin)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        vrBridgePlugin?.onActivityResult(requestCode, resultCode, data)
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        if (AndroidHelper.isFoldable) {
            AndroidHelper.ToDart.onConfigurationChanged?.run()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (VrBridgePlugin.isQuestDevice()) {
            VrState.main2DActivity = this
            window.decorView.post { VrModeButton.install(this) }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes.layoutInDisplayCutoutMode =
                LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
    }

    override fun onDestroy() {
        if (VrState.main2DActivity === this) VrState.main2DActivity = null
        super.onDestroy()
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        AndroidHelper.ToDart.onUserLeaveHint?.run()
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration?) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        AndroidHelper.isPipMode = isInPictureInPictureMode
    }
}
class TabletMediumActivity : MainActivity()
class TabletSmallActivity : MainActivity()
class PhoneMediumActivity : MainActivity()
class PhoneSmallActivity : MainActivity()
