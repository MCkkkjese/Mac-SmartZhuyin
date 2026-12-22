// 給 Swift 用的 C 介面。詞庫只在 zf_create 時載入一次，之後常駐記憶體。
#pragma once
#include <stdbool.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef struct ZFEngine ZFEngine;
ZFEngine* _Nullable zf_create(const char* _Nonnull dataPath);
void zf_load_user_phrases(ZFEngine* _Nonnull engine, const char* _Nonnull path);
// 回傳修正後的文字（用 zf_free_string 釋放）；沒有需要修正的回傳 NULL。
// selected：使用者自己框選的文字，判斷比較積極。
char* _Nullable zf_fix(ZFEngine* _Nonnull engine, const char* _Nonnull text, bool selected);
void zf_free_string(char* _Nullable s);
#ifdef __cplusplus
}
#endif
