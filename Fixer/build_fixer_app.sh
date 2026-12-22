#!/bin/sh
# 編譯「智慧注音」App，並放到 /Applications
# 用法：Fixer/build_fixer_app.sh            （編譯、放到 /Applications、打開）
#       Fixer/build_fixer_app.sh --no-copy  （只編譯，產物在 ~/Library/Caches/SmartZhuyin/fixer/）
#       Fixer/build_fixer_app.sh --release  （給大眾下載的 dmg 與 zip：Apple 晶片＋Intel，用固定的自簽憑證簽署、不含個人資料）
set -e
VERSION=2.1
ARCHS="$(uname -m)"
[ "$1" = "--release" ] && ARCHS="arm64 x86_64"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
CACHE="$HOME/Library/Caches/SmartZhuyin"
WORK="$CACHE/fixer"
[ "$1" = "--release" ] && WORK="$CACHE/release"
IME="$CACHE/build/Build/Products/Release/McBopomofo.app"
BUILD="$(date +%Y%m%d%H%M%S)"

echo "▶ 編譯智慧輸入法（兩種晶片）"
xcodebuild -project McBopomofo.xcodeproj -scheme McBopomofo -configuration Release \
  -derivedDataPath "$CACHE/build" ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO CODE_SIGN_IDENTITY="-" build > "$CACHE/build.log" 2>&1 \
  || { grep "error:" "$CACHE/build.log" | head; echo "編譯失敗，詳見 $CACHE/build.log"; exit 1; }

