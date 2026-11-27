#include "mnn_adapter.h"

#include <fcntl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>

#include <algorithm>
#include <chrono>
#include <cstring>
#include <sstream>

#ifdef RANDOMDREAM_ENABLE_MNN
#include <MNN/Interpreter.hpp>
#include <MNN/Tensor.hpp>
#endif

#ifdef RANDOMDREAM_ENABLE_SDCPP
extern "C" int sdcpp_generate(const char* request_json, char* out_path, int out_size);
#endif

namespace randomdream {

namespace {
std::atomic<bool> g_cancelled{false};
}

MappedModel::MappedModel() : fd_(-1), data_(nullptr), size_(0) {}

MappedModel::~MappedModel() {
  if (data_ != nullptr && size_ > 0) {
    munmap(data_, size_);
  }
  if (fd_ >= 0) {
    close(fd_);
  }
}

bool MappedModel::open(const std::string& path) {
  fd_ = ::open(path.c_str(), O_RDONLY);
  if (fd_ < 0) return false;
  struct stat st {};
  if (fstat(fd_, &st) != 0 || st.st_size <= 0) return false;
  size_ = static_cast<size_t>(st.st_size);
  void* mapped = mmap(nullptr, size_, PROT_READ, MAP_PRIVATE, fd_, 0);
  if (mapped == MAP_FAILED) {
    size_ = 0;
    return false;
  }
  data_ = mapped;
  return true;
}

bool hasQnn() {
#ifdef RANDOMDREAM_ENABLE_QNN
  // QNN is only bundled on builds linked against the Qualcomm AI Engine SDK.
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

#ifdef RANDOMDREAM_ENABLE_SDCPP
  // The diffusion pipeline itself lives in stable-diffusion.cpp (or an
  // equivalent engine). RandomDream owns scheduling, context injection and
  // the wallpaper surface, not the math kernel.
  std::ostringstream request;
  request << "{\"prompt\":\"" << options.prompt
          << "\",\"negative\":\"" << options.negativePrompt
          << "\",\"seed\":" << options.seed
          << ",\"width\":" << options.width
          << ",\"height\":" << options.height
          << ",\"steps\":" << options.steps
          << ",\"backend\":\"" << options.backend << "\"}";
  char pathBuffer[1024] = {0};
  const int rc = sdcpp_generate(request.str().c_str(), pathBuffer, sizeof(pathBuffer));
  if (rc != 0 || pathBuffer[0] == '\0') {
    output.error = "Diffusion pipeline returned code " + std::to_string(rc);
    return output;
  }
  output.filePath = pathBuffer;
  return output;
#else
  (void)options;
  output.error =
      "No diffusion pipeline is linked. Build with -PenableNativeInference=true "
      "and provide MNN/QNN or stable-diffusion.cpp libraries, or use the demo renderer.";
  return output;
#endif
}

}  // namespace randomdream
