#include "mnn_adapter.h"

#include <android/log.h>

#include <dirent.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>

#include <algorithm>
#include <chrono>
#include <cstring>
#include <exception>
#include <sstream>
#include <string>
#include <vector>

#include "pipeline.hpp"

#define RD_LOG(...) __android_log_print(ANDROID_LOG_INFO, "RandomDream", __VA_ARGS__)

namespace randomdream {

namespace {
std::atomic<bool> g_cancelled{false};

bool fileExists(const std::string& path) {
    struct stat st {};
    return ::stat(path.c_str(), &st) == 0 && st.st_size > 0;
}

bool directoryExists(const std::string& path) {
    struct stat st {};
    return ::stat(path.c_str(), &st) == 0 && S_ISDIR(st.st_mode);
}

bool looksLikeSd15Model(const std::string& dir) {
    // The MNN SD 1.5 package layout: text_encoder/unet/vae_decoder graphs.
    return fileExists(dir + "/text_encoder.mnn") &&
           fileExists(dir + "/unet.mnn") &&
           fileExists(dir + "/vae_decoder.mnn");
}

// Resolve the directory that actually contains the .mnn graphs. Downloaded
// packages land in models/<id>/general/, but a user may point at the package
// root or a nested folder. Prefer the requested path, then common children.
std::string resolveModelDir(const std::string& requested,
                            const std::string& modelsRoot) {
    std::vector<std::string> candidates;
    if (!requested.empty()) {
        candidates.push_back(requested);
        candidates.push_back(requested + "/general");
    }
    if (!modelsRoot.empty()) {
        candidates.push_back(modelsRoot);
        candidates.push_back(modelsRoot + "/general");
        // Walk one level down so any installed package is discoverable.
        DIR* dir = ::opendir(modelsRoot.c_str());
        if (dir != nullptr) {
            struct dirent* entry;
            while ((entry = ::readdir(dir)) != nullptr) {
                std::string name = entry->d_name;
                if (name == "." || name == "..") continue;
                candidates.push_back(modelsRoot + "/" + name);
                candidates.push_back(modelsRoot + "/" + name + "/general");
            }
            ::closedir(dir);
        }
    }
    for (const auto& c : candidates) {
        if (looksLikeSd15Model(c)) return c;
    }
    return std::string();
}

std::string jsonString(const std::string& json, const char* key) {
    const std::string needle = std::string("\"") + key + "\"";
    size_t p = json.find(needle);
    if (p == std::string::npos) return std::string();
    p = json.find(':', p + needle.size());
    if (p == std::string::npos) return std::string();
    size_t b = json.find('"', p + 1);
    if (b == std::string::npos) return std::string();
    size_t e = b + 1;
    while (e < json.size() && !(json[e] == '"' && json[e - 1] != '\\')) ++e;
    if (e >= json.size()) return std::string();
    return json.substr(b + 1, e - b - 1);
}

int jsonInt(const std::string& json, const char* key, int fallback) {
    const std::string needle = std::string("\"") + key + "\"";
    size_t p = json.find(needle);
    if (p == std::string::npos) return fallback;
    p = json.find(':', p + needle.size());
    if (p == std::string::npos) return fallback;
    char* end = nullptr;
    long v = std::strtol(json.c_str() + p + 1, &end, 10);
    return end == json.c_str() + p + 1 ? fallback : (int)v;
}

}  // namespace

MappedModel::MappedModel() : fd_(-1), data_(nullptr), size_(0) {}

MappedModel::~MappedModel() {
    if (data_ != nullptr && size_ > 0) ::munmap(data_, size_);
    if (fd_ >= 0) ::close(fd_);
}

bool MappedModel::open(const std::string& path) {
    fd_ = ::open(path.c_str(), O_RDONLY);
    if (fd_ < 0) return false;
    struct stat st {};
    if (::fstat(fd_, &st) != 0 || st.st_size <= 0) return false;
    size_ = (size_t)st.st_size;
    void* mapped = ::mmap(nullptr, size_, PROT_READ, MAP_PRIVATE, fd_, 0);
    if (mapped == MAP_FAILED) { size_ = 0; return false; }
    data_ = mapped;
    return true;
}

bool hasQnn() {
#ifdef RANDOMDREAM_ENABLE_QNN
    return true;
#else
    return false;
#endif
}

bool hasMnn() {
#ifdef RANDOMDREAM_ENABLE_MNN
    return true;
#else
    return false;
#endif
}

bool isBackendAvailable(const std::string& backend) {
    if (backend == "qnn_npu") return hasQnn();
    if (backend == "mnn_cpu" || backend == "mnn_gpu") return hasMnn();
    return false;
}

void cancelGeneration() { g_cancelled.store(true); }

GenerationOutput generate(const GenerationOptions& options) {
    g_cancelled.store(false);
    GenerationOutput output;

    if (options.outputDirectory.empty()) {
        output.error = "Output directory is empty";
        return output;
    }

#ifndef RANDOMDREAM_ENABLE_MNN
    output.error = "MNN backend is not compiled into this build";
    return output;
#else
    const std::string modelDir = resolveModelDir(options.modelPath, options.modelsRoot);
    RD_LOG("generate begin: backend=%s size=%dx%d seed=%d model=%s",
           options.backend.c_str(), options.width, options.height,
           options.seed, modelDir.c_str());
    if (modelDir.empty()) {
        output.error =
            "未找到 SD 1.5 MNN 模型。请先在模型页下载 'SD 1.5 · MNN' 模型包。";
        RD_LOG("generate failed: no model found under %s", options.modelsRoot.c_str());
        return output;
    }

    int backend = MNN_FORWARD_CPU;
    if (options.backend == "mnn_gpu") backend = MNN_FORWARD_OPENCL;
    else if (options.backend == "qnn_npu") backend = MNN_FORWARD_CPU;
    RD_LOG("resolved backend=%d (0=CPU 3=OpenCL)", backend);

    std::string outPath = options.outputDirectory;
    if (outPath.empty() || outPath.back() == '/') outPath += "rd.png";
    else outPath += "/rd.png";

    // Avoid collisions using the seed.
    outPath = options.outputDirectory + "/rd_" + std::to_string(options.seed) + ".png";

    try {
        diffusion::Pipeline pipeline(modelDir, backend, options.threads);
        const bool ok = pipeline.run(options.prompt, outPath,
                                     options.width, options.height,
                                     options.seed, nullptr);
        if (g_cancelled.load()) {
            output.error = "Generation cancelled";
            return output;
        }
        if (!ok || !fileExists(outPath)) {
            output.error = "MNN diffusion pipeline failed to produce an image";
            RD_LOG("generate failed: pipeline returned ok=%d file=%d",
                   ok ? 1 : 0, fileExists(outPath) ? 1 : 0);
            return output;
        }
        output.filePath = outPath;
        RD_LOG("generate done: %s", outPath.c_str());
    } catch (const std::exception& e) {
        output.error = std::string("Inference error: ") + e.what();
        RD_LOG("generate exception: %s", e.what());
    } catch (...) {
        output.error = "Unknown inference error";
        RD_LOG("generate unknown exception");
    }
    return output;
#endif
}

}  // namespace randomdream
