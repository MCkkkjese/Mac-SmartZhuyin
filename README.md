# Mac 智慧注音（SmartZhuyin）

<img src="Fixer/AppIcon.png" width="128" alt="智慧注音圖示">

忘了切輸入法，打出一串 `su3cl3`？按一下快捷鍵，它就變成「你好」。

智慧注音是常駐在 macOS 選單列的小 App，**不會取代你原本的輸入法**，在大部分可以打字的 App 裡都能用。

## 怎麼用

預設快捷鍵是 **⌃⌥Z**（Control + Option + Z），可以在設定裡改。

- **有框選文字**：只轉框起來的那一段，判斷比較積極。
- **沒有框選**：轉整個輸入框，正常的英文會保留。

| 打出來的 | 轉換後 | |
|---|---|---|
| `su3cl3` | 你好 | 完整注音 |
| `sucl` | 你好 | 沒打聲調 |
| `ji3a`（框選） | 我們 | 缺韻母、缺聲調 |
| `ji3m/4iphone` | 我用iphone | 中英黏在一起 |
| `meeting at 3pm` | meeting at 3pm | 英文不動 |

轉錯了按 ⌘Z 還原，剪貼簿會自動恢復成原本的內容。選單列的「ㄓ」會短暫顯示結果：✓ 已修正、– 沒有需要修正的、⚠ 沒辦法處理。

## 安裝（從原始碼編譯）

需要 macOS 13 以上與 Xcode。

```bash
git clone https://github.com/MCkkkjese/Mac-SmartZhuyin.git SmartZhuyin
```

```bash
SmartZhuyin/Fixer/build_fixer_app.sh
```

腳本會編譯「智慧注音.app」、放進 `/Applications` 並打開。第一次使用要到「系統設定 → 隱私權與安全性 → 輔助使用」打開「智慧注音」，它才能替你複製和貼上文字。之後登入時會自動開啟，可以在設定裡關掉。

鑰匙圈裡有 Apple 開發者憑證的話，腳本會用它簽署，更新後權限仍然有效；沒有的話，每次重新編譯都要重新授權。

移除：打開智慧注音的設定，按「移除智慧注音…」。

## 已知限制

- 沒打聲調時，同音字只能靠詞庫猜，例如「再／在」「回／會」可能選錯。
- 只打聲母時可能的詞太多，結果是最常用的那個，不一定是你要的。
- 緊貼中文的 `mp3` 會變成「允」（ㄩㄣˇ 是合法讀音），空一格就不會。
- 貼回去的是純文字，原本的粗體、顏色等格式不會保留。
- 沒有框選時最多處理 5000 字，避免不小心動到整份文件。

## 隱私

所有轉換都在你的電腦上完成，不會連線。App 會讀取（不修改）Mac 內建注音學過的詞來改善選字，存在 `~/Library/Application Support/SmartZhuyin/`，可以在設定裡關閉。

## 專案結構

| 路徑 | 說明 |
|---|---|
| `Fixer/LooseDecoder.*` | 寬鬆解碼：允許缺聲調、缺韻母，用詞庫機率選出最可能的中文 |
| `Fixer/ZhuyinFix.*` | 判斷哪些片段是注音、哪些是英文 |
| `Fixer/zhuyin_api.*` | 給 Swift 用的 C 介面 |
| `Fixer/*.swift` | App 本體：快捷鍵、讀取與貼回文字、設定視窗 |
| `Fixer/make_icon.swift` | 產生圖示 |
| `Source/Smart/SmartSync.swift` | 同步 Mac 內建注音學過的詞 |
| `Source/`、`Packages/` | 小麥注音原始碼，提供詞庫與語言模型 |
| `Manager/`、`Source/Smart/SmartDetector.h` | 舊方案：會自動判斷中英文的獨立輸入法，已停止開發 |

## 測試

```bash
Fixer/run_tests.sh
```

## 授權與致謝

本專案 fork 自 [openvanilla/McBopomofo](https://github.com/openvanilla/McBopomofo)（小麥注音），沿用 MIT 授權（見 `LICENSE.txt`）。小麥注音原本的說明見 [`README.McBopomofo.markdown`](README.McBopomofo.markdown)，致謝見 `ACKNOWLEDGEMENTS.md`。
