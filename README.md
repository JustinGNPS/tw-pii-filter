# 本地端敏感資訊過濾機制

面向 AI 應用場景的即時去識別化系統。在資料送往雲端 AI 之前，於本地端完成敏感資訊偵測與可逆處理，AI 回覆時自動還原，資料不經任何第三方伺服器。

## 這個專案在做什麼

現有隱私防護工具對台灣個資（身分證字號、統一編號）幾乎無法偵測。我們實測發現，多數方案在這些格式上的偵測率為 0，且無法驗證檢核碼真偽。本專案補足這個缺口。

## 兩個載體，一個核心

- **偵測核心**：規則驗證（checksum）+ 語意偵測（NER）+ 組合風險評分
- **瀏覽器擴充**：右鍵選單「隱私處理後貼上」，面向一般使用者
- **AI coding agent 防護**：API Proxy 攔截，面向開發者

## Agent Skill（Windows Beta）

`skills/privai-guard/` 提供可攜式 Agent Skill，協助受試者在 Windows 安裝、
設定、預檢並啟動 PrivAI Guard。Skill 只負責安全地編排既有安裝器與 Proxy，
不會把 API Key 包進 Skill，也不會取代本專案的偵測核心。

安裝到 Claude Code 專案範圍時，將整個資料夾複製到：

```text
.claude/skills/privai-guard/
```

之後可要求 Claude Code「使用 privai-guard 安裝並啟動防護系統」。首次下載專案、
安裝相依套件與選配語意層前，Skill 會先要求使用者確認；API Key 則由使用者直接
輸入終端機的隱藏提示，不應貼進對話。

## 團隊分工

| 角色 | 負責 |
|---|---|
| A | 規則層與系統架構 |
| B | Agent 防護與還原機制（含瀏覽器擴充的 AI 回覆還原）、一鍵啟動與打包 |
| C | 瀏覽器擴充（偵測、確認面板、遮蔽） |
| D | 語意層、組合風險評分與評估 |

## 開發規範

請先讀 [CONTRIBUTING.md](CONTRIBUTING.md)。

## 環境

- Python 3.11
- Node.js 18+
- 所有檔案讀寫明確指定 `encoding="utf-8"`
- 套件版本鎖死，不擅自升級

上游 LLM 端點與金鑰放在 repo 根目錄的 `.env`（不進 git），
`UPSTREAM_BASE_URL` 為必填、程式沒有預設值。詳見 [proxy/README.md](proxy/README.md)。

## 測試資料

`data/synthetic_pii/` 只保留**產生器**，產生出來的合成個資不進 git ——
那些身分證字號 checksum 驗得過、格式與真號無異，不適合放在公開 repo 上。
需要時照 [data/synthetic_pii/README.md](data/synthetic_pii/README.md) 跑一次即可重現同一批資料。

**本專案不含、也不接受任何真實個資。**

## 授權

[MIT](LICENSE)
