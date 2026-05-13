# 知识整理助手 — 设计文档

## 概述

多平台内容知识整理工具。通过链接抓取微信公众号、抖音、B站的内容（文章/视频），利用 AI 大模型自动提炼整理为结构化知识笔记，存入本地知识库，并支持基于知识库的问答。

## 技术栈

| 层 | 技术 |
|---|---|
| 移动端 | Flutter + Riverpod |
| 后端 API | Python FastAPI |
| AI 处理管线 | LangChain (Python) |
| 内容获取 | MCP Server (Python FastMCP) |
| 视频音频转文字 | whisper.cpp（本地运行）|
| 大模型 | OpenAI / Claude API（用户自行配置 Key） |
| 本地存储 | SQLite + 本地文件系统 |
| 密码安全 | flutter_secure_storage |

## 整体架构

```
┌──────────────────────────────────────────────────────────────────┐
│                    Flutter App（移动端）                          │
│  平台选择 → 粘贴链接 → 展示进度 → 查看笔记 → 问答                │
└──────────────────────────┬───────────────────────────────────────┘
                           │ HTTP REST
┌──────────────────────────▼───────────────────────────────────────┐
│               Python FastAPI 后端（统一后端服务）                   │
│                                                                  │
│  ┌─────────────┐  ┌──────────────┐  ┌─────────────────────────┐  │
│  │ MCP 客户端   │  │ LangChain    │  │ 知识库管理               │  │
│  │ (调用各平台  │  │ 管线         │  │ (文件读写 + SQLite)      │  │
│  │  MCP Server) │  │             │  │                         │  │
│  └──────┬──────┘  └──────────────┘  └─────────────────────────┘  │
│         │                                                       │
└─────────┼───────────────────────────────────────────────────────┘
          │ MCP 协议 (stdio/SSE)
┌─────────▼───────────────────────────────────────────────────────┐
│                    MCP Servers（内容获取）                        │
│                                                                  │
│  ┌──────────────────┐  ┌────────────┐  ┌──────────────┐         │
│  │ 微信公众号 MCP    │  │ 抖音 MCP   │  │ B站 MCP      │         │
│  │ fetch_article    │  │ fetch_vid  │  │ fetch_video  │         │
│  │                  │  │ eo         │  │ /article     │         │
│  └──────────────────┘  └────────────┘  └──────────────┘         │
└──────────────────────────────────────────────────────────────────┘
```

**为什么这样设计：** Flutter 无法直接调用 MCP Server（MCP 是面向 LLM 客户端的协议），所以中间加一层 FastAPI 作为桥梁。Flutter 只跟 FastAPI 通信（HTTP REST），FastAPI 内部再通过 MCP 协议调用各平台的内容获取服务。

## 用户流程

```
密码锁 → 平台选择 → 知识库首页 → 粘贴链接 → 处理进度 → 文章详情
                         → 问答界面
                         → 设置页 (API Key / 密码修改)
```

## 页面结构

### 1. 密码锁页
- App 启动时显示
- 使用 flutter_secure_storage 安全存储密码
- 首次使用需设置密码，后续输入密码进入

### 2. 平台选择页
- 三个平台卡片按钮，带图标和名称：
  - 📘 **微信公众号** — 文章+图片
  - 🎵 **抖音** — 视频（转文字）
  - 📺 **B站** — 视频/专栏（转文字）
- 当前选中平台高亮显示
- 点击「确认」进入知识库首页

### 3. 知识库首页
- 已处理的所有文章列表（卡片式）
- 每张卡片显示：标题、来源图标、日期、摘要预览、标签
- 底部导航栏：[知识库] [问答] [设置]
- 右下角悬浮「+」按钮 → 跳转粘贴链接页

### 4. 粘贴链接页
- 顶部显示当前选中的平台
- URL 输入框
- 「解析」按钮 → 调后端 API 获取内容
- 展示解析结果：标题、封面、简介预览
- 「开始整理」按钮 → 触发 LangChain 管线

