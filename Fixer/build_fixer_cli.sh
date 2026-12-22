#!/bin/sh
# 編譯轉換器命令列工具 zhuyin-fix（不需要 Xcode 專案）
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="${1:-$HOME/Library/Caches/SmartZhuyin/fixer/zhuyin-fix}"
mkdir -p "$(dirname "$OUT")"
E=Source/Engine
clang++ -std=c++20 -O2 -I$E -I$E/gramambular2 -I$E/Mandarin -ISource/Smart \
  Fixer/fix_cli.cpp Fixer/ZhuyinFix.cpp Fixer/LooseDecoder.cpp \
  $E/McBopomofoLM.cpp $E/AssociatedPhrasesV2.cpp $E/ByteBlockBackedDictionary.cpp $E/MemoryMappedFile.cpp \
  $E/ParselessPhraseDB.cpp $E/ParselessLM.cpp $E/PhraseReplacementMap.cpp $E/UTF8Helper.cpp \
  $E/UserOverrideModel.cpp $E/UserPhrasesLM.cpp $E/VariantAnnotator.cpp \
  $E/gramambular2/reading_grid.cpp $E/Mandarin/Mandarin.cpp \
  -o "$OUT"
echo "$OUT"
