<div align="center">

<img src="Fixer/AppIcon.png" width="140" alt="智慧注音圖示">

# 智慧注音

**打成亂碼？按一下就變回中文。**

[**下載 Mac 版**](https://github.com/MCkkkjese/Mac-SmartZhuyin/releases/latest)　·　[觀看示範影片](docs/demo.mp4)　·　[安裝步驟](#安裝)

macOS 13 以上　·　Apple 晶片與 Intel　·　免費開源

<img src="docs/demo.gif" width="800" alt="示範：在文字編輯裡打出 ji3au/6wu0…，按 Control Option Z 後變成「我明天下午三點要開會」">

</div>

## 你一定遇過

打了一整句才抬頭，發現忘了切輸入法，畫面上是 `ji3au/6wu0 vu84j3n0 2u03ul4d9 cjo4`。

以前只能全部刪掉重打。現在按 **⌃⌥Z**（Control + Option + Z），它就變成「我明天下午三點要開會」。

智慧注音不是另一套輸入法。你照常用習慣的輸入法打字，它只在你按下快捷鍵時幫忙。

## 怎麼用

| 你想做的 | 操作 |
|---|---|
| 轉整個輸入框 | 直接按 **⌃⌥Z** |
| 只轉其中一段 | 框選那一段，再按 **⌃⌥Z** |
| 轉錯了，想還原 | **⌘Z** |
| 換快捷鍵、關閉自動開啟 | 從「應用程式」再點一次智慧注音 |

它平常待在選單列，圖示是「ㄓ」。按下快捷鍵後會短暫顯示結果：✓ 已轉換、– 沒有需要轉的、⚠ 沒辦法處理。

### 它看得懂這些

| 你打的 | 變成 | |
|---|---|---|
| `su3cl3` | 你好 | 完整的注音 |
| `vu,vu,su2k1;a;` | 謝謝你的幫忙 | 幾乎沒打聲調 |
| `see you at 3pm vu,vu,su3` | see you at 3pm 謝謝你 | 英文留著，只轉注音 |
| `ji3m/4iphone` | 我用iphone | 中英文黏在一起 |
| `ji3a`（框選） | 我們 | 連韻母都少打 |

## 設計細節

**不取代你的輸入法。** 換輸入法代表重新適應選字、標點和快捷鍵，所以它選擇只解決「打錯模式」這一件事，其他都不碰。

**沒打聲調也猜得到。** 它不是逐字查表，而是把一串按鍵所有可能的切法和讀音都列出來，再用詞庫的使用機率比較，選出整句最通順的那一個。`sucl` 單看有很多種讀法，放在一起最合理的就是「你好」。

**分得出英文。** 轉換前會先檢查每個字：是不是英文單字、常見縮寫、網址的一部分？轉出來像不像真的中文？只要不像就原封不動，所以 `npm install`、`github.com` 都不會被改壞。

**框選就是更明確的指示。** 沒框選時它比較保守，避免動到你的英文；你特地框起來的，它就會更積極地猜。

**學過的詞不用重教。** 它會讀取 Mac 內建注音已經學會的詞，讓你常打的人名和用語更容易選對。只讀取，不修改，也可以關掉。

**不留痕跡。** 轉換時會借用剪貼簿，完成後放回你原本複製的內容。沒框選時一次最多處理 5000 字，避免誤改整份文件。

<div align="center"><img src="docs/settings.png" width="420" alt="設定視窗：快捷鍵、登入時自動開啟、試試看、常用詞同步"></div>

設定視窗裡有「試試看」，可以先輸入按鍵看結果，再決定要不要用。

## 安裝

1. 到[下載頁](https://github.com/MCkkkjese/Mac-SmartZhuyin/releases/latest)下載 `SmartZhuyin-2.0.zip`，解壓縮後把「智慧注音」拖進「應用程式」。
2. 打開它。這個版本沒有經過 Apple 公證，macOS 第一次會擋下來：到「系統設定 → 隱私權與安全性」往下捲，按「強制打開」。
3. 到「系統設定 → 隱私權與安全性 → 輔助使用」打開「智慧注音」。它需要這個權限才能替你複製和貼上文字。

之後登入 Mac 時會自動開啟。

**更新**：用新版取代舊版。如果快捷鍵沒反應，到「輔助使用」把智慧注音移除再重新加入。

**移除**：打開設定，按「移除智慧注音…」，會一併清掉詞庫資料夾和登入項目。

## 隱私

所有轉換都在你的 Mac 上完成，App 沒有任何連網功能。只有在你按下快捷鍵時，它才會讀取輸入框的文字，而且不會儲存。

## 目前的限制

- **沒打聲調時，同音字可能選錯**，像是「再／在」「回／會」。我們用 11 句日常句子測試，完全沒打聲調時大約九成的字正確。
- **只打聲母時選擇太多**，會給出最常用的詞，不一定是你要的。
- **貼回去的是純文字**，粗體、顏色等格式不會保留。
- **緊貼中文的 `mp3` 會變成「允」**，因為它剛好是合法的注音（ㄩㄣˇ）。中間空一格就不會。
- 目前只支援標準（大千）注音鍵盤排列。

遇到轉錯的句子，歡迎[回報](https://github.com/MCkkkjese/Mac-SmartZhuyin/issues)：按了哪些鍵、想打什麼、結果變成什麼。

## 給開發者

需要 Xcode。

```bash
git clone https://github.com/MCkkkjese/Mac-SmartZhuyin.git
```

```bash
Mac-SmartZhuyin/Fixer/build_fixer_app.sh
```

會編譯、安裝到 `/Applications` 並打開。鑰匙圈裡有 Apple 開發者憑證時會用它簽署，重新編譯後權限仍然有效。執行測試：

```bash
Mac-SmartZhuyin/Fixer/run_tests.sh
```

| 路徑 | 說明 |
|---|---|
| `Fixer/LooseDecoder.*` | 列出所有切法與讀音，用詞庫機率選字 |
| `Fixer/ZhuyinFix.*` | 判斷哪些片段是注音、哪些是英文 |
| `Fixer/*.swift` | App 本體：快捷鍵、讀取與貼回文字、設定視窗 |
| `Source/Smart/SmartSync.swift` | 同步 Mac 內建注音學過的詞 |
| `Source/`、`Packages/` | 小麥注音原始碼，提供詞庫與語言模型 |
| `Manager/`、`Source/Smart/SmartDetector.h` | 早期的獨立輸入法版本，已停止開發 |

## 授權與致謝

以 MIT 授權釋出（見 `LICENSE.txt`）。詞庫與語言模型來自[小麥注音 McBopomofo](https://github.com/openvanilla/McBopomofo)，感謝 OpenVanilla 社群多年的累積。小麥注音原本的說明見 [`README.McBopomofo.markdown`](README.McBopomofo.markdown)，致謝見 `ACKNOWLEDGEMENTS.md`。
