#include "zhuyin_api.h"

#include <cstring>

#include "../Source/Smart/SmartDetector.h"
#include "ZhuyinFix.h"

struct ZFEngine {
  McBopomofo::McBopomofoLM lm;
  ZhuyinFix::LooseDecoder decoder;
};

ZFEngine* zf_create(const char* dataPath) {
  auto* e = new ZFEngine;
  e->lm.loadLanguageModel(dataPath);
  if (!e->lm.isDataModelLoaded() || !e->decoder.loadData(dataPath)) {
    delete e;
    return nullptr;
  }
  SmartZhuyin::EnglishLexicon::Shared().LoadIfNeeded("");
  return e;
}

void zf_load_user_phrases(ZFEngine* e, const char* path) {
  e->lm.loadUserPhrases(path, nullptr);
  e->decoder.loadUserPhrases(path);
}

char* zf_fix(ZFEngine* e, const char* text, bool selected) {
  auto r = ZhuyinFix::Fix(e->lm, e->decoder, text, selected, [](const std::string& w) {
    return SmartZhuyin::EnglishLexicon::Shared().Contains(w);
  });
  return r.convertedSegments > 0 && r.text != text ? strdup(r.text.c_str()) : nullptr;
}

void zf_free_string(char* s) { free(s); }
