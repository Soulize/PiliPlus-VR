package io.github.gblandro.p5m;

import android.app.Activity;
import android.graphics.Bitmap;
import android.graphics.SurfaceTexture;
import android.view.Surface;

/** Java owner of the native OpenXR session. */
public final class XrBridge {
    static { System.loadLibrary("p5m-vr"); }

    private final Activity activity;
    private long handle;

    public XrBridge(Activity activity) { this.activity = activity; }
    public boolean create() {
        if (handle == 0) handle = nativeCreate(activity);
        return handle != 0;
    }
    public long getNativeHandle() { return handle; }
    public String getLastError() { return nativeLastError(handle); }
    public void destroy() {
        if (handle != 0) {
            nativeDestroy(handle);
            handle = 0;
        }
    }
    public int[] getRecommendedResolution() {
        long size = nativeRecommendedResolution(handle);
        return new int[] {(int)(size >>> 32), (int)size};
    }
    private native long nativeCreate(Activity activity);
    private native String nativeLastError(long ptr);
    private native void nativeDestroy(long ptr);
    private native long nativeRecommendedResolution(long ptr);

    public void setScreenParams(float radius, float angle, float yaw, float height, float curvature, float shiftRight, float shiftUp,
            float controlScale, float controlDistance, float controlPitch, float settingsScale) { nativeSetScreenParams(handle, radius, angle, yaw, height, curvature, shiftRight, shiftUp,
            controlScale, controlDistance, controlPitch, settingsScale); }
    private native void nativeSetScreenParams(long ptr, float radius, float angle, float yaw, float height, float curvature, float shiftRight, float shiftUp,
            float controlScale, float controlDistance, float controlPitch, float settingsScale);
    public void setAspectRatio(float aspect) { nativeSetAspectRatio(handle, aspect); }
    private native void nativeSetAspectRatio(long ptr, float aspect);
    public void setSubImageExtent(int w, int h) { nativeSetSubImageExtent(handle, w, h); }
    private native void nativeSetSubImageExtent(long ptr, int w, int h);
    public void setProjectionMode(int mode) { nativeSetProjectionMode(handle, mode); }
    private native void nativeSetProjectionMode(long ptr, int mode);
    public void setQuality(int sharpness, float amount, float opacity, float brightness, float contrast, float saturation, float videoBrightness, boolean extrapolation) { nativeSetQuality(handle, sharpness, amount, opacity, brightness, contrast, saturation, videoBrightness, extrapolation); }
    private native void nativeSetQuality(long ptr, int sharpness, float amount, float opacity, float brightness, float contrast, float saturation, float videoBrightness, boolean extrapolation);
    public void setLayerShape(int shape) { nativeSetLayerShape(handle, shape); }
    private native void nativeSetLayerShape(long ptr, int shape);
    public void setVideoLayerEnabled(boolean enabled) { nativeSetVideoLayerEnabled(handle, enabled); }
    private native void nativeSetVideoLayerEnabled(long ptr, boolean enabled);
    public void setRenderPath(int path, boolean pq) { nativeSetRenderPath(handle, path, pq); }
    private native void nativeSetRenderPath(long ptr, int path, boolean pq);
    public boolean attachSurfaceTexture(SurfaceTexture texture) { return nativeAttachSurfaceTexture(handle, texture); }
    private native boolean nativeAttachSurfaceTexture(long ptr, SurfaceTexture texture);
    public void setWideColor(boolean enabled) { nativeSetWideColor(handle, enabled); }
    private native void nativeSetWideColor(long ptr, boolean enabled);
    public void setVerticalFlip(boolean enabled) { nativeSetVerticalFlip(handle, enabled); }
    private native void nativeSetVerticalFlip(long ptr, boolean enabled);
    public void setStereoMode(int mode, boolean synthetic) { nativeSetStereoMode(handle, mode, synthetic); }
    private native void nativeSetStereoMode(long ptr, int mode, boolean synthetic);
    public void setStereoTuning(float strength, float convergence) { nativeSetStereoTuning(handle, strength, convergence); }
    private native void nativeSetStereoTuning(long ptr, float strength, float convergence);
    public void setScreenOffset(float pitch, float yaw) { nativeSetScreenOffset(handle, pitch, yaw); }
    private native void nativeSetScreenOffset(long ptr, float pitch, float yaw);
    public void getScreenOffset(float[] out) { nativeGetScreenOffset(handle, out); }
    private native void nativeGetScreenOffset(long ptr, float[] out);
    public void setAimDragSample(float yaw, float pitch, boolean grip) { nativeSetAimDragSample(handle, yaw, pitch, grip); }
    private native void nativeSetAimDragSample(long ptr, float yaw, float pitch, boolean grip);
    public void setSettingsBitmap(Bitmap bitmap) { nativeSetSettingsBitmap(handle, bitmap); }
    private native void nativeSetSettingsBitmap(long ptr, Bitmap bitmap);
    public void setSettingsVisible(boolean visible) { nativeSetSettingsVisible(handle, visible); }
    private native void nativeSetSettingsVisible(long ptr, boolean visible);
    public void setHudBitmap(Bitmap bitmap) { nativeSetHudBitmap(handle, bitmap); }
    private native void nativeSetHudBitmap(long ptr, Bitmap bitmap);
    public void setHudVisible(boolean visible) { nativeSetHudVisible(handle, visible); }
    private native void nativeSetHudVisible(long ptr, boolean visible);
    public void setOsdBitmap(Bitmap bitmap) { nativeSetOsdBitmap(handle, bitmap); }
    private native void nativeSetOsdBitmap(long ptr, Bitmap bitmap);
    public void setOsdVisible(boolean visible) { nativeSetOsdVisible(handle, visible); }
    private native void nativeSetOsdVisible(long ptr, boolean visible);
    public void setResolutionBadgeBitmap(Bitmap bitmap) { nativeSetResolutionBadgeBitmap(handle, bitmap); }
    private native void nativeSetResolutionBadgeBitmap(long ptr, Bitmap bitmap);
    public void setResolutionBadgeVisible(boolean visible) { nativeSetResolutionBadgeVisible(handle, visible); }
    private native void nativeSetResolutionBadgeVisible(long ptr, boolean visible);
    public void setDanmakuBitmap(Bitmap bitmap) { nativeSetDanmakuBitmap(handle, bitmap); }
    private native void nativeSetDanmakuBitmap(long ptr, Bitmap bitmap);
    public void setDanmakuVisible(boolean visible) { nativeSetDanmakuVisible(handle, visible); }
    private native void nativeSetDanmakuVisible(long ptr, boolean visible);
    public void setLoadingVisible(boolean visible) { nativeSetLoadingVisible(handle, visible); }
    private native void nativeSetLoadingVisible(long ptr, boolean visible);
    public void setLoadingReady(boolean ready) { nativeSetLoadingReady(handle, ready); }
    private native void nativeSetLoadingReady(long ptr, boolean ready);
    public boolean isLoadingVisible() { return nativeIsLoadingVisible(handle); }
    private native boolean nativeIsLoadingVisible(long ptr);
    public boolean hasRenderedFrame() { return nativeHasRenderedFrame(handle); }
    private native boolean nativeHasRenderedFrame(long ptr);
    public float selectDisplayRefreshRate(int fps) { return nativeSelectDisplayRefreshRate(handle, fps); }
    private native float nativeSelectDisplayRefreshRate(long ptr, int fps);
    public void setPassthrough(boolean enabled) { nativeSetPassthrough(handle, enabled); }
    private native void nativeSetPassthrough(long ptr, boolean enabled);
    public boolean isPassthroughSupported() { return nativeIsPassthroughSupported(handle); }
    private native boolean nativeIsPassthroughSupported(long ptr);
    public float[] readPerformance() { return nativeReadPerformance(handle); }
    private native float[] nativeReadPerformance(long ptr);
    public void recenter() { nativeRecenter(handle); }
    private native void nativeRecenter(long ptr);
    public void start() { nativeStart(handle); }
    private native void nativeStart(long ptr);
    public void stop() { nativeStop(handle); }
    private native void nativeStop(long ptr);
    public Surface createVideoSurface(int w, int h) { return nativeCreateVideoSurface(handle, w, h); }
    private native Surface nativeCreateVideoSurface(long ptr, int w, int h);
}
