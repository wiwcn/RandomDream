#include "clip_tokenizer.hpp"

#include <algorithm>
#include <cctype>
#include <cstdlib>
#include <fstream>
#include <sstream>
#include <unordered_map>

namespace diffusion {

namespace {

// UTF-8 encode a unicode code point.
std::string utf8Encode(unsigned cp) {
    std::string out;
    if (cp < 0x80) {
        out += (char)cp;
    } else if (cp < 0x800) {
        out += (char)(0xC0 | (cp >> 6));
        out += (char)(0x80 | (cp & 0x3F));
    } else if (cp < 0x10000) {
        out += (char)(0xE0 | (cp >> 12));
        out += (char)(0x80 | ((cp >> 6) & 0x3F));
        out += (char)(0x80 | (cp & 0x3F));
    } else {
        out += (char)(0xF0 | (cp >> 18));
        out += (char)(0x80 | ((cp >> 12) & 0x3F));
        out += (char)(0x80 | ((cp >> 6) & 0x3F));
        out += (char)(0x80 | (cp & 0x3F));
    }
    return out;
}

// OpenAI CLIP bytes_to_unicode: maps each of the 256 byte values to a
// printable unicode character so BPE tokens can be represented as text.
std::vector<std::string> bytesToUnicode() {
    std::vector<int> bs;
    for (int b = (int)'!'; b <= (int)'~'; ++b) bs.push_back(b);
    for (int b = 0xA1; b <= 0xAC; ++b) bs.push_back(b);
    for (int b = 0xAE; b <= 0xFF; ++b) bs.push_back(b);
    std::vector<bool> inBs(256, false);
    for (int b : bs) inBs[b] = true;
    const int printableCount = (int)bs.size();
    for (int b = 0; b < 256; ++b) {
        if (!inBs[b]) bs.push_back(b);
    }
    std::vector<std::string> table(256);
    for (int i = 0; i < (int)bs.size(); ++i) {
        int cp = i < printableCount ? bs[i] : 256 + (i - printableCount);
        table[bs[i]] = utf8Encode(cp);
    }
    return table;
}

// Flat {"token": id, ...} parser for CLIP vocab.json.
bool parseFlatVocab(const std::string& path,
                    std::unordered_map<std::string, int>& out) {
    std::ifstream in(path.c_str());
    if (!in.good()) return false;
    std::string s((std::istreambuf_iterator<char>(in)),
                  std::istreambuf_iterator<char>());
    size_t i = 0;
    auto skipWs = [&]() {
        while (i < s.size() && std::isspace((unsigned char)s[i])) ++i;
    };
    auto parseString = [&](std::string& v) -> bool {
        skipWs();
        if (i >= s.size() || s[i] != '"') return false;
        ++i;
        v.clear();
        while (i < s.size() && s[i] != '"') {
            if (s[i] == '\\' && i + 1 < s.size()) {
                ++i;
                char c = s[i];
                switch (c) {
                    case 'n': v += '\n'; break;
                    case 't': v += '\t'; break;
                    case 'r': v += '\r'; break;
                    case '"': v += '"'; break;
                    case '\\': v += '\\'; break;
                    case 'u': {
                        if (i + 4 < s.size()) {
                            unsigned cp = 0;
                            for (int k = 0; k < 4; ++k) {
                                char h = s[++i];
                                cp <<= 4;
                                if (h >= '0' && h <= '9') cp |= (h - '0');
                                else if (h >= 'a' && h <= 'f') cp |= (h - 'a' + 10);
                                else if (h >= 'A' && h <= 'F') cp |= (h - 'A' + 10);
                            }
                            v += utf8Encode(cp);
                        }
                        break;
                    }
                    default: v += c; break;
                }
            } else {
                v += s[i];
            }
            ++i;
        }
        if (i >= s.size()) return false;
        ++i;
        return true;
    };
    skipWs();
    if (i >= s.size() || s[i] != '{') return false;
    ++i;
    while (i < s.size()) {
        skipWs();
        if (i >= s.size() || s[i] == '}') break;
        std::string key;
        if (!parseString(key)) return false;
        skipWs();
        if (i >= s.size() || s[i] != ':') return false;
        ++i;
        skipWs();
        char* end = nullptr;
        long id = std::strtol(s.c_str() + i, &end, 10);
        if (end == s.c_str() + i) return false;
        i = (size_t)(end - s.c_str());
        out[key] = (int)id;
        skipWs();
        if (i < s.size() && s[i] == ',') ++i;
    }
    return !out.empty();
}

// Approximate CLIP's regex tokenizer: group letters, digits, punctuation,
// and attach a single leading space as the "Ġ" prefix. This covers normal
// English prompts well, which is what SD 1.5 is trained on.
std::vector<std::string> splitWords(const std::string& text) {
    std::vector<std::string> out;
    std::string buf;
    bool pendingSpace = false;
    auto kind = [](unsigned char c) -> int {
        if (std::isalpha(c)) return 1;
        if (std::isdigit(c)) return 2;
        return 3;  // punctuation / symbol
    };
    auto flush = [&]() {
        if (!buf.empty()) {
            if (pendingSpace) { buf.insert(buf.begin(), ' '); pendingSpace = false; }
            out.push_back(buf);
            buf.clear();
        }
    };
    for (size_t i = 0; i < text.size();) {
        unsigned char c = (unsigned char)text[i];
        if (std::isspace(c)) {
            flush();
            pendingSpace = true;
            ++i;
        } else if (c < 0x80) {
            int k = kind(c);
            if (!buf.empty() && kind((unsigned char)buf[0]) != k) flush();
            buf += (char)std::tolower(c);
            ++i;
        } else {
            // Keep UTF-8 multibyte sequences intact.
            size_t len = 1;
            if ((c & 0xF8) == 0xF0) len = 4;
            else if ((c & 0xF0) == 0xE0) len = 3;
            else if ((c & 0xE0) == 0xC0) len = 2;
            if (i + len > text.size()) len = 1;
            buf.append(text, i, len);
            i += len;
        }
    }
    flush();
    return out;
}

}  // namespace

ClipTokenizer::ClipTokenizer(const std::string& vocabPath,
                             const std::string& mergesPath,
                             int bosId, int eosId)
    : mBosId(bosId), mEosId(eosId) {
    if (!parseFlatVocab(vocabPath, mVocab)) return;
    std::ifstream in(mergesPath.c_str());
    if (!in.good()) return;
    std::string line;
    bool first = true;
    while (std::getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (first) { first = false; continue; }  // version header
        if (line.empty()) continue;
        std::istringstream ss(line);
        std::string a, b;
        if (ss >> a >> b) mMerges.emplace_back(a, b);
    }
    mValid = !mVocab.empty();
}

std::vector<int> ClipTokenizer::bpe(const std::string& word) const {
    static const std::vector<std::string> byteTable = bytesToUnicode();

    // Map each raw byte of the word to its printable unicode char.
    std::vector<std::string> parts;
    for (unsigned char b : word) {
        parts.push_back(byteTable[b]);
    }
    if (parts.empty()) return {};

    // Build a rank lookup for O(1) merge selection.
    std::unordered_map<std::string, int> rank;
    rank.reserve(mMerges.size());
    for (size_t r = 0; r < mMerges.size(); ++r) {
        rank[mMerges[r].first + "\x01" + mMerges[r].second] = (int)r;
    }

    while (parts.size() > 1) {
        int best = -1;
        size_t bestIdx = 0;
        for (size_t i = 0; i + 1 < parts.size(); ++i) {
            auto it = rank.find(parts[i] + "\x01" + parts[i + 1]);
            if (it != rank.end() && (best < 0 || it->second < best)) {
                best = it->second;
                bestIdx = i;
            }
        }
        if (best < 0) break;
        std::vector<std::string> next;
        next.reserve(parts.size() - 1);
        for (size_t i = 0; i < parts.size(); ++i) {
            if (i == bestIdx) {
                next.push_back(parts[i] + parts[i + 1]);
                ++i;
            } else {
                next.push_back(parts[i]);
            }
        }
        parts.swap(next);
    }

    std::vector<int> ids;
    ids.reserve(parts.size());
    for (const auto& p : parts) {
        auto it = mVocab.find(p);
        if (it != mVocab.end()) ids.push_back(it->second);
    }
    return ids;
}

std::vector<int> ClipTokenizer::encode(const std::string& text,
                                       int maxLen) const {
    if (!mValid || maxLen < 2) return std::vector<int>((size_t)maxLen * 2, 0);

    std::vector<int> cond;
    cond.push_back(mBosId);
    cond.push_back(mEosId);

    std::vector<int> tokens;
    tokens.push_back(mBosId);
    for (const auto& w : splitWords(text)) {
        auto ids = bpe(w);
        tokens.insert(tokens.end(), ids.begin(), ids.end());
    }
    tokens.push_back(mEosId);

    std::vector<int> result((size_t)maxLen * 2, 0);
    for (int i = 0; i < maxLen; ++i) {
        if (i < (int)cond.size()) result[i] = cond[i];
        if (i < (int)tokens.size()) result[maxLen + i] = tokens[i];
    }
    return result;
}

}  // namespace diffusion
