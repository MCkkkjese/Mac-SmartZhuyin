// zhuyin-fix：從標準輸入讀文字，把誤打成英文的注音鍵轉成中文，輸出到標準輸出。
//   zhuyin-fix --data <詞庫 data.txt> [--user <使用者詞彙 data.txt>]
//   --selected 模擬使用者框選的文字（判斷比較積極）
//   結束碼：0 = 有修正、3 = 沒有需要修正的、1 = 錯誤
//   zhuyin-fix --data ... --test   跑內建測試
#include <cstdio>
#include <cstring>
#include <iostream>
#include <iterator>
#include <string>
#include <vector>

#include "../Source/Smart/SmartDetector.h"
#include "ZhuyinFix.h"

static bool IsEnglish(const std::string& w) {
  return SmartZhuyin::EnglishLexicon::Shared().Contains(w);
}

static int RunTests(McBopomofo::McBopomofoLM& lm, const ZhuyinFix::LooseDecoder& decoder) {
  struct Case { const char* in; const char* out; const char* note; bool selected = false; };
  std::vector<Case> cases = {
      {"su3cl3", "你好", "整段都是注音"},
      {"今天天氣很好su3cl3", "今天天氣很好你好", "中文後面接注音"},
      {"ji3m/4iphone", "我用iphone", "注音後面接英文"},
      {"hello world", "hello world", "正常英文不動"},
      {"I want to go home.", "I want to go home.", "正常英文句子不動"},
      {"ru8 ", "家", "一聲用空白"},
      {"ru8 vu3", "家喜", "一聲接三聲"},
      {"meeting at 3pm", "meeting at 3pm", "英文含數字不動"},
      {"2024年", "2024年", "純數字不動"},
      {"vu3cj0 m/4mac", "喜歡用mac", "注音 空白 注音 英文"},
      {"get up", "get up", "英文裡的 up 不動"},
      {"5j/ 5/4", "中正", "符號鍵也是注音"},
      {"這是 ok 的", "這是 ok 的", "ok 不動"},
      {"tjq ", "tjq ", "排不成合法注音的不動"},
      {"iphoneji3", "iphone我", "英文後面黏著注音"},
      {"meeting at mp3", "meeting at mp3", "英文句子裡的 mp3 不動"},
      {"ru8 ", "家", "整個輸入框只有一個注音"},
      {"我想買 mp3", "我想買 mp3", "中文後空一格的 mp3 不動"},
      {"我想買mp3", "我想買允", "已知限制：緊貼中文的 mp3 會被當成注音（ㄩㄣˇ），請空一格或打大寫 MP3"},
      {"今天ji3", "今天我", "緊貼中文的單音節轉中文"},
      {"Hello, 我是su3cl3", "Hello, 我是你好", "混合句子"},
      {"rup ", "今", "一聲 今"},
      {"我吃了1/4", "我吃了1/4", "分數（沒有字母）不動"},
      {"3.5 公尺", "3.5 公尺", "小數不動"},
      {"ru8 vu3 5/4", "家喜政", "沒有字母的注音跟著一起轉（選字由詞庫決定）"},
      // 缺聲調
      {"sucl", "你好", "完全沒打聲調"},
      {"su cl", "你好", "沒打聲調、用空白隔開"},
      {"su3cl", "你好", "只缺最後一個聲調"},
      {"sucl3", "你好", "只缺中間的聲調"},
      {"rup wu0 wu0 fu4c93cl3", "今天天氣海好", "一聲用空白的正常打法"},
      {"今天sucl", "今天你好", "緊貼中文、缺聲調"},
      {"ji3m/4iphone sucl", "我用iphone 你好", "中英混打、缺聲調"},
      {"npm install", "npm install", "指令不動"},
      {"wchen github vscode", "wchen github vscode", "帳號與產品名不動"},
      {"hello how are you", "hello how are you", "全小寫英文句子不動"},
      {"https://github.com/abc", "https://github.com/abc", "網址不動"},
      {"v2 x86 h264 rtx4090", "v2 x86 h264 rtx4090", "型號不動"},
      // 框選
      {"sc", "女孩", "框選：只打聲母（取最常用的詞）", true},
      {"tiktok", "tiktok", "框選到產品名不動", true},
      {"ji3a", "我們", "框選：缺韻母與聲調", true},
      {"sucl", "你好", "框選：缺聲調", true},
      {"up", "因", "框選：剛好是英文字也轉", true},
      {"mp3", "允", "框選：單一音節", true},
      {"www.google.com", "www.google.com", "框選到網址不動", true},
      {"vscode", "vscode", "框選到產品名不動", true},
      {"get pods", "get pods", "英文字尾不拆"},
      {"meeting at mp3", "meeting at mp3", "框選到英文句子不動", true},
      {"hello world", "hello world", "框選到英文不動", true},
  };
  int fail = 0;
  for (auto& c : cases) {
    auto r = ZhuyinFix::Fix(lm, decoder, c.in, c.selected, IsEnglish);
    bool ok = r.text == c.out;
    if (!ok) fail++;
    std::printf("%s 「%s」→「%s」 %s\n", ok ? "✅" : "❌", c.in, r.text.c_str(), c.note);
    if (!ok) std::printf("     預期：「%s」\n", c.out);
  }
  std::printf("\n%zu 項，失敗 %d 項\n", cases.size(), fail);
  return fail ? 1 : 0;
}

int main(int argc, char** argv) {
  const char* data = nullptr;
  const char* user = nullptr;
  bool test = false, selected = false;
  for (int i = 1; i < argc; ++i) {
    if (!std::strcmp(argv[i], "--data") && i + 1 < argc) data = argv[++i];
    else if (!std::strcmp(argv[i], "--user") && i + 1 < argc) user = argv[++i];
    else if (!std::strcmp(argv[i], "--test")) test = true;
    else if (!std::strcmp(argv[i], "--selected")) selected = true;
  }
  if (!data) {
    std::fprintf(stderr, "用法：zhuyin-fix --data <data.txt> [--user <data.txt>] [--selected] [--test]\n");
    return 1;
  }
  McBopomofo::McBopomofoLM lm;
  lm.loadLanguageModel(data);
  if (!lm.isDataModelLoaded()) {
    std::fprintf(stderr, "無法載入詞庫：%s\n", data);
    return 1;
  }
  ZhuyinFix::LooseDecoder decoder;
  decoder.loadData(data);
  if (user) {
    lm.loadUserPhrases(user, nullptr);
    decoder.loadUserPhrases(user);
  }
  SmartZhuyin::EnglishLexicon::Shared().LoadIfNeeded("");

  if (test) return RunTests(lm, decoder);

  std::string input((std::istreambuf_iterator<char>(std::cin)), std::istreambuf_iterator<char>());
  auto r = ZhuyinFix::Fix(lm, decoder, input, selected, IsEnglish);
  std::fwrite(r.text.data(), 1, r.text.size(), stdout);
  return r.convertedSegments > 0 ? 0 : 3;
}
