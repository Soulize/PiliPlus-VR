#include <jni.h>
#include <dlfcn.h>
#include <mutex>

namespace {
struct MpvApi {
    using Set = int (*)(void *, const char *, const char *);
    using Get = char *(*)(void *, const char *);
    using Command = int (*)(void *, const char *);
    using Free = void (*)(void *);
    Set set = nullptr;
    Get get = nullptr;
    Command command = nullptr;
    Free release = nullptr;
    void *library = nullptr;

    bool Load() {
        if (set && get && command && release) return true;
        if (!library) library = dlopen("libmpv.so", RTLD_NOW | RTLD_LOCAL);
        if (!library) return false;
        set = reinterpret_cast<Set>(dlsym(library, "mpv_set_property_string"));
        get = reinterpret_cast<Get>(dlsym(library, "mpv_get_property_string"));
        command = reinterpret_cast<Command>(dlsym(library, "mpv_command_string"));
        release = reinterpret_cast<Free>(dlsym(library, "mpv_free"));
        return set && get && command && release;
    }
};
MpvApi api;
std::mutex mutex;
bool Load() {
    std::lock_guard<std::mutex> lock(mutex);
    return api.Load();
}
struct Utf {
    JNIEnv *env;
    jstring string;
    const char *value;
    Utf(JNIEnv *env, jstring string) : env(env), string(string),
        value(string ? env->GetStringUTFChars(string, nullptr) : nullptr) {}
    ~Utf() { if (value) env->ReleaseStringUTFChars(string, value); }
};
}

#define BRIDGE(name) Java_com_example_piliplus_vr_MpvBridge_##name
extern "C" JNIEXPORT jboolean JNICALL BRIDGE(available)(JNIEnv *, jclass) {
    return Load();
}
extern "C" JNIEXPORT jint JNICALL BRIDGE(setProp)(JNIEnv *env, jclass, jlong handle, jstring key, jstring value) {
    Utf k(env, key), v(env, value);
    return handle && k.value && v.value && Load()
        ? api.set(reinterpret_cast<void *>(handle), k.value, v.value) : -1;
}
extern "C" JNIEXPORT jstring JNICALL BRIDGE(getProp)(JNIEnv *env, jclass, jlong handle, jstring key) {
    Utf k(env, key);
    if (!handle || !k.value || !Load()) return nullptr;
    char *value = api.get(reinterpret_cast<void *>(handle), k.value);
    if (!value) return nullptr;
    jstring result = env->NewStringUTF(value);
    api.release(value);
    return result;
}
extern "C" JNIEXPORT jint JNICALL BRIDGE(command)(JNIEnv *env, jclass, jlong handle, jstring command) {
    Utf c(env, command);
    return handle && c.value && Load() ? api.command(reinterpret_cast<void *>(handle), c.value) : -1;
}
extern "C" JNIEXPORT jlong JNICALL BRIDGE(newGlobalRef)(JNIEnv *env, jclass, jobject object) {
    return reinterpret_cast<jlong>(env->NewGlobalRef(object));
}
extern "C" JNIEXPORT void JNICALL BRIDGE(deleteGlobalRef)(JNIEnv *env, jclass, jlong ref) {
    if (ref) env->DeleteGlobalRef(reinterpret_cast<jobject>(ref));
}
