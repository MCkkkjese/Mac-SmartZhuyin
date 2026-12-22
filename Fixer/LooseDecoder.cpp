#include "LooseDecoder.h"

#include <algorithm>
#include <array>
#include <cstdlib>
#include <fstream>
#include <functional>

#include "Mandarin.h"

namespace ZhuyinFix {

namespace {

constexpr size_t kMaxPhrase = 8;
constexpr double kToneMissing = -0.3;       // 後面直接接下一個音節
constexpr double kToneMissingAtEnd = -0.7;  // 整段結尾沒聲調，也可能本來就是一聲
constexpr double kSpaceNotTone1 = -1.5;     // 後面是空白，卻不是一聲
constexpr double kPartial = -2.5;           // 缺韻母
constexpr double kUserPhraseBonus = 0.5;

struct Key {
  int slot = 0;  // 1 聲母 2 介音 3 韻母 4 聲調
  std::string glyph;
  uint8_t tone = 0;
};

const std::array<Key, 128>& Keys() {
  static const std::array<Key, 128> table = [] {
    using namespace Formosa::Mandarin;
    std::array<Key, 128> t;
    for (int c = 33; c < 127; ++c) {
      auto comps = BopomofoKeyboardLayout::StandardLayout()->keyToComponents(char(c));
      if (comps.size() != 1) continue;
      BopomofoSyllable s(comps[0]);
      Key k;
      k.glyph = s.composedString();
      if (s.hasConsonant()) k.slot = 1;
      else if (s.hasMiddleVowel()) k.slot = 2;
      else if (s.hasVowel()) k.slot = 3;
      else if (s.hasToneMarker()) {
        k.slot = 4;
        k.tone = k.glyph == "ˊ" ? 2 : k.glyph == "ˇ" ? 3 : k.glyph == "ˋ" ? 4 : 5;
      }
      t[c] = k;
    }
    return t;
  }();
  return table;
}

const std::string kSep = "-";

// 每個注音符號在 UTF-8 都是 3 個位元組
std::string FirstGlyph(const std::string& body) { return body.substr(0, 3); }

// typed 的每個符號都要出現在 full 裡，而且第一個符號相同
bool PartialMatches(const std::string& typed, const std::string& full) {
  if (FirstGlyph(typed) != FirstGlyph(full)) return false;
  for (size_t i = 0; i + 3 <= typed.size(); i += 3) {
    if (full.find(typed.substr(i, 3)) == std::string::npos) return false;
  }
  return true;
}

size_t CharCount(const std::string& s) {
  return size_t(std::count_if(s.begin(), s.end(), [](char c) { return (c & 0xC0) != 0x80; }));
}

struct Syllable {
  std::string body;
  uint8_t tone = 0;  // 0 = 沒打聲調
  bool partial = false;
  bool spaceAfter = false;
  size_t end = 0;
};

}  // namespace

bool LooseDecoder::ParseReading(const std::string& reading, Entry& e) {
  size_t start = 0;
  while (start <= reading.size()) {
    size_t dash = reading.find('-', start);
    std::string syl = reading.substr(start, dash == std::string::npos ? std::string::npos : dash - start);
    uint8_t tone = 1;
    static const std::pair<std::string, uint8_t> kMarks[] = {{"ˊ", 2}, {"ˇ", 3}, {"ˋ", 4}, {"˙", 5}};
    for (const auto& [mark, value] : kMarks) {
      size_t p = syl.find(mark);
      if (p == std::string::npos) continue;
      syl.erase(p, mark.size());
      tone = value;
      break;
    }
    if (syl.empty() || syl.size() % 3 != 0) return false;
    e.bodies.push_back(syl);
    e.tones.push_back(tone);
    if (dash == std::string::npos) break;
    start = dash + 1;
  }
  return !e.bodies.empty();
}

void LooseDecoder::Index::add(Entry e) {
  uint32_t id = uint32_t(entries.size());
  std::string body, initial;
  for (size_t i = 0; i < e.bodies.size(); ++i) {
    if (i) {
      body += kSep;
      initial += kSep;
    }
    body += e.bodies[i];
    initial += FirstGlyph(e.bodies[i]);
    initialPrefixes.insert(initial);
  }
  byBody[body].push_back(id);
  if (e.bodies.size() >= 2) {
    byInitial[initial].push_back(id);
    phrases.insert(e.value);
  }
  entries.push_back(std::move(e));
}

bool LooseDecoder::loadData(const std::string& path) {
  std::ifstream f(path);
  if (!f) return false;
  base_.clear();
  validBodies_.clear();
  std::string line;
  while (std::getline(f, line)) {
    if (line.empty() || line[0] == '#' || line[0] == '_') continue;
    size_t a = line.find(' '), b = line.rfind(' ');
    if (a == std::string::npos || a == b) continue;
    Entry e;
    e.value = line.substr(a + 1, b - a - 1);
    e.score = std::strtod(line.c_str() + b + 1, nullptr);
    // -8 以下是表情符號；MACRO 是日期之類的巨集
    if (e.score <= -8 || e.value.rfind("MACRO", 0) == 0) continue;
    // 詞庫也收了注音符號本身（ㄋ、ㄏ…），那不是我們要的結果
    if (e.value.find("\xE3\x84") != std::string::npos) continue;
    if (!ParseReading(line.substr(0, a), e) || e.bodies.size() > kMaxPhrase) continue;
    if (CharCount(e.value) != e.bodies.size()) continue;
    if (e.bodies.size() == 1) validBodies_.insert(e.bodies[0]);
    base_.add(std::move(e));
  }
  return !base_.entries.empty();
}

void LooseDecoder::loadUserPhrases(const std::string& path) {
  user_.clear();
  std::ifstream f(path);
  std::string line;
  while (std::getline(f, line)) {
    if (line.empty() || line[0] == '#') continue;
    size_t a = line.find(' ');
    if (a == std::string::npos) continue;
    size_t b = line.find_first_of(" \r", a + 1);
    Entry e;
    e.value = line.substr(0, a);
    std::string reading = line.substr(a + 1, b == std::string::npos ? std::string::npos : b - a - 1);
    if (!ParseReading(reading, e) || e.bodies.size() > kMaxPhrase) continue;
    if (CharCount(e.value) != e.bodies.size()) continue;
    // 比同讀音的詞稍微優先，但不要高到蓋過整句
    std::string body;
    for (size_t i = 0; i < e.bodies.size(); ++i) body += (i ? kSep : "") + e.bodies[i];
    double best = -5.5;
    if (auto it = base_.byBody.find(body); it != base_.byBody.end()) {
      for (uint32_t id : it->second) {
        if (base_.entries[id].tones == e.tones) best = std::max(best, base_.entries[id].score);
      }
    }
    e.score = std::min(best + kUserPhraseBonus, -1.0);
    user_.add(std::move(e));
  }
}

std::optional<LooseDecoder::Result> LooseDecoder::decode(const std::string& keys, bool allowPartial) const {
  const size_t n = keys.size();

  // 每個位置可以開始的音節
  std::vector<std::vector<Syllable>> options(n + 1);
  for (size_t i = 0; i < n; ++i) {
    std::string body;
    int lastSlot = 0;
    for (size_t j = i; j < n; ++j) {
      const Key& k = Keys()[keys[j] & 0x7F];
      if (k.slot == 0 || k.slot == 4 || k.slot <= lastSlot) break;
      body += k.glyph;
      lastSlot = k.slot;
      Syllable s;
      s.body = body;
      s.end = j + 1;
      if (s.end < n && Keys()[keys[s.end] & 0x7F].slot == 4) s.tone = Keys()[keys[s.end++] & 0x7F].tone;
      if (s.end < n && keys[s.end] == ' ') {
        s.spaceAfter = true;
        ++s.end;
      }
      bool valid = validBodies_.count(body) > 0;
      if (valid) options[i].push_back(s);
      // ㄓㄔㄕㄖㄗㄘㄙ 自己就是音節，但也可能是只打了聲母
      if (allowPartial && (!valid || (body.size() == 3 && k.slot == 1))) {
        s.partial = true;
        options[i].push_back(s);
      }
    }
  }

  struct Cell {
    double score = -1e18;
    size_t from = 0;
    const Entry* entry = nullptr;
    int partials = 0;
  };
  std::vector<Cell> best(n + 1);
  best[0].score = 0;

  for (size_t start = 0; start < n; ++start) {
    if (best[start].score < -1e17) continue;
    std::vector<const Syllable*> path;
    std::function<void(size_t, const std::string&, const std::string&, int)> extend =
        [&](size_t pos, const std::string& bodyKey, const std::string& initialKey, int partials) {
          for (const Syllable& s : options[pos]) {
            std::string sep = path.empty() ? "" : kSep;
            std::string bk = bodyKey + sep + s.body;
            std::string ik = initialKey + sep + FirstGlyph(s.body);
            if (!base_.initialPrefixes.count(ik) && !user_.initialPrefixes.count(ik)) continue;
            path.push_back(&s);
            int pc = partials + (s.partial ? 1 : 0);
            for (const Index* index : {&base_, &user_}) {
              const auto& map = pc ? index->byInitial : index->byBody;
              auto it = map.find(pc ? ik : bk);
              if (it == map.end()) continue;
              for (uint32_t id : it->second) {
                const Entry& e = index->entries[id];
                double score = best[start].score + e.score;
                if (score + pc * kPartial <= best[s.end].score) continue;
                bool ok = true;
                for (size_t t = 0; t < path.size() && ok; ++t) {
                  const Syllable& p = *path[t];
                  if (p.partial) {
                    ok = PartialMatches(p.body, e.bodies[t]);
                    score += kPartial;
                  } else if (pc) {
                    ok = p.body == e.bodies[t];
                  }
                  if (p.tone) ok = ok && p.tone == e.tones[t];
                  else if (p.partial) continue;
                  else if (p.spaceAfter) score += e.tones[t] == 1 ? 0 : kSpaceNotTone1;
                  else if (p.end == n) score += e.tones[t] == 1 ? 0 : kToneMissingAtEnd;
                  else score += kToneMissing;
                }
                if (ok && score > best[s.end].score) best[s.end] = {score, start, &e, pc};
              }
            }
            if (path.size() < kMaxPhrase && s.end < n) extend(s.end, bk, ik, pc);
            path.pop_back();
          }
        };
    extend(start, "", "", 0);
  }
  if (n == 0 || best[n].score < -1e17) return std::nullopt;

  std::vector<const Entry*> chain;
  Result r;
  for (size_t pos = n; pos > 0; pos = best[pos].from) {
    chain.push_back(best[pos].entry);
    r.partials += best[pos].partials;
  }
  std::reverse(chain.begin(), chain.end());
  std::vector<std::string> chars;
  for (const Entry* e : chain) {
    r.text += e->value;
    r.syllables += int(e->bodies.size());
    r.averageScore += e->score;
    for (size_t i = 0; i < e->value.size();) {
      size_t len = 1;
      while (i + len < e->value.size() && (e->value[i + len] & 0xC0) == 0x80) ++len;
      chars.push_back(e->value.substr(i, len));
      i += len;
    }
  }
  r.averageScore /= std::max(r.syllables, 1);
  // 選字可能把詞拆成單字（你＋好），所以從結果文字回頭找有沒有成詞
  for (size_t i = 0; i < chars.size();) {
    size_t hit = 1;
    std::string s = chars[i];
    for (size_t len = 2; len <= kMaxPhrase && i + len <= chars.size(); ++len) {
      s += chars[i + len - 1];
      if (base_.phrases.count(s) || user_.phrases.count(s)) hit = len;
    }
    if (hit > 1) r.phraseSyllables += int(hit);
    i += hit;
  }
  return r;
}

}  // namespace ZhuyinFix