### 5. 处理进度页
- 分步状态展示：
  - ⏳ 获取内容中...
  - 🔄 AI 整理中...
  - 💾 保存到知识库
- 各步骤显示详细状态文字（如"正在下载视频/提取音频/转文字"）
- 出错时显示错误信息和「重试」按钮
- 支持「取消」按钮中断处理

### 6. 文章详情页
- AI 整理后的 Markdown 渲染展示（使用 flutter_markdown）
- 板块结构：核心观点 / 金句摘录 / 个人思考 / 行动项
- 底部操作：「查看原文」/「重新整理」（重新整理覆盖旧版本）

### 7. 问答界面
- 聊天式交互，对话按 session 分组
- 用户提问 → 后端全文搜索 → LLM 基于检索结果回答
- 无结果时告知"知识库中未找到相关内容"（防止 LLM 幻觉）
- 对话记录保存

### 8. 问答流式响应

Q&A 推荐使用 SSE 流式端点，大模型逐 token 输出，Flutter 端逐步展示到界面上。同步端点用于不支持 SSE 的调试场景。

### 9. 设置页
- API Key 配置（输入保存，密码模式显示）
- 已选平台切换
- 修改密码
- 数据导出 / 清空知识库
- 关于 / 版本信息

## Flutter 组件覆盖清单（期末作业技术要求）

每个组件在 App 中对应的使用位置：

| 组件/特性 | 使用位置 |
|---|---|
| **Row** | 平台选择页 — 三个平台卡片横向排列 |
| **Column** | 几乎所有页面 — 垂直布局主体 |
| **Flex / Expanded** | 文章详情页 — 自适应排版；处理进度页 — 状态项等分布局 |
| **页面导航 (Navigator)** | 全 App 页面跳转（密码锁 → 首页 → 粘贴链接 → 处理页 → 详情） |
| **Drawer** | 知识库首页侧边栏 — 显示平台切换、数据统计、导出入口 |
| **文本组件 (Text)** | 全 App — 标题、内容、标签 |
| **容器组件 (Container)** | 文章卡片、平台卡片、状态卡片 |
| **图像组件 (Image)** | 文章封面图、平台图标 |
| **按钮 (ElevatedButton / TextButton / IconButton)** | 操作按钮、悬浮 "+" 按钮、导航按钮 |
| **列表 (ListView)** | 知识库首页文章列表、问答历史列表 |
| **输入框 (TextField)** | 粘贴链接页 URL 输入、问答页提问输入、设置页 API Key 输入 |
| **对话框 (AlertDialog)** | 确认删除文章、清空知识库确认、错误提示 |
| **事件监听 (GestureDetector)** | 文章卡片点击跳转、列表项长按删除 |
| **Theme** | 全局主题定义（配色、字体、暗色/亮色模式） |
| **动画 (AnimatedContainer / Hero / FadeTransition)** | 文章列表项入场动画、页面切换过渡、处理进度状态切换动效 |
| **交互反馈 (SnackBar / InkWell)** | 操作成功/失败提示、按钮涟漪效果 |

## Flutter 状态管理（Riverpod）

```
articlesProvider           → 文章列表状态
currentPlatformProvider    → 当前选中平台
processingStateProvider    → 处理进度状态（idle/processing/done/error）
qaSessionProvider          → 当前问答 session
settingsProvider           → 设置项
```

跨页面通信场景：
- 处理页完成后 → 自动刷新首页文章列表
- 新文章添加后 → 首页列表更新
- 问答中检索知识库 → 读取最新的 SQLite 数据

## 后端 API 设计（FastAPI）

