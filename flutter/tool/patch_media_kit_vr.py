"""Install the VR lifecycle hooks into the pinned media_kit_video Android plugin."""
import json
from pathlib import Path
from urllib.parse import unquote, urlparse

project = Path(__file__).resolve().parent.parent
config = project / ".dart_tool" / "package_config.json"
packages = json.loads(config.read_text(encoding="utf-8"))["packages"]
package = next(p for p in packages if p["name"] == "media_kit_video")
uri = urlparse(package["rootUri"])
root = Path(unquote(uri.path)) if uri.scheme == "file" else (config.parent / unquote(package["rootUri"])).resolve()
if not (root / "android").is_dir():
    raise RuntimeError(f"media_kit_video Android sources not found: {root}")
source = root / "android/src/main/java/com/alexmercerind/media_kit_video"
marker = "// PiliPlus OpenXR lifecycle hook"

def edit(filename, replacements):
    path = source / filename
    text = path.read_text(encoding="utf-8")
    if marker in text:
        return
    for old, new in replacements:
        if text.count(old) != 1:
            raise RuntimeError(f"Unexpected media_kit source in {filename}: {old}")
        text = text.replace(old, new)
    path.write_text(text, encoding="utf-8")

edit("VideoOutputManager.java", [
    ("    private final Object lock = new Object();", """    private final Object lock = new Object();

    // PiliPlus OpenXR lifecycle hook
    private static void vrHook(String method, Class<?>[] types, Object... args) {
        try {
            Class.forName("com.example.piliplus.vr.VrState").getMethod(method, types).invoke(null, args);
        } catch (ReflectiveOperationException e) {
            Log.w("media_kit", "VR lifecycle hook failed: " + method, e);
        }
    }"""),
    ("                videoOutputs.put(handle, videoOutput);", """                videoOutputs.put(handle, videoOutput);
                vrHook("onVideoOutput", new Class<?>[]{Object.class, long.class}, videoOutput, handle);"""),
    ("                Objects.requireNonNull(videoOutputs.get(handle)).dispose();", """                vrHook("onVideoDispose", new Class<?>[]{long.class}, handle);
                Objects.requireNonNull(videoOutputs.get(handle)).dispose();"""),
    ("                return Objects.requireNonNull(videoOutputs.get(handle)).createSurface();", """                long wid = Objects.requireNonNull(videoOutputs.get(handle)).createSurface();
                vrHook("onVideoSurfaceRequested", new Class<?>[]{});
                return wid;"""),
])
edit("MediaKitVideoPlugin.java", [
    ("        channel.setMethodCallHandler(null);", """        // PiliPlus OpenXR lifecycle hook
        try {
            Class.forName("com.example.piliplus.vr.VrState").getMethod("onEngineDetached").invoke(null);
        } catch (ReflectiveOperationException e) {
            android.util.Log.w("media_kit", "VR detach hook failed", e);
        }
        channel.setMethodCallHandler(null);"""),
])

# Keep Flutter's own surface sized for the return to 2D, but never rebind
# it behind the immersive player's back. The unload hook still detaches VO.
source = root / "lib/src/video_controller/android_video_controller"
edit("real.dart", [
    ("  /// --vo", """  // PiliPlus OpenXR lifecycle hook
  static const _vrBridge = MethodChannel('com.example.piliplus/vr_bridge');

  Future<bool> _vrOwnsOutput({bool loading = false}) async {
    try {
      return await _vrBridge.invokeMethod<bool>('routeVrOutput', {
        'handle': player.ctx.address.toString(),
        'loading': loading,
      }) ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  /// --vo"""),
    ("if (!androidAttachSurfaceAfterVideoParameters) {",
     "if (!androidAttachSurfaceAfterVideoParameters && !await _vrOwnsOutput(loading: true)) {"),
    ("""            player.setOption('android-surface-size', '${width}x$height');
            player.setOption('wid', _wid.toString());
            player.setOption('vo', 'gpu');""",
     """            if (!await _vrOwnsOutput()) {
              player.setOption('android-surface-size', '${width}x$height');
              player.setOption('wid', _wid.toString());
              player.setOption('vo', 'gpu');
            }"""),
])
