# 技术架构文档

## 1. 系统概述

知识整理助手是一个多平台内容知识整理工具，支持从微信公众号、抖音、B站抓取内容，通过 AI 自动提炼为结构化知识笔记，存入本地知识库，支持问答检索。

### 1.1 核心方案：LLM Wiki + RAG 混合

系统采用两种互补的知识存储与检索策略：

| 策略 | 适用场景 | 技术实现 |
|------|----------|----------|
| **LLM Wiki** | 核心、结构化的知识内容 | AI 整理为 Markdown 文件，按分类持久化到文件系统，编译索引 |
| **RAG** | 碎片化、临时性内容 | 向量化存储 + 语义检索，作为 LLM Wiki 的补充 |

**工作流程**：新内容摄入时，AI 判断内容类型——核心知识走 LLM Wiki 管线编译为结构化笔记；碎片知识走 RAG 管线向量化存入检索库。用户提问时，同时查询两种存储，合并结果后由 LLM 生成回答。

---

## 2. 系统架构

```
┌─────────────────────────────────────────────────────────────────┐
│                        Flutter App                              │
│  ┌─────────┐  ┌──────────┐  ┌──────────┐  ┌──────────────────┐ │
│  │ 密码锁   │  │ 知识库首页│  │ 处理进度  │  │ 问答界面（流式）  │ │
│  └────┬────┘  └────┬─────┘  └────┬─────┘  └────────┬─────────┘ │
│       └─────────────┴─────────────┴──────────────────┘           │
│                            │ HTTP REST                           │
│                     ┌──────┴──────┐                             │
│                     │  API Service│                             │
│                     └──────┬──────┘                             │
└────────────────────────────┼─────────────────────────────────────┘
                             │ HTTP REST
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                     FastAPI 后端                                  │
│                                                                  │
│  ┌─────────┐  ┌──────────┐  ┌──────────┐  ┌──────────────────┐ │
│  │ Routers  │  │ Services │  │LangChain │  │    SQLite +       │ │
│  │ (路由层)  │─▶│ (业务层)  │─▶│ 管线     │  │    文件系统       │ │
│  └─────────┘  └────┬─────┘  └──────────┘  └──────────────────┘ │
│                    │                                              │
│                    │ MCP Protocol                                │
│                    ▼                                              │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │                  MCP Client                               │   │
│  └──────────────────────────────────────────────────────────┘   │
└────────────────────────────┼─────────────────────────────────────┘
                             │ MCP Protocol
              ┌──────────────┼──────────────────┐
              ▼              ▼                  ▼
     ┌────────────┐ ┌────────────┐ ┌────────────────┐
     │ WeChat MCP │ │ Douyin MCP │ │ Bilibili MCP   │
     │ Server     │ │ Server     │ │ Server          │
     └────────────┘ └────────────┘ └────────────────┘
```

### 2.1 分层职责

| 层 | 职责 | 技术 |
|----|------|------|
| **表现层** | 用户交互、状态管理、UI 渲染 | Flutter + Riverpod |
| **API 网关层** | 路由分发、请求校验、CORS | FastAPI Routers |
| **业务逻辑层** | 内容获取编排、AI 处理、知识库管理 | FastAPI Services |
| **AI 管线层** | LLM 调用、文本分割、向量化、提示词管理 | LangChain |
| **数据层** | 持久化存储、全文搜索、文件管理 | SQLite + File System |
| **内容获取层** | 各平台内容抓取 | MCP Servers（FastMCP） |

---

## 3. 核心数据流

### 3.1 内容摄入流程

```
用户粘贴链接
     │
     ▼
Flutter 发送 POST /api/fetch
     │
     ▼
FastAPI 路由分发到 fetch.py
     │
     ▼
MCP Client 调用对应平台的 MCP Server
     │
     ├── WeChat Server  → 获取公众号文章 HTML → 转为 Markdown
     ├── Douyin Server  → 获取视频信息 + 下载音频
     └── Bilibili Server → 获取视频信息 + 下载音频
     │
     ▼
原始内容存入 data/raw/{platform}/{id}.md
     │
     ▼
（如果是视频）faster-whisper 转写音频为文本
     │
     ▼
LangChain 摄入管线（ingest.py）
     │
     ├── 文本分割（RecursiveCharacterTextSplitter）
     ├── 判断内容类型（核心知识 vs 碎片知识）
     │
     ├── 核心知识 → LLM Wiki管线 → 结构化 Markdown → data/wiki/
     └── 碎片知识 → RAG管线 → 向量化 → SQLite FTS5
     │
     ▼
返回处理结果给 Flutter
```

### 3.2 问答流程

```
用户输入问题
     │
     ▼
Flutter 发送 POST /api/qa 并建立 SSE 流式连接
     │
     ▼
FastAPI 接收问题
     │
     ▼
LangChain 查询管线（query.py）
     │
     ├── 1. LLM Wiki 检索：从 data/wiki/ 匹配相关文档
     ├── 2. RAG 检索：向量相似度搜索
     ├── 3. 合并结果并重排序
     │
     ▼
构建 Prompt（含检索结果 + 用户问题）
     │
     ▼
调用 LLM API（OpenAI / Claude，流式返回）
     │
     ▼
Flutter 逐字显示回答
```