### 内容操作

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/fetch` | 解析 URL，返回标题/封面/简介 |
| POST | `/api/process` | 开始整理：获取内容 → AI 整理 → 保存 |
| GET | `/api/process/{id}/status` | 查询处理进度（SSE 推送） |
| POST | `/api/process/{id}/cancel` | 取消处理 |

### 知识库操作

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/articles` | 获取文章列表 |
| GET | `/api/articles/{id}` | 获取文章详情 |
| GET | `/api/articles/{id}/raw` | 获取原文 Markdown |
| DELETE | `/api/articles/{id}` | 删除文章 |

### 问答操作

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/qa/ask` | 提问，返回回答（同步模式）|
| GET | `/api/qa/ask/stream` | 提问，流式返回（SSE，推荐）|
| GET | `/api/qa/history` | 问答历史列表 |

### 设置操作

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/settings` | 获取设置 |
| POST | `/api/settings` | 保存设置 |

## MCP Server 设计

三个独立的 MCP Server，分别负责各平台的内容获取，按 MCP 协议实现，供后端 FastAPI 调用。

### Server：content_wechat（微信公众号）

| 工具 | 输入 | 输出 |
|---|---|---|
| `fetch_article` | URL | 标题、作者、日期、正文 Markdown、封面图 |

### Server：content_douyin（抖音）

| 工具 | 输入 | 输出 |
|---|---|---|
| `fetch_video_info` | URL | 标题、作者、视频下载地址、简介 |
| `extract_audio` | 视频文件 | 音频文件路径（用于后续转文字）|

### Server：content_bilibili（B站）

| 工具 | 输入 | 输出 |
|---|---|---|
| `fetch_video` | URL | 标题、简介、视频/音频流 |
| `fetch_article` | 专栏 URL | 标题、正文 Markdown |
| `get_subtitle` | BV号 | 已有字幕（如果有）|

## LangChain 处理管线

### 管线 1：内容摄入 (Ingest)

```
平台链接 → FastAPI 调对应 MCP Server → 获取内容
  ├── 公众号 → 直接转 Markdown
  ├── 抖音   → 下载视频 → 提取音频 → Whisper 转文字
  └── B站   → 有字幕取字幕 / 无字幕走音频转文字
       ↓
LangChain HTML 清洗 → 转 Markdown → 存 raw/{平台}/{日期}-{标题}.md
```

### 管线 2：AI 整理 (Organize)

```
raw/ 原文 Markdown → 分段（控制 token 长度）
    ↓
调用大模型，按提示词输出结构化笔记
    ↓
存 wiki/碎片笔记/{平台}/{日期}-{标题}-整理版.md
```

整理提示词模板：

```
你是一个知识整理助手。请基于以下文章/视频内容，输出结构化知识笔记：

## 核心观点（3-5条）
## 金句摘录
## 个人思考/启发
## 行动项

内容原文：
{文章/转录内容}
```

### 管线 3：问答 (Query)

后端数据库同时存储文章的 Markdown 文件和 `content` 字段（供 FTS5 索引）。搜索时查 FTS5 索引，不走文件系统。

```
用户提问
    ↓
SQLite FTS5 全文搜索 articles_fts → 检索相关段落
    ↓
if 无命中:
    返回 "知识库中未找到相关内容"
else:
    命中段落 + 问题 → 拼 prompt → 调大模型 → 流式回答（SSE）
```

## 数据模型

> **FTS5 说明**：本系统采用 SQLite FTS5 外部内容表模式。AI 整理完成后，笔记正文会同时存入 `content` 字段（供 FTS5 索引），Markdown 文件则写入文件系统供展示和导出。搜索时查 FTS5 索引，不走文件系统。

