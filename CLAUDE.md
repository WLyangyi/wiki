# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目概览

**知识整理助手** — 多平台内容知识整理工具。从微信公众号/抖音/B站抓取内容，AI 自动提炼为结构化知识笔记，存入本地知识库，支持问答检索。

采用 **LLM Wiki + RAG 混合方案**：核心知识以 LLM Wiki 模式编译持久化，碎片知识通过 RAG 检索补充。

## 技术栈

| 层 | 技术 |
|---|---|
| 移动端 | Flutter + Riverpod |
| 后端 API | Python FastAPI |
| AI 管线 | LangChain (Python) |
| 内容获取 | MCP Server (FastMCP) |
| 音视频转文字 | faster-whisper (本地 CPU 运行) |
| 大模型 | OpenAI / Claude API（用户自配 Key） |
| 本地存储 | SQLite + 本地文件系统 |
| 密码安全 | flutter_secure_storage |

## 架构

```
Flutter App → HTTP REST → FastAPI 后端 → MCP Client → MCP Servers (WeChat/Douyin/Bilibili)
                                              → LangChain 管线 → LLM API
                                              → SQLite + 文件系统
```

**核心模式**：后端 FastAPI 作为 Flutter 与 MCP Server 之间的唯一桥梁。Flutter 只与 FastAPI 通信（HTTP REST），FastAPI 内部通过 MCP 协议调用各平台的内容获取服务。

## 项目结构

```
knowledge_organizer/
├── flutter_app/                    # Flutter 移动端
│   └── lib/
│       ├── main.dart
│       ├── app.dart                # 路由 + Riverpod 配置
│       ├── models/
│       ├── providers/              # Riverpod 状态管理
│       ├── services/               # API 调用 + 密码管理
│       ├── screens/                # 8 个页面
│       └── widgets/                # 可复用组件
├── backend/                        # Python FastAPI
│   ├── main.py
│   ├── routers/                    # fetch, process, articles, qa, settings
│   ├── services/                   # mcp_client, knowledge_base, subtitle_extractor
│   ├── langchain_pipelines/        # ingest, organize, query
│   └── prompts/
├── mcp_servers/                    # 各平台内容获取
│   ├── content_wechat/
│   ├── content_douyin/
│   └── content_bilibili/
└── data/                           # 本地知识库文件
    ├── raw/                        # 原文存档
    └── wiki/                       # AI 整理版
```

## 用户流程

```
密码锁 → 平台选择 → 知识库首页(文章列表 + Drawer)
  → 粘贴链接 → 处理进度页(动画展示) → 文章详情
  → 问答界面(Chat 式, 流式回答)
  → 设置页(API Key / 密码修改 / 导出)
```

## 关键文档

| 文档 | 路径 |
|---|---|
| 详细设计文档 | `docs/superpowers/specs/2026-05-13-knowledge-organizer-design.md` |
| PRD | `.claude/PRPs/prds/knowledge-organizer.prd.md` |
| 实施计划（当前阶段） | `.claude/PRPs/plans/environment-setup.plan.md` |

## 实施阶段

| # | 阶段 | 状态 |
|---|------|------|
| 1 | 环境搭建（Flutter SDK + faster-whisper + 项目初始化） | in-progress |
| 2 | 后端核心（FastAPI + 数据库 + LangChain 管线） | pending |
| 3 | Flutter 骨架（路由 + Riverpod + 页面框架） | pending |
| 4 | MCP Servers（3 个平台） | pending |
| 5 | Flutter 页面实现（所有组件 + 动画） | pending |
| 6 | 前后端联调 | pending |
| 7 | 收尾优化 | pending |

Phase 2 和 Phase 3 可并行开发。Phase 5 和 Phase 6 可并行开发。

## 开发命令

### Python 后端
```bash
cd knowledge_organizer/backend
pip install -r requirements.txt
uvicorn main:app --reload              # 开发服务器
uvicorn main:app --host 0.0.0.0 --port 8000  # 局域网访问
```

### Flutter
```bash
cd knowledge_organizer/flutter_app
flutter pub get                        # 安装依赖
flutter analyze                        # 代码分析
flutter run                            # 运行（连接设备/模拟器）
flutter build apk --debug              # 构建 Android APK
flutter run -d chrome                  # Web 模式运行
```

### 其他
```bash
python -c "from faster_whisper import WhisperModel; m = WhisperModel('tiny', device='cpu', compute_type='int8')"  # Whisper 验证
```

## 关键决策

- **faster-whisper 替代 whisper.cpp**：faster-whisper v1.2.1 已安装，CPU 上速度更快，Python 生态集成更好
- **Flutter 目标平台**：MVP 阶段以 Android 为主，Web 模式作为备选
- **LLM API**：用户自配 OpenAI / Claude API Key（不做内置）
- **串行处理**：一次只处理一个内容获取+整理任务
- **数据存储**：SQLite FTS5 做全文搜索，文件系统存放原始/整理后的 Markdown
