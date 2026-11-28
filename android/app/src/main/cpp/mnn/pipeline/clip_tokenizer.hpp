#ifndef RANDOMDREAM_CLIP_TOKENIZER_HPP
#define RANDOMDREAM_CLIP_TOKENIZER_HPP

#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

// CLIP BPE tokenizer that reads the exact files shipped in the in-app model
// package: vocab.json (token -> id) and merges.txt (BPE merge rules).
//
// The legacy MNN SD pipeline asks for a vocab.txt word list, which those model
// packages do not contain. This adapter bridges that gap so a downloaded
// `MNN/stable-diffusion-v1-5-mnn` package is usable unchanged.
namespace diffusion {

class ClipTokenizer {
public:
    ClipTokenizer(const std::string& vocabPath, const std::string& mergesPath,
                  int bosId = 49406, int eosId = 49407);

    bool valid() const { return mValid; }

    // Produces the [BOS, ...tokens, EOS, pad...] + unconditional half layout
    // expected by the MNN text_encoder (input shape {2, 512}).
    std::vector<int> encode(const std::string& text, int maxLen = 512) const;

private:
    std::vector<int> encodeUnconditional(int maxLen) const;
    std::vector<int> bpe(const std::string& word) const;

    std::unordered_map<std::string, int> mVocab;
    std::vector<std::pair<std::string, std::string>> mMerges;
    int mBosId;
    int mEosId;
    bool mValid = false;
};

}  // namespace diffusion

#endif  // RANDOMDREAM_CLIP_TOKENIZER_HPP
