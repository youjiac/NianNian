# 念念 NianNian

記下每個人多久該聯絡一次，到了就提醒你；不知道怎麼開口時，讓裝置上的 AI 幫你想第一句話。

![demo](media/demo.gif)

<p>
  <img src="media/store_1.png" width="240">
  <img src="media/store_2.png" width="240">
  <img src="media/store_3.png" width="240">
</p>

## 功能

- 「今天」列出該聯絡和快到期的人，圓環顯示剩幾天
- 記一筆見面、電話或訊息，倒數重新開始，還會撒彩帶
- AI 開場白與重點整理，用 Apple Foundation Models 在裝置上執行，不需要 API key
- 「回顧」用 Swift Charts 畫每月聯絡次數與關係分布
- 帳號密碼登入，各帳號的資料分開
- 介面支援繁體中文與英文

<img src="media/en_today.png" width="240">

## 期末作業需求對照（海大 SwiftUI iOS #261）

| 需求 | 做法 | 檔案 |
|---|---|---|
| AI 功能 | Foundation Models 產生開場白、整理重點 | `AIHelper.swift` |
| 登入 | 帳號＋密碼（雜湊後存入 SwiftData） | `AuthView.swift`、`Models.swift` |
| SwiftData | `Account`、`Person`、`Interaction` 三個 `@Model` | `Models.swift` |
| TipKit | `AddPersonTip`、`LogTip`、`AITip` | `Tips.swift` |
| SPM 第三方套件 | [ConfettiSwiftUI](https://github.com/simibac/ConfettiSwiftUI) | `project.yml`、`PersonDetailView.swift` |
| 多國語言 | String Catalog，zh-Hant＋en | `Localizable.xcstrings` |
| 特別功能 | Swift Charts | `StatsView.swift` |

## 建置

- Xcode 26 以上，iOS 26.0 以上
- AI 功能需要支援 Apple Intelligence 且已開啟的裝置；不支援時改顯示一行提示，其他功能照常
- 直接開 `NianNian.xcodeproj`，第一次會自動下載 ConfettiSwiftUI
- 要重新產生專案：`brew install xcodegen && xcodegen generate`
- UI 測試：選 `NianNian` scheme 按 ⌘U

### 示範資料

在 scheme 的 Arguments 加上 `-seedDemo`，啟動時會建立示範帳號與 6 位聯絡人並直接登入：

- 帳號：`demo`
- 密碼：`demo1234`

加 `-resetData` 會先清空所有資料。這兩個參數只用在測試與展示，一般啟動不會有任何影響。

---

本專案由作者與 AI（Claude）協作開發。