```sqlite
-- 文章表
CREATE TABLE articles (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  author TEXT,
  source TEXT NOT NULL,      -- 'wechat' / 'douyin' / 'bilibili'
  source_url TEXT UNIQUE NOT NULL,
  content TEXT,              -- 整理后的完整内容（供 FTS5 索引）
  summary TEXT,              -- AI 生成的摘要，首页预览用
  raw_path TEXT,             -- raw/ 文件路径
  wiki_path TEXT,            -- wiki/ 文件路径
  tags TEXT,                 -- 逗号分隔
  status TEXT DEFAULT 'done',-- 'processing' / 'done' / 'failed'
  error_msg TEXT,            -- 失败时的错误信息
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME        -- 重新整理时更新
);

-- FTS5 全文索引（外部内容表模式，关联 articles.content）
CREATE VIRTUAL TABLE articles_fts USING fts5(
  title, content,
  content=articles, content_rowid=id
);

-- 触发器：自动同步 FTS5 索引
CREATE TRIGGER articles_ai AFTER INSERT ON articles BEGIN
  INSERT INTO articles_fts(rowid, title, content)
  VALUES (new.id, new.title, new.content);
END;

CREATE TRIGGER articles_ad AFTER DELETE ON articles BEGIN
  INSERT INTO articles_fts(articles_fts, rowid, title, content)
  VALUES ('delete', old.id, old.title, old.content);
END;

CREATE TRIGGER articles_au AFTER UPDATE OF content ON articles BEGIN
  INSERT INTO articles_fts(articles_fts, rowid, title, content)
  VALUES ('delete', old.id, old.title, old.content);
  INSERT INTO articles_fts(rowid, title, content)
  VALUES (new.id, new.title, new.content);
END;

-- 问答会话表
CREATE TABLE qa_sessions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT,                 -- 自动从第一条消息生成
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 问答消息表
CREATE TABLE qa_messages (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id INTEGER NOT NULL,
  role TEXT NOT NULL,          -- 'user' / 'assistant'
  content TEXT NOT NULL,
  ref_articles TEXT,           -- 引用到的文章 ID 列表（JSON）
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (session_id) REFERENCES qa_sessions(id)
);

-- 设置表
CREATE TABLE settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
```

## MVP 裁剪清单

| 功能 | 状态 | 说明 |
|---|---|---|
| 微信公众号抓取 | ✅ 做 | trafilatura 解析 HTML |
| 抖音视频抓取+转文字 | ✅ 做 | Whisper 音频转文字 |
| B站视频/专栏抓取+转文字 | ✅ 做 | 优先取已有字幕 |
| 平台选择页 | ✅ 做 | 三个平台卡片选择 |
| MCP Tools 选择（后端） | ✅ 做 | FastAPI 按平台路由到对应 MCP Server |
| AI 整理 | ✅ 做 | 核心观点/金句/思考/行动项 |
| App 密码锁 | ✅ 做 | flutter_secure_storage |
| API Key 设置 | ✅ 做 | |
| 知识库列表 | ✅ 做 | SQLite 存储 |
| 文章详情 | ✅ 做 | flutter_markdown 渲染 |
| Q&A 问答 | ✅ 做 | 全文搜索 + LLM |
| 视频下载与处理 | ✅ 做 | 抖音/B站都涉及 |
| 后端 FastAPI 接口 | ✅ 做 | Flutter 的统一桥梁 |
| Obsidian 写入 | ❌ 砍掉 | 后续迭代 |
| 知识卡片拆分 | ❌ 砍掉 | 后续迭代 |
| 专题研究模式 | ❌ 砍掉 | 后续迭代 |

## 部署说明（MVP 阶段）

**Flutter ←→ 后端拓扑：** MVP 阶段 Flutter App 和后端 FastAPI 运行在同一台电脑上。Flutter 连接 `http://localhost:8000`。移动端真机调试时改为局域网 IP。

**MCP Server 生命周期：** MVP 阶段用户需手动启动三个 MCP Server（每个终端窗口运行一个）：

```bash
# 终端 1
cd mcp_servers/content_wechat && python server.py

# 终端 2
cd mcp_servers/content_douyin && python server.py

# 终端 3
cd mcp_servers/content_bilibili && python server.py

# 终端 4（后端）
cd backend && uvicorn main:app --reload
```