OUT="$WORK/智慧注音.app"
E=Source/Engine
rm -rf "$OUT"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources" "$OUT/Contents/Helpers"
BINS=""
for ARCH in $ARCHS; do
  echo "▶ 編譯 $ARCH"
  TARGET="$ARCH-apple-macos13.0"
  OBJ="$WORK/obj-$ARCH"
  mkdir -p "$OBJ"
  # 標頭檔有改才全部重編，否則只編有改的檔案
  if [ -f "$OBJ/stamp" ] && [ -n "$(find Fixer Source/Smart $E \( -name '*.h' -o -name '*.sh' \) -newer "$OBJ/stamp" | head -1)" ]; then
    rm -f "$OBJ"/*.o
  fi
  PIDS=""
  OBJS=""
  for f in Fixer/zhuyin_api.cpp Fixer/ZhuyinFix.cpp Fixer/LooseDecoder.cpp \
    $E/McBopomofoLM.cpp $E/AssociatedPhrasesV2.cpp $E/ByteBlockBackedDictionary.cpp $E/MemoryMappedFile.cpp \
    $E/ParselessPhraseDB.cpp $E/ParselessLM.cpp $E/PhraseReplacementMap.cpp $E/UTF8Helper.cpp \
    $E/UserOverrideModel.cpp $E/UserPhrasesLM.cpp $E/VariantAnnotator.cpp \
    $E/gramambular2/reading_grid.cpp $E/Mandarin/Mandarin.cpp; do
    o="$OBJ/$(basename "$f" .cpp).o"
    OBJS="$OBJS $o"
    [ "$o" -nt "$f" ] && continue
    clang++ -std=c++20 -O2 -target "$TARGET" -I$E -I$E/gramambular2 -I$E/Mandarin -ISource/Smart -c "$f" -o "$o" &
    PIDS="$PIDS $!"
  done
  for p in $PIDS; do wait "$p"; done
  touch "$OBJ/stamp"
  swiftc -O -parse-as-library -target "$TARGET" -import-objc-header Fixer/zhuyin_api.h \
    Source/Smart/SmartSync.swift Fixer/FixerApp.swift Fixer/SettingsView.swift Fixer/TextFixer.swift Fixer/HotKey.swift \
    Fixer/InputMethod.swift Fixer/Updater.swift Fixer/OnboardingView.swift Fixer/ModeClip.swift Fixer/PermissionGuide.swift \
    $OBJS -lc++ -o "$OBJ/SmartZhuyin"
  BINS="$BINS $OBJ/SmartZhuyin"
done
lipo -create $BINS -output "$OUT/Contents/MacOS/SmartZhuyin"
cp LICENSE.txt THIRD-PARTY-NOTICES.txt Fixer/clips/ime.mp4 Fixer/clips/fix.mp4 "$OUT/Contents/Resources/"

# 智慧輸入法包在 App 裡，使用者選了才安裝；詞庫兩邊共用同一份
HELPER="$OUT/Contents/Helpers/SmartZhuyin.app"
cp -R "$IME" "$HELPER"
cp LICENSE.txt THIRD-PARTY-NOTICES.txt "$HELPER/Contents/Resources/"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" -c "Set :CFBundleVersion $BUILD" "$HELPER/Contents/Info.plist"
ln -s ../Helpers/SmartZhuyin.app/Contents/Resources/data.txt "$OUT/Contents/Resources/data.txt"

ICONSET="$WORK/AppIcon.iconset"
rm -rf "$ICONSET"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s Fixer/AppIcon.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) Fixer/AppIcon.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$OUT/Contents/Resources/AppIcon.icns"

cat > "$OUT/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>org.smartzhuyin.app</string>
  <key>CFBundleName</key><string>智慧注音</string>
  <key>CFBundleDisplayName</key><string>智慧注音</string>
  <key>CFBundleExecutable</key><string>SmartZhuyin</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD</string>
  <key>CFBundleDevelopmentRegion</key><string>zh-Hant</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST

# 發布版一律用固定的自簽憑證「SmartZhuyin Release」：每一版的簽署身分相同，更新後權限不會失效。
# 換憑證等於換身分，使用者要重開權限，所以找不到時直接停下，不退回臨時簽署。
# 自己編譯時依序找：這張憑證 → Apple 開發者憑證 → 臨時簽署（每次要重新授權）
find_identity() { security find-identity -p codesigning | awk -v n="$1" '$0 ~ n {print $2; exit}'; }
IDENTITY="$(find_identity '"SmartZhuyin Release"')"
if [ -z "$IDENTITY" ] && [ "$1" = "--release" ]; then
  echo "鑰匙圈裡找不到「SmartZhuyin Release」憑證，不能打包發布版"; exit 1
fi
[ -n "$IDENTITY" ] || IDENTITY="$(find_identity '"(Apple Development|Developer ID Application)')"
codesign --force --sign "${IDENTITY:--}" "$HELPER"
codesign --force --sign "${IDENTITY:--}" "$OUT"
codesign --verify --deep --strict "$OUT"
[ -n "$IDENTITY" ] || echo "（沒有簽署憑證，使用臨時簽署：每次更新後要重新打開輔助使用權限）"
echo "✔ 完成：$OUT"

if [ "$1" = "--release" ]; then
  # 檔名用英文，GitHub 會把中文檔名改掉
  rm -f "$WORK/SmartZhuyin-$VERSION.zip"
  ditto -c -k --norsrc --keepParent "$OUT" "$WORK/SmartZhuyin-$VERSION.zip"
  echo "✔ $WORK/SmartZhuyin-$VERSION.zip"
  # zip 給自動更新用，dmg 給第一次安裝用（拖進「應用程式」）
  STAGE="$WORK/dmg"
  rm -rf "$STAGE" "$WORK/SmartZhuyin-$VERSION.dmg"
  mkdir -p "$STAGE"
  ditto --norsrc "$OUT" "$STAGE/智慧注音.app"
  ln -s /Applications "$STAGE/應用程式"
  hdiutil create -quiet -volname "智慧注音" -srcfolder "$STAGE" -fs HFS+ -format UDZO "$WORK/SmartZhuyin-$VERSION.dmg"
  rm -rf "$STAGE"
  echo "✔ $WORK/SmartZhuyin-$VERSION.dmg"
elif [ "$1" != "--no-copy" ]; then
  pkill -f "/Applications/智慧注音.app/Contents/MacOS/SmartZhuyin" 2>/dev/null || true
  rm -rf "/Applications/智慧注音.app"
  cp -R "$OUT" "/Applications/智慧注音.app"
  open "/Applications/智慧注音.app"
  echo "✔ 已放到 /Applications/智慧注音.app 並開啟"
fi
