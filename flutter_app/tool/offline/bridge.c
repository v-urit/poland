#include <jni.h>
#include <android/asset_manager_jni.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <strings.h>
#include <zlib.h>
#include "tinyasr.h"

#define JNI(name) JNIEXPORT jbyteArray JNICALL Java_ir_mestra_app_OfflineReader_##name
typedef struct { tinyasr_models *model; tinyasr_session *session; } reader;

static unsigned char *unpack(AAssetManager *am, const char *path, size_t *len) {
    AAsset *asset = AAssetManager_open(am, path, AASSET_MODE_STREAMING);
    if (!asset) return NULL;
    unsigned char chunk[32768];
    const unsigned limit = 72u << 20;
    unsigned char *buf = malloc(limit);
    z_stream z = {0};
    int ok = 0;
    if (buf && inflateInit2(&z, 16 + MAX_WBITS) == Z_OK) {
        z.next_out = buf;
        z.avail_out = limit;
        while (z.avail_out) {
            int n = AAsset_read(asset, chunk, sizeof chunk);
            if (n <= 0) break;
            z.next_in = chunk;
            z.avail_in = n;
            int status = inflate(&z, Z_NO_FLUSH);
            if (status == Z_STREAM_END) { ok = 1; break; }
            if (status != Z_OK) break;
        }
        *len = z.total_out;
        inflateEnd(&z);
    }
    AAsset_close(asset);
    if (!ok) { free(buf); return NULL; }
    return buf;
}

JNIEXPORT jlong JNICALL Java_ir_mestra_app_OfflineReader_openReader(
        JNIEnv *env, jobject self, jobject assets, jstring pack, jstring tag) {
    AAssetManager *am = AAssetManager_fromJava(env, assets);
    const char *name = (*env)->GetStringUTFChars(env, pack, NULL);
    if (!name || !am) return 0;
    char path[80];
    snprintf(path, sizeof path, "tiny/%s.tzf.gz", name);
    (*env)->ReleaseStringUTFChars(env, pack, name);
    size_t n = 0, m = 0;
    unsigned char *model = unpack(am, path, &n);
    unsigned char *vad = unpack(am, "tiny/silero_vad.onnx.gz", &m);
    reader *r = calloc(1, sizeof(reader));
    char err[256];
    if (r && model && vad) r->model = tinyasr_load(model,n,vad,m,err,sizeof err);
    free(model);
    free(vad);
    if (!r || !r->model) { free(r); return 0; }
    const char *lang = (*env)->GetStringUTFChars(env, tag, NULL);
    if (lang) {
        for (uint32_t i=0; i<tinyasr_lang_count(r->model); i++) {
            const char *code = tinyasr_lang(r->model, i);
            if (code && strcasecmp(code, lang) == 0) {
                tinyasr_set_threads(r->model, 2);
                r->session = tinyasr_session_new(r->model, lang, lang, NULL, 4, 0);
                break;
            }
        }
        (*env)->ReleaseStringUTFChars(env, tag, lang);
    }
    if (!r->session) { tinyasr_free(r->model); free(r); return 0; }
    return (jlong)(intptr_t)r;
}

JNI(feed)(JNIEnv *env, jobject self, jlong handle, jshortArray input, jint n) {
    reader *r = (reader *)(intptr_t)handle;
    if (!r || n < 0 || n > 1600 || n > (*env)->GetArrayLength(env,input)) return NULL;
    jshort raw[1600];
    float pcm[1600];
    (*env)->GetShortArrayRegion(env,input,0,n,raw);
    for (int i=0; i<n; ++i) pcm[i] = raw[i] / 32768.0f;
    const char *json = n ? tinyasr_session_push(r->session,pcm,n) : tinyasr_session_finish(r->session);
    if (!json) return NULL;
    jsize bytes = (jsize)strlen(json);
    jbyteArray out = (*env)->NewByteArray(env,bytes);
    if (out) (*env)->SetByteArrayRegion(env,out,0,bytes,(const jbyte *)json);
    return out;
}

JNIEXPORT void JNICALL Java_ir_mestra_app_OfflineReader_closeReader(JNIEnv *env, jobject self, jlong handle) {
    reader *r = (reader *)(intptr_t)handle;
    if (!r) return;
    tinyasr_session_free(r->session);
    tinyasr_free(r->model);
    free(r);
}
