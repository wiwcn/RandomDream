#ifndef RANDOMDREAM_MNN_ADAPTER_H
#define RANDOMDREAM_MNN_ADAPTER_H

#include <atomic>
#include <cstddef>
#include <string>

namespace randomdream {

struct GenerationOptions {
  std::string prompt;
  std::string negativePrompt;
  std::string backend;   // qnn_npu | mnn_cpu | mnn_gpu
  std::string outputDirectory;
  std::string modelPath;    // explicit model dir (optional)
  std::string modelsRoot;   // root that holds installed packages
  int seed = 0;
  int width = 512;
  int height = 512;
  int steps = 20;
  int threads = 4;
};

struct GenerationOutput {
  std::string filePath;
  std::string error;
};

/// Memory-mapped model buffer. The mapping is kept alive for the whole
/// generation session so weights are never copied into the Java heap.
class MappedModel {
 public:
  MappedModel();
  ~MappedModel();
  bool open(const std::string& path);
  const void* data() const { return data_; }
  size_t size() const { return size_; }
  bool valid() const { return data_ != nullptr; }

  MappedModel(const MappedModel&) = delete;
  MappedModel& operator=(const MappedModel&) = delete;

 private:
  int fd_;
  void* data_;
  size_t size_;
};

bool isBackendAvailable(const std::string& backend);
bool hasQnn();
bool hasMnn();
void cancelGeneration();

/// Runs one generation. When no diffusion pipeline is linked, returns a
/// descriptive error instead of crashing so the Dart layer can fall back to
/// the demo renderer.
GenerationOutput generate(const GenerationOptions& options);

}  // namespace randomdream

#endif  // RANDOMDREAM_MNN_ADAPTER_H
