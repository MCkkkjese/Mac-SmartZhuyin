<div align="center">

<img src="Fixer/AppIcon.png" width="140" alt="智慧注音圖示">

# 智慧注音

**打成亂碼？按一下就變回中文。**

[**下載 Mac 版**](https://github.com/MCkkkjese/Mac-SmartZhuyin/releases/latest)　·　[觀看示範影片](docs/demo.mp4)　·　[安裝步驟](#安裝)

macOS 13 以上　·　Apple 晶片與 Intel　·　免費開源

<img src="docs/demo.gif" width="800" alt="示範：在文字編輯裡打出 ji3au/6wu0…，按 Control Option Z 後變成「我明天下午三點要開會」">

</div>

## 這個畫面，你一定看過

手指飛快打完一整句，抬頭一看，全是亂碼。又忘了切輸入法。

<div align="center"><img src="docs/before-after.png" width="720" alt="輸入框裡的 xl3g fu/3jp4au/6wu0 ul4rul yji4u,4a8，按 Control Option Z 後變成「老師請問明天要交作業嗎」"></div>

其實你沒打錯，每個鍵都按對了，只是電腦聽成英文。智慧注音把這串按鍵重新讀成注音，還給你原本要說的那句話。

## 怎麼用

**發現打錯，按 ⌃⌥Z**（Control + Option + Z）。就這樣，不用先切輸入法，也不用移動游標。

<div align="center"><img src="docs/whole-vs-selection.png" width="720" alt="沒有框選時，meeting e932l4au/6wu0 變成「meeting 改到明天」；只框選 ji3dj942l4xk7 時，前面的密碼 su3cl3 不動，框選的部分變成「我快到了」"></div>

轉得不對？按 **⌘Z** 就回到原本的樣子。

想換一組快捷鍵，從「應用程式」再點一次智慧注音，就會打開設定。

<details>
<summary>選單列的符號代表什麼？</summary>

智慧注音平常在選單列顯示「ㄓ」圖示，按住 ⌘ 可以拖到你喜歡的位置。按下快捷鍵後會閃一下結果：

- **✓** 轉好了
- **–** 沒有找到需要轉的注音
- **⚠** 沒辦法處理，例如沒有開權限，或游標不在輸入框裡

</details>

## 打得隨便一點也沒關係

| 你打的 | 你想說的 | 為什麼難 |
|---|---|---|
| `2/jijzp5j/` | 等我五分鐘 | 聲調全部沒打 |
| `see you at 3pm vu,vu,su3` | see you at 3pm 謝謝你 | 中英夾雜，`3pm` 還帶數字 |
| `ji3m/4iphone` | 我用iphone | 中英文黏在一起，沒有空格 |
| `ji3a`（框選） | 我們 | 聲調和韻母都少打 |
| `npm install` | npm install | 本來就是英文，不該動 |

## 為什麼這樣設計

### 你的輸入法，不用換

選字習慣、標點、快捷鍵，都是你花很多年養成的。為了偶爾忘記切換就換掉整套輸入法，並不划算。所以智慧注音只做一件事：在你需要的那一刻出現，做完就退到一旁。

### 讀整句，不是逐字猜

`sucl` 可以拆出好幾種讀音，單看哪一個都有可能。智慧注音會把所有切法和讀音排開，用詞庫裡的使用機率比較，挑出整句最合理的組合，所以得到的是「你好」。少打聲調也能懂，就是靠這個方法。

### 不確定，就不動

把對的改錯，比沒改更煩人。動手之前，它會先看這是不是英文單字、常見縮寫或網址，再看轉出來像不像真的中文。過不了關就原封不動留著。

你自己框選的文字例外。既然你已經指給它看了，它就會放膽去猜。

### 你教過的詞，它也會

Mac 內建注音已經記得你常打的人名和用語，智慧注音會直接沿用，不用從頭教起。它只讀取、不修改，不想用也可以關掉。

### 借用剪貼簿，用完還你

轉換時會借用一下剪貼簿，結束後放回你原本複製的內容。沒有框選時，一次最多處理 5000 字，避免不小心改到整份文件。

<div align="center"><img src="docs/settings.png" width="420" alt="設定視窗：快捷鍵、登入時自動開啟、試試看、常用詞同步"></div>

<p align="center">設定裡的「試試看」可以先輸入一串按鍵，看看會變成什麼。</p>

## 安裝

1. 到[下載頁](https://github.com/MCkkkjese/Mac-SmartZhuyin/releases/latest)下載 `SmartZhuyin-2.0.1.zip`，解壓縮後把「智慧注音」拖進「應用程式」。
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
