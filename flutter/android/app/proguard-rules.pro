-keep class com.example.piliplus.AndroidHelper { public *; }
-keep class com.example.piliplus.AndroidHelper$ToDart { public *; }

# JNI and media_kit reflection hooks require stable classes and members.
-keep class io.github.gblandro.p5m.** { *; }
-keep class com.picacg.picacomic.TouchInput { *; }
-keep class com.example.piliplus.vr.** { *; }
-keepclassmembers class com.alexmercerind.media_kit_video.VideoOutput {
    public long wid;
    public long createSurface();
}
