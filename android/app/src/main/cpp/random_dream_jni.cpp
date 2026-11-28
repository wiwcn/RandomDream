#include <jni.h>

#include <cstdlib>
#include <string>

#include "mnn_adapter.h"

namespace {

std::string jsonString(const std::string& json, const char* key) {
  const std::string needle = std::string("\"") + key + "\"";
  const size_t keyPos = json.find(needle);
  if (keyPos == std::string::npos) return std::string();
  const size_t colon = json.find(':', keyPos + needle.size());
  if (colon == std::string::npos) return std::string();
  const size_t begin = json.find('"', colon + 1);
  if (begin == std::string::npos) return std::string();
  size_t end = begin + 1;
  while (end < json.size()) {
    if (json[end] == '"' && json[end - 1] != '\\') break;
    ++end;
  }
  if (end >= json.size()) return std::string();
  return json.substr(begin + 1, end - begin - 1);
}

int jsonInt(const std::string& json, const char* key, int fallback) {
  const std::string needle = std::string("\"") + key + "\"";
  const size_t keyPos = json.find(needle);
  if (keyPos == std::string::npos) return fallback;
  const size_t colon = json.find(':', keyPos + needle.size());
  if (colon == std::string::npos) return fallback;
  const char* begin = json.c_str() + colon + 1;
  char* end = nullptr;
  const long value = std::strtol(begin, &end, 10);
  if (end == begin) return fallback;
  return static_cast<int>(value);
}

void throwIllegalState(JNIEnv* env, const std::string& message) {
  jclass clazz = env->FindClass("java/lang/IllegalStateException");
  if (clazz != nullptr) {
    env->ThrowNew(clazz, message.c_str());
  }
}

}  // namespace

extern "C" {

JNIEXPORT jboolean JNICALL
Java_com_randomdream_random_1dream_InferenceBridge_nativeIsAvailable(
    JNIEnv*, jclass) {
  return randomdream::hasMnn() || randomdream::hasQnn() ? JNI_TRUE : JNI_FALSE;
}

JNIEXPORT jboolean JNICALL
Java_com_randomdream_random_1dream_InferenceBridge_nativeHasQnn(
    JNIEnv*, jclass) {
  return randomdream::hasQnn() ? JNI_TRUE : JNI_FALSE;
}

JNIEXPORT jboolean JNICALL
Java_com_randomdream_random_1dream_InferenceBridge_nativeHasMnn(
    JNIEnv*, jclass) {
  return randomdream::hasMnn() ? JNI_TRUE : JNI_FALSE;
}

JNIEXPORT jstring JNICALL
Java_com_randomdream_random_1dream_InferenceBridge_nativeGenerate(
    JNIEnv* env, jclass, jstring requestJson) {
  if (requestJson == nullptr) {
    throwIllegalState(env, "Empty inference request");
    return nullptr;
  }
  const char* chars = env->GetStringUTFChars(requestJson, nullptr);
  const std::string request(chars);
  env->ReleaseStringUTFChars(requestJson, chars);

  randomdream::GenerationOptions options;
  options.prompt = jsonString(request, "prompt");
  options.negativePrompt = jsonString(request, "negativePrompt");
  options.backend = jsonString(request, "backend");
  options.outputDirectory = jsonString(request, "outputDirectory");
  options.modelPath = jsonString(request, "modelPath");
  options.modelsRoot = jsonString(request, "modelsRoot");
  options.seed = jsonInt(request, "seed", 0);
  options.width = jsonInt(request, "width", 512);
  options.height = jsonInt(request, "height", 512);
  options.steps = jsonInt(request, "steps", 20);
  options.threads = jsonInt(request, "threads", 4);

  const randomdream::GenerationOutput output = randomdream::generate(options);
  if (!output.error.empty()) {
    throwIllegalState(env, output.error);
    return nullptr;
  }
  return env->NewStringUTF(output.filePath.c_str());
}

JNIEXPORT void JNICALL
Java_com_randomdream_random_1dream_InferenceBridge_nativeCancel(
    JNIEnv*, jclass) {
  randomdream::cancelGeneration();
}

}  // extern "C"