---

## 4. 模块详细设计

### 4.1 Flutter 前端（表现层）

**状态管理模式**：Riverpod

```
lib/
├── main.dart                    # 应用入口
├── app.dart                     # MaterialApp + 路由表 + ProviderScope
├── models/                      # 数据模型（JSON 序列化）
│   ├── article.dart
│   ├── processing_status.dart
│   └── qa_message.dart
├── providers/                   # Riverpod Provider
│   ├── auth_provider.dart       # 密码锁状态
│   ├── article_list_provider.dart
│   ├── processing_provider.dart # 处理进度状态
│   └── qa_provider.dart         # 问答对话状态
├── services/                    # 数据层
│   ├── api_service.dart         # HTTP 调用封装
│   └── secure_storage_service.dart # 密码安全存储
├── screens/                     # 页面
│   ├── lock_screen.dart         # 密码锁（启动首屏）
│   ├── platform_select_screen.dart # 平台选择
│   ├── knowledge_home_screen.dart  # 知识库首页（文章列表 + Drawer）
│   ├── article_detail_screen.dart  # 文章详情
│   ├── processing_screen.dart      # 处理进度（动画展示）
│   ├── qa_screen.dart              # 问答界面
│   └── settings_screen.dart        # 设置页
└── widgets/                     # 可复用组件
    ├── article_card.dart
    ├── processing_animation.dart
    ├── markdown_viewer.dart     # Markdown 渲染
    └── chat_bubble.dart
```

**路由设计**：

| 路由 | 页面 | 参数 |
|------|------|------|
| `/lock` | 密码锁 | - |
| `/platforms` | 平台选择 | - |
| `/home` | 知识库首页 | - |
| `/article/:id` | 文章详情 | id |
| `/processing` | 处理进度 | url, platform |
| `/qa` | 问答 | articleId? |
| `/settings` | 设置 | - |

### 4.2 FastAPI 后端（API + 业务逻辑）

**路由设计**：

| 端点 | 方法 | 功能 |
|------|------|------|
| `/health` | GET | 健康检查 |
| `/api/fetch` | POST | 提交链接开始获取内容 |
| `/api/process` | POST | 手动触发 AI 处理 |
| `/api/articles` | GET | 获取文章列表（分页 + 筛选） |
| `/api/articles/:id` | GET | 获取单篇文章详情 |
| `/api/qa` | POST | 提交问题，流式返回回答（SSE） |
| `/api/settings` | GET/PUT | 获取/更新设置 |
| `/api/settings/password` | PUT | 修改密码 |

### 4.3 MCP Servers（内容获取层）

所有 MCP Server 使用 FastMCP（Python）实现，独立部署。

**统一接口规范**：

```python
@mcp.tool()
async def fetch_content(url: str) -> dict:
    """
    获取指定 URL 的内容
    返回: { "title": str, "content": str (Markdown), "metadata": dict }
    """
```

**各平台差异**：

| 平台 | 输入 | 输出 | 特殊处理 |
|------|------|------|----------|
| 微信公众号 | 文章链接 | 正文 Markdown + 元数据 | HTML 解析，去除广告/css |
| 抖音 | 视频链接 | 视频描述 + 音频文件路径 | 无水印视频/音频下载 |
| B站 | 视频链接 | 视频描述 + 音频/字幕文件路径 | 优先获取已有字幕 |

### 4.4 LangChain 管线（AI 层）

**ingest.py（摄入管线）**：

```
输入: 原始内容（Markdown 文本）
步骤:
  1. RecursiveCharacterTextSplitter（chunk_size=2000, overlap=200）
  2. 内容分类（LLM 判断：核心知识 / 碎片知识）
  3. 路由分发：
     - 核心知识 → summarize + organize → 写入 data/wiki/ 结构化 Markdown
     - 碎片知识 → 向量化 → 存入 SQLite FTS5
```

**organize.py（知识整理管线）**：

```
输入: 原始 Markdown 内容
步骤:
  1. LLM 提取关键信息（标题、摘要、标签、分类）
  2. 生成结构化 Markdown（带 YAML frontmatter）
  3. 关联已有知识（检测重复/相似内容）
  4. 写入 data/wiki/{分类}/{slug}.md
```

**query.py（问答管线）**：

```
输入: 用户问题 + 可选的 articleId
步骤:
  1. 同时查询 LLM Wiki 和 RAG 存储
  2. 结果融合与重排序
  3. 构建 Prompt（system prompt + 检索上下文 + 用户问题）
  4. 调用 LLM 流式返回
```

---

## 5. 数据存储设计

### 5.1 文件系统

