#!/bin/sh
# 轉換規則測試。要先跑過一次 build_fixer_app.sh（需要它產生的詞庫）
set -e
WORK="$HOME/Library/Caches/SmartZhuyin/fixer"
"$(dirname "$0")/build_fixer_cli.sh" >/dev/null
"$WORK/zhuyin-fix" --data "$WORK/智慧注音.app/Contents/Resources/data.txt" --test
