package com.picacg.picacomic;

/** Controller snapshot supplied by the OpenXR render thread. */
public final class TouchInput {
    static { System.loadLibrary("p5m-vr"); }
    private static long session;
    private TouchInput() {}
    public static synchronized boolean attach(long handle) {
        session = handle;
        return handle != 0;
    }
    public static synchronized void detach() { session = 0; }
    public static synchronized boolean poll(float[] state) {
        return session != 0 && nativePoll(session, state);
    }
    private static native boolean nativePoll(long handle, float[] state);
}