```
data/
├── raw/                               # 原文存档
│   ├── wechat/
│   │   └── {article_id}.md            # 公众号原文 Markdown
│   ├── douyin/
│   │   ├── {video_id}.md              # 视频描述文本
│   │   └── {video_id}_transcript.md   # Whisper 转写文本
│   └── bilibili/
│       ├── {bvid}.md                  # 视频描述文本
│       └── {bvid}_transcript.md       # 字幕/Whisper 转写
│
└── wiki/                              # AI 整理版知识库
    └── 碎片笔记/                       # 按分类组织
        ├── wechat/
        │   └── {slug}.md              # 结构化 Markdown
        ├── douyin/
        │   └── {slug}.md
        └── bilibili/
            └── {slug}.md
```

**Wiki Markdown 格式**：

```markdown
---
title: 文章标题
source: wechat
source_url: https://...
created_at: 2026-05-13
tags: [标签1, 标签2]
summary: AI 生成的摘要
---

## 核心观点

...

## 关键细节

...

## 个人思考

...
```

### 5.2 SQLite 数据库

| 表名 | 用途 | 关键字段 |
|------|------|----------|
| `articles` | 文章元数据索引 | id, platform, url, title, status, created_at |
| `settings` | 应用设置键值存储 | key, value |
| `wiki_index` | Wiki 文件索引 | id, slug, category, title, tags |
| `knowledge_chunks` | RAG 碎片知识（含向量） | id, content, embedding, source_url |

SQLite FTS5 用于碎片知识的全文搜索。

---

## 6. 安全性设计

### 6.1 密码保护

- 应用启动时展示密码锁页面
- 密码使用 `flutter_secure_storage` 加密存储（利用系统级 Keychain / KeyStore）
- 后端不存储密码，Flutter 端在启动时验证
- 支持修改密码

### 6.2 API Key 管理

- OpenAI / Claude API Key 由用户自配
- Key 通过 `flutter_secure_storage` 存储
- Flutter 在 API 调用时将 Key 通过 Header 传给后端
- 后端不持久化 Key，仅内存中使用

### 6.3 CORS 策略

开发阶段允许所有来源（`allow_origins=["*"]`），生产环境需限制。

---

## 7. 技术选型理由

### 7.1 Flutter + Riverpod

- **Flutter**：跨平台（Android + Web MVP），一套代码覆盖多个平台
- **Riverpod**：相较于 Provider 更安全（编译时检查），不需要 BuildContext，测试更友好

### 7.2 FastAPI

- 原生异步支持，适合 AI 管线的流式输出（SSE）
- 自动生成 OpenAPI 文档（`/docs`），前后端联调效率高
- Pydantic 模型校验，减少数据格式错误

### 7.3 faster-whisper

- **替代 whisper.cpp 的原因**：CPU 上速度更快，Python 生态集成更好
- v1.2.1 已安装验证通过（`tiny` 模型，`int8` 量化）

### 7.4 LangChain

- 成熟的 AI 管线编排框架
- 内置文本分割、向量存储、Prompt 模板管理
- 支持多种 LLM 后端（OpenAI / Claude）切换

### 7.5 MCP 协议（Model Context Protocol）

- 标准化内容获取接口
- 各平台 Server 独立部署、独立维护
- FastMCP（Python）实现，与后端共享 Python 技术栈

### 7.6 本地 SQLite + 文件系统

- 零运维成本，无需外部数据库服务
- SQLite FTS5 提供全文搜索能力
- Markdown 文件直接可读，便于导出和备份

---

## 8. 关键决策记录

| 决策 | 选择 | 替代方案 | 理由 |
|------|------|----------|------|
| LLM Wiki + RAG | 混合方案 | 纯 RAG | 核心知识需要结构化持久化，RAG 补充碎片 |
| 串行处理 | 一次一个任务 | 并行队列 | MVP 阶段简化实现，避免并发冲突 |
| Flutter 目标平台 | Android 为主 | iOS | 无 Mac 开发环境 |
| API Key 存储 | flutter_secure_storage | 后端数据库 | 用户控制密钥，更安全 |
| 后端 ↔ MCP | MCP 协议 | 直接 HTTP | 标准化接口，独立部署维护 |

---

## 9. API 接口约定

### 9.1 统一响应格式

```json
{
  "code": 0,
  "message": "success",
  "data": { ... }
}
```

### 9.2 流式问答（SSE）

```
POST /api/qa
Content-Type: application/json

{
  "question": "什么是依赖注入？",
  "article_ids": []
}
```

响应流：

```
data: {"type": "chunk", "content": "依赖注入是一种..."}
data: {"type": "chunk", "content": "设计模式，用于..."}
data: {"type": "done"}
```

---

## 10. 相关文档

| 文档 | 路径 |
|------|------|
| 项目总览 | `CLAUDE.md` |
| PRD | `.claude/PRPs/prds/knowledge-organizer.prd.md` |
| 详细设计 | `docs/superpowers/specs/2026-05-13-knowledge-organizer-design.md` |
| 开发指南 | `docs/development-guide.md` |
