#include "ZhuyinFix.h"

#include <algorithm>
#include <array>
#include <cstring>
#include <memory>
#include <optional>
#include <unordered_set>
#include <vector>

#include "Mandarin.h"
#include "reading_grid.h"

namespace ZhuyinFix {

using Formosa::Mandarin::BopomofoKeyboardLayout;
using Formosa::Mandarin::BopomofoReadingBuffer;
using Formosa::Mandarin::BopomofoSyllable;

namespace {

const BopomofoKeyboardLayout* Layout() { return BopomofoKeyboardLayout::StandardLayout(); }

bool IsStretchChar(char c) {
  return (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == ',' || c == '.' || c == '/' ||
         c == ';' || c == '-' || c == ' ';
}

bool HasLetter(const std::string& w) {
  for (char c : w) {
    if (c >= 'a' && c <= 'z') return true;
  }
  return false;
}

// 0=無效 1=聲母 2=介音 3=韻母 4=聲調
int SlotOf(char k) {
  auto comps = Layout()->keyToComponents(k);
  if (comps.size() != 1) return 0;
  BopomofoSyllable s(comps[0]);
  if (s.hasConsonant()) return 1;
  if (s.hasMiddleVowel()) return 2;
  if (s.hasVowel()) return 3;
  if (s.hasToneMarker()) return 4;
  return 0;
}

struct Parsed {
  std::vector<std::string> readings;
  bool lastUsesSpaceAsTone = false;
};

// 把一個字拆成注音音節；tone1Allowed 表示最後一個沒有聲調的音節可以當一聲
std::optional<Parsed> ParseWord(McBopomofo::McBopomofoLM& lm, const std::string& w, bool tone1Allowed) {
  if (w.empty()) return std::nullopt;
  Parsed p;
  size_t i = 0, n = w.size();
  while (i < n) {
    BopomofoReadingBuffer buf(Layout());
    int lastSlot = 0;
    bool hasBody = false, hasTone = false;
    while (i < n) {
      int slot = SlotOf(w[i]);
      if (slot == 0) return std::nullopt;
      if (slot == 4) {
        if (!hasBody) return std::nullopt;
        buf.combineKey(w[i]);
        hasTone = true;
        ++i;
        break;
      }
      if (slot <= lastSlot) break;  // 下一個音節開始了（但這個音節沒聲調）
      buf.combineKey(w[i]);
      lastSlot = slot;
      hasBody = true;
      ++i;
    }
    if (!hasBody) return std::nullopt;
    if (!hasTone) {
      // 沒有聲調：只有在字的最後、且允許一聲時才合法
      if (i != n || !tone1Allowed) return std::nullopt;
      p.lastUsesSpaceAsTone = true;
    }
    std::string reading = buf.syllable().composedString();
    if (!lm.hasUnigrams(reading)) return std::nullopt;
    p.readings.push_back(reading);
  }
  return p;
}

struct Word {
  std::string text;
  size_t spacesAfter = 0;
  std::optional<Parsed> parsed;
  // kWeak：單一音節、又不是英文字（mp3、ru8 都是），要看上下文
  // kAmbiguous：剛好是英文單字（up、a）
  // kLoose：缺聲調（或框選時缺韻母）才拆得開，要看整段解出來像不像中文
  // kMixed：注音和英文黏在一起（ji3m/4iphone），已經算好輸出
  enum Kind { kLiteral, kAmbiguous, kWeak, kLoose, kZhuyin, kMixed } kind = kLiteral;
  std::string mixedOutput;
  size_t syllables = 0;
  bool usesSpaceAsTone = false;
  bool hasLetter = false;  // 沒有字母的（5/4、1/4）只能跟著有字母的注音一起轉，避免改到數字
};

double ReadingScore(McBopomofo::McBopomofoLM& lm, const std::string& reading) {
  double best = -1e9;
  for (const auto& u : lm.getUnigrams(reading)) best = std::max(best, u.score());
  return best;
}

// 從 pos 開始拆一個注音音節；成功回傳讀音與結束位置
std::optional<std::pair<std::string, size_t>> ParseSyllableAt(McBopomofo::McBopomofoLM& lm, const std::string& w,
                                                              size_t pos, bool tone1AtEnd) {
  BopomofoReadingBuffer buf(Layout());
  int lastSlot = 0;
  bool hasBody = false, hasTone = false;
  size_t i = pos;
  while (i < w.size()) {
    int slot = SlotOf(w[i]);
    if (slot == 0) break;
    if (slot == 4) {
      if (!hasBody) return std::nullopt;
      buf.combineKey(w[i++]);
      hasTone = true;
      break;
    }
    if (slot <= lastSlot) break;
    buf.combineKey(w[i++]);
    lastSlot = slot;
    hasBody = true;
  }
  if (!hasBody) return std::nullopt;
  if (!hasTone && !(i == w.size() && tone1AtEnd)) return std::nullopt;
  std::string reading = buf.syllable().composedString();
  if (!lm.hasUnigrams(reading)) return std::nullopt;
  return std::make_pair(reading, i);
}

// 注音和英文黏在一起時，用動態規劃找最好的切法：
// 注音音節得分 = 詞庫分數；英文片段是英文單字 -1，不是 -4 - 長度（越亂扣越多）
std::optional<std::string> SplitMixed(McBopomofo::McBopomofoLM& lm, const std::string& w, bool tone1AtEnd,
                                      const std::function<bool(const std::string&)>& isEnglishWord,
                                      const std::function<std::string(const std::vector<std::string>&)>& convert,
                                      size_t& longestEnglish) {
  size_t n = w.size();
  struct Cell { double score = -1e18; size_t from = 0; bool zhuyin = false; std::string reading; };
  // 兩種狀態：結尾是注音 (0) / 結尾是英文 (1)，英文片段不可接英文片段
  std::vector<std::array<Cell, 2>> dp(n + 1);
  dp[0][0].score = 0;
  dp[0][1].score = 0;
  for (size_t i = 0; i < n; ++i) {
    for (int st = 0; st < 2; ++st) {
      double base = dp[i][st].score;
      if (base < -1e17) continue;
      if (auto syl = ParseSyllableAt(lm, w, i, tone1AtEnd)) {
        double sc = base + ReadingScore(lm, syl->first);
        auto& c = dp[syl->second][0];
        if (sc > c.score) c = {sc, i * 2 + st, true, syl->first};
      }
      if (st == 1 && i > 0) continue;  // 英文片段後面不能直接再接英文片段
      for (size_t j = i + 1; j <= n; ++j) {
        std::string piece = w.substr(i, j - i);
        double sc = base + (isEnglishWord(piece) && piece.size() >= 2 ? -1.0 : -4.0 - double(piece.size()));
        auto& c = dp[j][1];
        if (sc > c.score) c = {sc, i * 2 + st, false, ""};
      }
    }
  }
  int st = dp[n][0].score >= dp[n][1].score ? 0 : 1;
  if (dp[n][st].score < -1e17) return std::nullopt;
  // 回溯
  std::vector<std::pair<bool, std::string>> pieces;  // (是注音, 讀音或原文)
  size_t pos = n;
  while (pos > 0) {
    const Cell& c = dp[pos][st];
    size_t from = c.from / 2;
    pieces.push_back({c.zhuyin, c.zhuyin ? c.reading : w.substr(from, pos - from)});
    st = int(c.from % 2);
    pos = from;
  }
  std::reverse(pieces.begin(), pieces.end());
  bool anyZhuyinWithTone = false, anyLiteral = false;
  std::string out;
  std::vector<std::string> run;
  auto flush = [&] { if (!run.empty()) { out += convert(run); run.clear(); } };
  for (auto& [z, v] : pieces) {
    if (z) {
      run.push_back(v);
      // ˊˇˋ˙ 的 UTF-8 都是 CB 開頭
      if (v.find('\xCB') != std::string::npos) anyZhuyinWithTone = true;
    } else {
      flush();
      out += v;
      anyLiteral = true;
      if (isEnglishWord(v)) longestEnglish = std::max(longestEnglish, v.size());
    }
  }
  flush();
  if (!anyZhuyinWithTone || !anyLiteral) return std::nullopt;
  return out;
}

std::string Convert(McBopomofo::McBopomofoLM& lm, const std::vector<std::string>& readings) {
  std::shared_ptr<Formosa::Gramambular2::LanguageModel> ptr(&lm, [](auto*) {});
  Formosa::Gramambular2::ReadingGrid grid(ptr);
  grid.setReadingSeparator("-");
  for (const auto& r : readings) grid.insertReading(r);
  std::string out;
  for (const auto& v : grid.walk().valuesAsStrings()) out += v;
  return out;
}

// 兩個字母的字典字太雜（su、cl 都在字典裡），只認常用的
bool IsCommonShortWord(const std::string& w) {
  static const std::unordered_set<std::string> kWords = {
      "a",  "i",  "am", "an", "as", "at", "be", "by", "do", "go", "he", "hi", "if", "in", "is", "it", "me", "my",
      "no", "of", "oh", "ok", "on", "or", "so", "to", "up", "us", "we", "ai", "ig", "fb", "vs", "tv", "pm", "id"};
  return kWords.count(w) > 0;
}

// 系統字典沒有、但常打的縮寫與技術用詞
bool IsTechWord(const std::string& w) {
  static const std::unordered_set<std::string> kWords = {
      "html", "css", "js", "ts", "jsx", "tsx", "json", "yaml", "xml", "csv", "sql", "mysql", "postgres", "redis",
      "nginx", "docker", "npm", "npx", "pip", "git", "ssh", "ssl", "http", "https", "url", "uri", "api", "sdk", "cli",
      "gui", "ui", "ux", "cpu", "gpu", "ram", "ssd", "hdd", "usb", "hdmi", "nas", "lan", "vpn", "dns", "ip", "wifi",
      "sudo", "chmod", "mkdir", "grep", "curl", "wget", "vim", "vscode", "xcode", "openai", "gpt", "llm", "tiktok",
      "airpods", "ipad", "imac", "utf", "ascii", "png", "jpg", "jpeg", "gif", "svg", "mov", "mp", "app", "apk", "ios",
      "const", "var", "func", "int", "str", "bool", "async", "ffmpeg", "kubectl", "aws", "gcp", "taipei", "asap",
      "idk", "thx", "pls", "plz", "omg", "wtf", "brb", "faq", "ceo", "hr", "pr", "qa", "pm", "am", "km", "kg", "cm", "mm"};
  return kWords.count(w) > 0;
}

// 「home.」「hello,」「github.com」：去掉標點後是英文單字，或夾著四個字母以上的英文單字
bool IsEnglishWithPunctuation(const std::string& w, const std::function<bool(const std::string&)>& isEnglish) {
  std::vector<std::string> parts(1);
  for (char c : w) {
    if (c >= 'a' && c <= 'z') parts.back() += c;
    else if (c >= '0' && c <= '9') return false;
    else if (!parts.back().empty()) parts.emplace_back();
  }
  if (parts.back().empty()) parts.pop_back();
  bool all = !parts.empty(), any = false;
  for (const auto& p : parts) {
    bool e = isEnglish(p);
    all &= e;
    any |= e && p.size() >= 4;
  }
  return all || any;
}

bool LooksChinese(const LooseDecoder::Result& r) {
  return r.phraseSyllables * 2 >= r.syllables && r.averageScore >= -3.3;
}

// 缺韻母的猜測空間很大，只接受整個都成詞、而且不成音節的部分不超過一半，或短短幾個聲母
bool IsPlausiblePartial(const LooseDecoder::Result& r) {
  return r.phraseSyllables == r.syllables && (r.partials * 2 <= r.syllables || r.syllables <= 3);
}

std::string JoinKeys(const std::vector<Word>& words, size_t from, size_t to) {
  std::string keys;
  for (size_t t = from; t < to; ++t) {
    keys += words[t].text;
    if (words[t].spacesAfter > 0) keys += ' ';
  }
  return keys;
}

std::string ProcessStretch(McBopomofo::McBopomofoLM& lm, const LooseDecoder& decoder, bool selected, const std::string& s, bool atTextEnd, bool cjkBefore,
                           bool cjkAfter, bool gluedBefore, bool gluedAfter, bool wholeInput,
                           const std::function<bool(const std::string&)>& isEnglishWord, int& converted) {
  // 前導空白原樣保留
  size_t i = 0;
  std::string lead;
  while (i < s.size() && s[i] == ' ') lead += s[i++];

  std::vector<Word> words;
  while (i < s.size()) {
    Word w;
    while (i < s.size() && s[i] != ' ') w.text += s[i++];
    while (i < s.size() && s[i] == ' ') {
      w.spacesAfter++;
      ++i;
    }
    words.push_back(w);
  }
  auto convert = [&](const std::vector<std::string>& r) { return Convert(lm, r); };
  auto isSingleEnglish = [&](const std::string& t) {
    if (IsTechWord(t)) return true;
    return t.size() <= 2 ? IsCommonShortWord(t) : isEnglishWord(t);
  };
  auto isRealEnglish = [&](const std::string& t) {
    return isSingleEnglish(t) || IsEnglishWithPunctuation(t, isSingleEnglish);
  };
  // 框選到的如果一半以上是英文單字，當成英文句子，不要太積極
  size_t englishCount = 0;
  for (const auto& w : words) englishCount += isRealEnglish(w.text) ? 1 : 0;
  bool force = selected && (words.size() == 1 || englishCount * 2 < words.size());
  bool sole = force && wholeInput && words.size() == 1;

  bool anyLiteral = false;
  for (size_t k = 0; k < words.size(); ++k) {
    auto& w = words[k];
    bool last = k + 1 == words.size();
    bool tone1 = w.spacesAfter > 0 || (last && atTextEnd);
    w.parsed = ParseWord(lm, w.text, tone1);
    w.hasLetter = HasLetter(w.text);
    if (w.parsed) {
      w.usesSpaceAsTone = w.parsed->lastUsesSpaceAsTone;
      w.syllables = w.parsed->readings.size();
      bool hasToneDigitInside = w.text.find_first_of("3467") != std::string::npos;
      if (!hasToneDigitInside && isEnglishWord(w.text)) w.kind = Word::kAmbiguous;
      else if (w.parsed->readings.size() >= 2) w.kind = Word::kZhuyin;
      else w.kind = Word::kWeak;
      continue;
    }
    // 和大寫字母、冒號、@ 等黏在一起（Hello 的 ello、https:）是英文的一部分
    bool glued = (k == 0 && lead.empty() && gluedBefore) || (last && w.spacesAfter == 0 && gluedAfter);
    if (w.hasLetter && !glued && ((sole && isSingleEnglish(w.text) && !IsTechWord(w.text)) || !isRealEnglish(w.text))) {
      size_t longestEnglish = 0;
      std::optional<std::string> mixed;
      if (!isEnglishWord(w.text)) mixed = SplitMixed(lm, w.text, tone1, isEnglishWord, convert, longestEnglish);
      // 切得出三個字母以上的英文單字（ji3m/4iphone）→ 確定是中英黏在一起；
      // 否則先試整個字都是注音、只是缺聲調（su3cl）
      if (!(mixed && longestEnglish >= 3)) {
        auto loose = decoder.decode(w.text, false);
        if (!loose && force) {
          loose = decoder.decode(w.text, true);
          if (loose && !IsPlausiblePartial(*loose)) loose.reset();
        }
        if (loose) {
          w.kind = Word::kLoose;
          w.syllables = size_t(loose->syllables);
          w.usesSpaceAsTone = SlotOf(w.text.back()) != 4;
          continue;
        }
      }
      if (mixed) {
        w.kind = Word::kMixed;
        w.mixedOutput = *mixed;
        continue;
      }
    }
    anyLiteral = true;
  }
  // 緊貼中文字（沒有空白）的第一個/最後一個字，視同旁邊有中文
  if (!words.empty() && lead.empty() && cjkBefore && words.front().kind == Word::kWeak && words.front().hasLetter)
    words.front().kind = Word::kZhuyin;
  if (!words.empty() && cjkAfter && words.back().spacesAfter == 0 && words.back().kind == Word::kWeak && words.back().hasLetter)
    words.back().kind = Word::kZhuyin;

  // 連續可拆成注音的字組成一群，決定整群要不要轉：
  //   有明確注音（兩個音節以上、或緊貼中文）→ 轉
  //   全群兩個音節以上、且至少一個不是英文字 → 轉（ru8 vu3）
  //   只有一個「弱」字、而且整段沒有任何英文 → 轉（整個輸入框只有 ru8）
  //   其餘（get up 的 up、meeting at mp3 的 mp3）→ 不轉
  auto convertible = [](const Word& w) {
    return w.kind == Word::kZhuyin || w.kind == Word::kWeak || w.kind == Word::kAmbiguous ||
           w.kind == Word::kLoose;
  };
  for (size_t k = 0; k < words.size();) {
    if (!convertible(words[k])) { ++k; continue; }
    size_t j = k;
    bool definite = false, nonEnglish = false, letters = false, loose = false;
    size_t syllables = 0;
    while (j < words.size() && convertible(words[j])) {
      letters |= words[j].hasLetter;
      definite |= words[j].kind == Word::kZhuyin && words[j].hasLetter;
      nonEnglish |= words[j].kind != Word::kAmbiguous;
      loose |= words[j].kind == Word::kLoose;
      syllables += words[j].syllables;
      ++j;
    }
    bool neighborMixed = (k > 0 && words[k - 1].kind == Word::kMixed) || (j < words.size() && words[j].kind == Word::kMixed);
    bool go = letters && (definite || neighborMixed || (!loose && syllables >= 2 && nonEnglish) ||
                          (j - k == 1 && !loose && nonEnglish && !anyLiteral && wholeInput));
    // 只靠缺聲調的字撐起來的一群：解出來要大多是詞庫裡的詞，才不會把 npm、wchen 這種改壞
    if (!go && loose) {
      auto r = decoder.decode(JoinKeys(words, k, j), force);
      go = r && r->syllables >= 2 && LooksChinese(*r);
    }
    if (!go && sole) go = true;
    for (size_t t = k; t < j; ++t) words[t].kind = go ? Word::kZhuyin : Word::kLiteral;
    k = j;
  }

  std::string out = lead;
  size_t k = 0;
  while (k < words.size()) {
    if (words[k].kind == Word::kMixed) {
      out += words[k].mixedOutput + std::string(words[k].spacesAfter, ' ');
      converted++;
      ++k;
      continue;
    }
    if (words[k].kind != Word::kZhuyin) {
      out += words[k].text + std::string(words[k].spacesAfter, ' ');
      ++k;
      continue;
    }
    size_t j = k;
    bool allStrict = true;
    std::vector<std::string> readings;
    while (j < words.size() && words[j].kind == Word::kZhuyin) {
      if (words[j].parsed) {
        for (auto& r : words[j].parsed->readings) readings.push_back(r);
      } else {
        allStrict = false;
      }
      ++j;
    }
    std::string keys = JoinKeys(words, k, j);
    auto decoded = decoder.decode(keys, false);
    if (!decoded && force) decoded = decoder.decode(keys, true);
    if (!decoded && !allStrict) {
      for (size_t t = k; t < j; ++t) out += words[t].text + std::string(words[t].spacesAfter, ' ');
      k = j;
      continue;
    }
    out += decoded ? decoded->text : Convert(lm, readings);
    converted++;
    // 段落最後一個字後面的空白：當一聲用掉的那一個不輸出，其餘保留
    const Word& tail = words[j - 1];
    size_t keep = tail.spacesAfter;
    if (tail.usesSpaceAsTone && keep > 0) keep--;
    out += std::string(keep, ' ');
    k = j;
  }
  return out;
}

}  // namespace

Result Fix(McBopomofo::McBopomofoLM& lm, const LooseDecoder& decoder, const std::string& input, bool selected,
           const std::function<bool(const std::string&)>& isEnglishWord) {
  Result r;
  size_t i = 0;
  while (i < input.size()) {
    if (!IsStretchChar(input[i])) {
      r.text += input[i++];
      continue;
    }
    size_t start = i;
    while (i < input.size() && IsStretchChar(input[i])) ++i;
    // 前後緊貼的是不是中文（UTF-8 多位元組字元）
    bool cjkBefore = start > 0 && (static_cast<unsigned char>(input[start - 1]) & 0x80);
    bool cjkAfter = i < input.size() && (static_cast<unsigned char>(input[i]) & 0x80);
    auto glues = [](char c) { return c > ' ' && c < 0x7F && !std::strchr("\"'()[]<>!?", c); };
    bool gluedBefore = start > 0 && glues(input[start - 1]);
    bool gluedAfter = i < input.size() && glues(input[i]);
    r.text += ProcessStretch(lm, decoder, selected, input.substr(start, i - start), i == input.size(), cjkBefore, cjkAfter, gluedBefore, gluedAfter,
                             start == 0 && i == input.size(), isEnglishWord, r.convertedSegments);
  }
  return r;
}

}  // namespace ZhuyinFix
