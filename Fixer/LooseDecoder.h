// 寬鬆解碼器：把一串注音鍵轉成中文，允許缺聲調、缺韻母（只打聲母）。
//
// 每個音節可以是：
//   完整   su3 → ㄋㄧˇ
//   缺聲調 su  → ㄋㄧ?   （後面接空白時優先當一聲）
//   不完整 s   → ㄋ??    （只有 allowPartial 時，而且必須落在詞庫裡兩個字以上的詞）
// 所有切法和讀音一起用動態規劃比分數，取詞庫機率最高的結果。
#pragma once

#include <cstdint>
#include <optional>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>

namespace ZhuyinFix {

class LooseDecoder {
 public:
  struct Result {
    std::string text;
    int syllables = 0;
    int partials = 0;
    // 落在「兩個字以上的詞」裡的字數，用來判斷結果像不像真的中文
    int phraseSyllables = 0;
    // 平均每個字的詞庫分數（log 機率，越接近 0 越常用）
    double averageScore = 0;
  };

  bool loadData(const std::string& path);
  void loadUserPhrases(const std::string& path);

  // keys：注音鍵與單一空白（空白表示音節結束，傾向一聲）
  std::optional<Result> decode(const std::string& keys, bool allowPartial) const;

 private:
  struct Entry {
    std::string value;
    std::vector<std::string> bodies;  // 不含聲調的讀音
    std::vector<uint8_t> tones;       // 1–5
    double score;
  };
  struct Index {
    std::vector<Entry> entries;
    std::unordered_map<std::string, std::vector<uint32_t>> byBody;     // ㄋㄧ-ㄏㄠ
    std::unordered_map<std::string, std::vector<uint32_t>> byInitial;  // ㄋ-ㄏ（兩字以上）
    std::unordered_set<std::string> initialPrefixes;
    std::unordered_set<std::string> phrases;
    void add(Entry e);
    void clear() { *this = Index(); }
  };
  static bool ParseReading(const std::string& reading, Entry& e);

  Index base_, user_;
  std::unordered_set<std::string> validBodies_;
};

}  // namespace ZhuyinFix