FastAPI 后端通过 `asyncio.create_subprocess_exec` 自动管理 MCP Server 子进程（启动时拉起，退出时清理）。如果手动启动更方便，也可通过 `MCP_MANUAL=true` 环境变量关闭自动管理。

**Whisper 方式：** 使用 **whisper.cpp**（本地运行），完全免费，CPU 即可运行。后端 FastAPI 通过 `subprocess` 调用 whisper.cpp CLI。处理流程：抖音/B站 MCP Server 下载视频并提取音频保存到本地文件系统 → 后端读取音频文件 → 调用 whisper.cpp 转文字。Flutter 全程不接触音频文件。

**API Key 安全：** 用户配置的 API Key 存入 SQLite 时明文存储（个人工具可接受）。建议后续用 `cryptography.fernet` 做对称加密，密钥从系统 Keychain 派生。

**并发处理：** MVP 阶段一次只允许处理一个任务。用户提交新任务时若已有任务在处理，提示"请等待当前任务完成"。

## 项目结构

```
knowledge_organizer/
├── flutter_app/                        # Flutter 移动端
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app.dart                    # 路由 + Riverpod Provider 配置
│   │   ├── models/
│   │   │   ├── article.dart
│   │   │   └── chat_message.dart
│   │   ├── providers/                  # Riverpod 状态管理
│   │   │   ├── articles_provider.dart
│   │   │   ├── platform_provider.dart
│   │   │   ├── processing_provider.dart
│   │   │   └── settings_provider.dart
│   │   ├── services/
│   │   │   ├── api_service.dart        # 调用后端 FastAPI（主数据源）
│   │   │   ├── auth_service.dart       # 密码管理
│   │   │   └── local_db_service.dart   # 本地缓存（离线浏览用，后端为主数据源）
│   │   ├── screens/
│   │   │   ├── lock_screen.dart
│   │   │   ├── platform_select_screen.dart
│   │   │   ├── home_screen.dart
│   │   │   ├── add_link_screen.dart
│   │   │   ├── processing_screen.dart
│   │   │   ├── article_detail_screen.dart
│   │   │   ├── qa_screen.dart
│   │   │   └── settings_screen.dart
│   │   └── widgets/
│   │       ├── article_card.dart
│   │       ├── platform_card.dart
│   │       └── markdown_viewer.dart
│   └── pubspec.yaml
│
├── backend/                            # Python 后端（FastAPI）
│   ├── main.py                         # 入口 + 路由注册
│   ├── config.py                       # 配置
│   ├── requirements.txt
│   ├── routers/
│   │   ├── fetch.py                    # /api/fetch
│   │   ├── process.py                  # /api/process 含 SSE 进度推送
│   │   ├── articles.py                 # /api/articles
│   │   ├── qa.py                       # /api/qa
│   │   └── settings.py                 # /api/settings
│   ├── services/
│   │   ├── mcp_client.py               # 调用各 MCP Server
│   │   ├── knowledge_base.py           # 文件读写 + SQLite
│   │   └── subtitle_extractor.py       # 音视频转文字
│   ├── langchain_pipelines/
│   │   ├── ingest.py                   # 内容摄入
│   │   ├── organize.py                 # AI 整理
│   │   └── query.py                    # 问答检索
│   └── prompts/
│       └── organize_prompt.py
│
├── mcp_servers/
│   ├── content_wechat/
│   │   ├── server.py
│   │   └── requirements.txt
│   ├── content_douyin/
│   │   ├── server.py
│   │   └── requirements.txt
│   └── content_bilibili/
│       ├── server.py
│       └── requirements.txt
│
├── data/                               # 本地知识库文件
│   ├── raw/                            # 原文存档
│   │   ├── wechat/
│   │   ├── douyin/
│   │   └── bilibili/
│   └── wiki/                           # AI 整理版
│       └── 碎片笔记/
│           ├── wechat/
│           ├── douyin/
│           └── bilibili/
│
└── knowledge_base.db                   # SQLite 数据库
```
