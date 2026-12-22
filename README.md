<div align="center">

<img src="Fixer/AppIcon.png" width="140" alt="智慧注音圖示">

# 智慧注音

**會自己分辨中英文的 Mac 注音輸入法。直接打字，不用切換。**

[**下載 Mac 版**](https://github.com/MCkkkjese/Mac-SmartZhuyin/releases/latest)　·　[觀看示範影片](docs/demo.mp4)　·　[安裝步驟](#安裝)

macOS 13 以上　·　Apple 晶片與 Intel　·　免費開源

<img src="docs/demo.gif" width="800" alt="示範：畫面下方顯示按了哪些鍵，直接打字，注音自動變成「我想去看海」；接著打「把iphone 給我」，英文自己留著；最後示範一鍵修正，把一串亂碼變回中文">

</div>

## 不用再想現在是中文還是英文

打字打到一半要夾一個英文單字，就得切過去、再切回來。忘了切，整句變成亂碼。

智慧注音把這一步拿掉。你只管打，它邊打邊判斷：排得成注音的變成中文，排不成的留著當英文。

<div align="center"><img src="docs/typing.png" width="760" alt="打字過程四格圖：先顯示按下的鍵與下方的注音；認出來後變成「我想去看海」；打 iphone 時下方標示英文；接著打「給我」又回到中文"></div>

文字裡先出現你按的鍵，下面那一條同步顯示對應的注音。一個字打完，就直接變成中文。

- **想打的是英文**，它卻當成注音？在變成中文之前單按一下 **Shift**，就會改成英文。
- **想換同音字**，按 **↓** 打開選字窗。
- **打完一句**，按 **Enter** 送出。

## 兩種用法，選一種

第一次打開時會問你想怎麼用，之後隨時可以在設定裡更換。

<div align="center"><img src="docs/modes.png" width="440" alt="歡迎頁「你想怎麼用？」，選項為智慧輸入法（推薦）與一鍵修正（輔助功能）"></div>

| | 智慧輸入法（推薦） | 一鍵修正（輔助功能） |
|---|---|---|
| 適合誰 | 想要從此不用切換的人 | 不想換掉原本輸入法的人 |
| 怎麼運作 | 安裝智慧注音輸入法，邊打邊判斷中英文 | 繼續用 Mac 內建或其他輸入法，打成亂碼時按快捷鍵 |
| 要做的事 | 直接打字 | 發現打錯，按 **⌃⌥Z** |

選了智慧輸入法，一樣可以用快捷鍵修正。

## 一鍵修正：已經打成亂碼也救得回來

按 **⌃⌥Z**（Control + Option + Z），亂碼就變回中文。不用先切輸入法，也不用重打。

<div align="center"><img src="docs/before-after.png" width="720" alt="輸入框裡的 xl3g fu/3jp4au/6wu0 ul4rul yji4u,4a8，按 Control Option Z 後變成「老師請問明天要交作業嗎」"></div>

沒有框選就轉整個輸入框，框選了就只轉那一段：

<div align="center"><img src="docs/whole-vs-selection.png" width="720" alt="沒有框選時，meeting e932l4au/6wu0 變成「meeting 改到明天」；只框選 ji3dj942l4xk7 時，前面的密碼 su3cl3 不動，框選的部分變成「我快到了」"></div>

轉得不對？按 **⌘Z** 就回到原本的樣子。快捷鍵可以在設定裡更換。

打得隨便一點也沒關係：

| 你打的 | 你想說的 | 為什麼難 |
|---|---|---|
| `2/jijzp5j/` | 等我五分鐘 | 聲調全部沒打 |
| `see you at 3pm vu,vu,su3` | see you at 3pm 謝謝你 | 中英夾雜，`3pm` 還帶數字 |
| `ji3m/4iphone` | 我用iphone | 中英文黏在一起，沒有空格 |
| `ji3a`（框選） | 我們 | 聲調和韻母都少打 |
| `npm install` | npm install | 本來就是英文，不該動 |

<details>
<summary>選單列的符號代表什麼？</summary>

智慧注音平常在選單列顯示「ㄓ」圖示，按住 ⌘ 可以拖到你喜歡的位置。按下快捷鍵後會閃一下結果：

- **✓** 轉好了
- **–** 沒有找到需要轉的注音
- **⚠** 沒辦法處理，例如沒有開權限，或游標不在輸入框裡

</details>

## 為什麼這樣設計

### 看得到它在想什麼

自動判斷最怕猜錯了你卻不知道。所以文字裡先保留你按的鍵，下面同步顯示它讀到的注音；判斷成英文時，也會標上「英文」。

### 靠注音規則判斷

注音有固定的順序：聲母、介音、韻母，最後是聲調。`iphone` 打到 `ip` 就排不成一個音，所以它馬上知道這是英文，不必等你打完。

### 不確定，就不動

一鍵修正時，把對的改錯比沒改更煩人。動手之前，它會先看這是不是英文單字、常見縮寫或網址，再看轉出來像不像真的中文。過不了關就原封不動留著。你自己框選的文字例外，它會放膽去猜。

### 你教過的詞，它也會

Mac 內建注音已經記得你常打的人名和用語，智慧注音會直接沿用，不用從頭教起。它只讀取、不修改，不想用也可以關掉。

## 安裝

1. 到[下載頁](https://github.com/MCkkkjese/Mac-SmartZhuyin/releases/latest)下載 `SmartZhuyin-2.1.dmg`，打開後把「智慧注音」拖進「應用程式」。
2. 打開它。這個版本沒有經過 Apple 公證，macOS 第一次會擋下來：到「系統設定 → 隱私權與安全性」往下捲，按「強制打開」。
3. 跟著歡迎頁打開「輔助使用」權限，再選擇用法。
4. 選了智慧輸入法，系統會問要不要啟用「智慧注音」，按「允許」就會自動切換過去。沒有出現的話，按「再試一次」，或到「系統設定 → 鍵盤 → 輸入方式 → 編輯」，按「＋」，在「繁體中文」裡加入「智慧注音」。

<div align="center"><img src="docs/settings.png" width="420" alt="設定視窗：最上面是圖示、名稱和 GitHub 連結，下面是使用方式、修正快捷鍵、登入時自動開啟、試試看"></div>

**更新**：智慧注音每天檢查一次新版本，自動下載。下載好後，選單列的選單會出現「更新到新版並重新開啟」，按一下就完成。設定裡可以關掉。更新後如果快捷鍵沒反應，請到「輔助使用」重新打開智慧注音。

**從 2.0 升級**：2.0 還沒有自動更新，這一次請手動下載，用新版取代舊版。

**移除**：打開設定，按「移除智慧注音…」，輸入法、詞庫資料夾和登入項目會一併清掉。

## 隱私

- 打字和轉換都在你的 Mac 上完成，你打的內容不會傳到任何地方。
- 唯一的連線是到 GitHub 檢查和下載新版本，關掉「自動更新」就不會自動連線。
- 一鍵修正只在你按下快捷鍵時讀取輸入框的文字，而且不會儲存。過程中會借用剪貼簿，結束後放回你原本複製的內容。

## 目前的限制

- **智慧輸入法要打聲調**，一聲按空白鍵。只有一鍵修正能處理沒打聲調的文字。
- **沒打聲調時，同音字可能選錯**，像是「再／在」「回／會」。我們用 11 句日常句子測試一鍵修正，完全沒打聲調時大約九成的字正確。
- **一鍵修正貼回去的是純文字**，粗體、顏色等格式不會保留；沒有框選時，一次最多處理 5000 字。
- **一鍵修正會把緊貼中文的 `mp3` 變成「允」**，因為它剛好是合法的注音（ㄩㄣˇ）。中間空一格就不會。
- 一鍵修正目前只支援標準（大千）注音鍵盤排列。

遇到判斷錯的句子，歡迎[回報](https://github.com/MCkkkjese/Mac-SmartZhuyin/issues)：按了哪些鍵、想打什麼、結果變成什麼。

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
| `Fixer/*.swift` | App 本體：歡迎頁、設定、快捷鍵、安裝輸入法、自動更新 |
| `Source/Smart/SmartDetector.h` | 智慧輸入法邊打邊判斷中英文的規則 |
| `Source/Smart/SmartSync.swift` | 同步 Mac 內建注音學過的詞 |
| `Source/`、`Packages/` | 智慧輸入法本體，以小麥注音為基礎修改 |
| `Manager/` | 早期的管理工具，已由 App 取代 |

## 致謝

智慧注音站在[**小麥注音 McBopomofo**](https://github.com/openvanilla/McBopomofo) 的肩膀上。輸入法本體、詞庫與語言模型都來自這個專案，我們在上面加入了中英文自動判斷、注音預覽、一鍵修正和 App。感謝 Mengjuei Hsieh、Lukhnos Liu、Zonble Yang 與 OpenVanilla 社群多年的付出。

也感謝 SwiftyOpenCC、OpenCC、SQLite.swift、marisa-trie、darts-clone 與 bpmfvs 的作者。

## 授權

以 MIT 授權釋出，見 [`LICENSE.txt`](LICENSE.txt)。所有第三方元件的版權聲明收錄在 [`THIRD-PARTY-NOTICES.txt`](THIRD-PARTY-NOTICES.txt)，App 裡也附了一份。小麥注音原本的說明見 [`README.McBopomofo.markdown`](README.McBopomofo.markdown)，致謝見 [`ACKNOWLEDGEMENTS.md`](ACKNOWLEDGEMENTS.md)。
