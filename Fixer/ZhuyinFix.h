// 注音修正：找出「忘了切輸入法、用英文模式打出來的注音鍵」並轉成中文。
//
// 例：「今天天氣很好su3cl3 vu3」→「今天天氣很好你好喜」
//
// 判斷規則（以標準大千鍵盤為準）：
//   1. 只看由 a-z 0-9 , . / ; - 和空白組成的片段；中文、大寫字母、其他符號原樣保留。
//   2. 片段依空白切成「字」。一個字若能完整拆成注音音節（聲母→介音→韻母→聲調，
//      聲調鍵 3 4 6 7；沒聲調的最後一個音節後面接空白就是一聲），且每個讀音都存在詞庫，
//      而且至少有一個英文字母，就是「注音候選」。
//   3. 注音候選如果剛好也是英文單字（up、a…），只有在旁邊的字是明確的注音時才轉換，
//      避免把正常的英文句子改壞。
//   4. 連續的注音字合併成一段，用詞庫整段選字（和輸入法一樣的演算法），
//      中間當聲調用的空白會被吃掉。
//   5. 缺聲調的字（sucl → 你好）：不是英文單字，而且結果大多能組成詞庫裡的詞才轉。
//   6. 使用者自己框選的文字（selected）判斷更積極：缺韻母（sc → 你好）也轉；
//      框到的如果多半是英文句子，仍照一般規則處理。

#pragma once

#include <functional>
#include <string>

#include "LooseDecoder.h"
#include "McBopomofoLM.h"

namespace ZhuyinFix {

struct Result {
  std::string text;
  int convertedSegments = 0;
};

// isEnglishWord：判斷一個（小寫）字是不是英文單字，用來處理模稜兩可的字。
Result Fix(McBopomofo::McBopomofoLM& lm, const LooseDecoder& decoder, const std::string& input, bool selected,
           const std::function<bool(const std::string&)>& isEnglishWord);

}  // namespace ZhuyinFix
