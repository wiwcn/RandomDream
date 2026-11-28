#include <map>
#include <vector>
#include <MNN/Interpreter.hpp>
#include <MNN/expr/Expr.hpp>
#include <MNN/expr/MathOp.hpp>
#include <MNN/expr/NeuralNetWorkOp.hpp>
#include <MNN/expr/Module.hpp>

using namespace MNN;
using namespace MNN::Express;

namespace diffusion {

class Pipeline {
public:
    // backend: MNN_FORWARD_CPU (0) / MNN_FORWARD_OPENCL (3) / MNN_FORWARD_VULKAN (7)
    Pipeline(std::string modelPath, int backend = 0, int threadCount = 4);
    ~Pipeline() = default;
    // width/height are output pixels (aligned to multiples of 8 internally).
    // seed < 0 uses a random seed; progress is in [0, 100].
    bool run(const std::string& sentence, const std::string& img_name,
             int width = 512, int height = 512,
             int seed = -1, void (*onProgress)(int) = nullptr);
private:
    bool load_modules(std::string modelPath);
    VARP step_plms(VARP sample, VARP model_output, int index);
    VARP text_encoder(const std::vector<int>& ids);
    VARP unet(VARP text_embeddings, int height, int width,
              int seed = -1, void (*onProgress)(int) = nullptr);
    VARP vae_decoder(VARP latent);
private:
    std::shared_ptr<Executor::RuntimeManager> runtime_manager_;
    std::vector<std::shared_ptr<Module>> mModules;

    std::string mModelPath;
    int mBackend;
    int mThreadCount;
    // step_plms
    std::vector<int> mTimeSteps;
    std::vector<float> mAlphas;
    std::vector<VARP> mEts;
    VARP mSample;
};

}
