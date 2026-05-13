# 知识整理助手

## Problem Statement

个人每日在微信公众号、抖音、B站等多个平台消费大量内容，但信息散落在各平台，无法有效沉淀和复用。手动整理耗时且难以坚持，导致"看了就忘"——知识无法积累成复利资产。

## Evidence

- 个人使用场景明确：刷到公众号文章、B站视频、抖音内容时希望一键保存+AI自动整理
- 期末作业需要覆盖 Row/Column/Navigator/Drawer/动画等 Flutter 组件
- 技术栈可行性已验证：Python 3.13.5 + FastAPI + LangChain 已就绪

## Proposed Solution

一个 Flutter 移动端 App + Python FastAPI 后端的知识整理工具，采用 **LLM Wiki + RAG 混合方案**。用户从微信公众号/抖音/B站粘贴链接，后端通过 MCP Server 获取内容，经 LangChain 管线由 LLM 自动提炼为结构化知识笔记（核心观点/金句/思考/行动项），存入本地知识库，并支持基于全文搜索的问答。知识以 LLM Wiki 三层模式（raw/wiki/schema）持久化，实现"摄入时编译，查询时检索"的混合知识管理。

## Key Hypothesis

我们相信 AI 自动整理知识笔记将帮助个人从信息碎片中持续积累可复用的知识资产。
我们会知道这是对的当用户持续使用该工具积累知识库，并在问答中反复引用已整理的知识。

## What We're NOT Building

- Obsidian 写入和双向同步 — 后续迭代
- 知识卡片拆分和隔日复习 — 后续迭代
- 专题研究模式和自动关联 — 后续迭代
- 多用户和分享功能 — 个人工具
- 云端同步和跨设备 — MVP 阶段仅本地

## Success Metrics

| Metric | Target | How Measured |
|--------|--------|--------------|
| Flutter 组件覆盖 | 全部清单组件使用到位 | 代码审查 + 演示 |
| 核心流程闭环 | 链接→抓取→整理→保存→查询→问答 | 端到端测试 |
| 支持平台数 | 3个（公众号/抖音/B站） | 各平台成功处理一条内容 |
| 问答准确 | FTS 命中时回答有引用，无命中时明确告知 | 测试 |

## Open Questions

- [ ] API Key 安全存储策略（SQLite 明文 vs 加密）
- [ ] whisper.cpp 编译和集成方式
- [ ] 三个 MCP Server 的具体实现方案（各平台的抓取可行性）

---

## Users & Context

**Primary User**
- **Who**: 个人开发者/学生，日常消费多平台内容
- **Current behavior**: 看到好内容→收藏/收藏夹吃灰/手动复制到笔记→遗忘
- **Trigger**: 刷到一篇深度公众号文章、一个有价值的技术视频
- **Success state**: 粘贴链接 → 几分钟后知识库多一篇整理好的笔记

**Job to Be Done**
当我看到一篇有价值的长文或视频时，我想一键保存并让 AI 自动提炼核心内容，以便以后能随时检索和复用这些知识。

**Non-Users**
需要团队协作的用户、需要云端多设备同步的用户、非中文内容为主的用户。

---

## Solution Detail

### Core Capabilities (MoSCoW)

| Priority | Capability | Rationale |
|----------|------------|-----------|
| Must | App 密码锁 | 隐私保护，期末评分要求 |
| Must | 平台选择页（3平台卡片） | 核心入口 |
| Must | URL 粘贴+解析 | 获取内容的第一步骤 |
| Must | AI 整理管线（LangChain） | 核心价值—自动提炼 |
| Must | 知识库列表 | 浏览已积累的知识 |
| Must | 文章详情（Markdown 渲染） | 阅读整理结果 |
| Must | Q&A 问答 | 基于知识库的检索+LLM回答 |
| Must | API Key 设置 | 用户自配 LLM |
| Should | Drawer 侧边栏 | 平台切换/统计/导出 |
| Should | 抖音视频转文字（whisper.cpp） | 视频类内容处理 |
| Should | B站字幕提取/音频转文字 | 视频类内容处理 |
| Could | 处理进度动画 | 用户体验优化 |
| Could | 列表入场动画 | 体验细节 |
| Won't | Obsidian 写入 | 后续迭代 |
| Won't | 知识卡片拆分 | 后续迭代 |
| Won't | 专题研究 | 后续迭代 |

### MVP Scope

完整实现设计文档中的所有功能（不含未来计划项目），覆盖期末作业要求的全部 Flutter 组件清单。

### User Flow

```
密码锁解锁
  → 首次？设置密码 → 选择平台（3选1）
  → 知识库首页（文章列表 + Drawer 侧边栏）
    → 点击 "+" → 粘贴链接页 → 输入 URL → 解析 → 开始整理
      → 处理进度页（分步动画展示）
        → 成功 → 跳转文章详情
        → 失败 → 显示错误 + 重试
    → 问答界面（Chat 式交互，流式回答）
    → 文章卡片点击 → 文章详情（Markdown 渲染）
    → 设置页（API Key / 密码修改 / 导出）
```

---

## Technical Approach

**Feasibility**: HIGH

**Architecture Notes**
- 后端 FastAPI 作为 Flutter 和 MCP Server 之间的唯一桥梁
- LLM Wiki 模式：`data/raw/`（原文存档） → `data/wiki/`（AI 整理版） | SQLite FTS5 做全文搜索
- 混合方案：核心知识以 LLM Wiki 方式持久化编译，问答时先 FTS5 检索再加 LLM 综合
- 一次只处理一个任务，串行执行

**Technical Risks**

| Risk | Likelihood | Mitigation |
|------|------------|------------|
| 抖音/B站抓取接口变动 | Medium | MCP Server 层隔离，接口变动只影响对应 Server |
| whisper.cpp 编译问题 | Low | 有预编译二进制可用 |
| Flutter 环境搭建 | Low | 标准 SDK 安装流程 |
| 一个月时间紧张 | Medium | MVP 功能并行开发：后端+前端+MCP 可独立推进 |

---

## Implementation Phases

| # | Phase | Description | Status | Parallel | Depends | PRP Plan |
|---|-------|-------------|--------|----------|---------|----------|
| 1 | 环境搭建 | 安装 Flutter SDK + faster-whisper + 初始化项目结构 | complete | - | - | `.claude/PRPs/reports/environment-setup-report.md` |
| 2 | 后端核心 | FastAPI 骨架 + 数据库 + API 路由 + LangChain 管线 | pending | with 3 | 1 | - |
| 3 | Flutter 骨架 | App 路由 + Riverpod 状态管理 + 页面框架 + 主题 | pending | with 2 | 1 | - |
| 4 | MCP Servers | 三个平台的内容获取 MCP Server | pending | - | 2 | - |
| 5 | Flutter 页面实现 | 所有页面具体实现 + 组件 + 动画 | pending | with 6 | 3 | - |
| 6 | 前后端联调 | Flutter 调通 FastAPI + 完整流程测试 | pending | with 5 | 2, 3 | - |
| 7 | 收尾优化 | 错误处理 + 体验打磨 + 期末演示准备 | pending | - | 4, 5, 6 | - |

### Phase Details

**Phase 1: 环境搭建**
- **Goal**: 所有开发环境就绪
- **Scope**: Flutter SDK 安装 + whisper.cpp 下载编译 + 项目目录初始化 + Python 依赖安装
- **Success signal**: `flutter doctor` 通过、whisper.cpp CLI 可用、项目骨架可运行

**Phase 2: 后端核心**
- **Goal**: FastAPI 后端可独立运行，数据库和 AI 管线就绪
- **Scope**: FastAPI 入口 + 数据库模型 + 所有 API 路由 + LangChain 三条管线（ingest/organize/query）
- **Success signal**: `uvicorn main:app --reload` 启动成功，API 端点可调用

**Phase 3: Flutter 骨架**
- **Goal**: 移动端全页面路由和状态管理就绪
- **Scope**: Navigator 路由配置 + Riverpod Provider 定义 + 所有页面骨架 + Theme 定义 + 页面间导航
- **Success signal**: 可在模拟器中走通所有页面跳转

**Phase 4: MCP Servers**
- **Goal**: 三个平台的内容获取服务可用
- **Scope**: content_wechat / content_douyin / content_bilibili 三个 MCP Server
- **Success signal**: 每个 Server 可独立调用获取内容

**Phase 5: Flutter 页面实现**
- **Goal**: 所有页面 UI 完整实现，覆盖全部组件清单
- **Scope**: 8 个页面的具体实现 + Row/Column/Drawer/动画/对话框等所有组件到位
- **Success signal**: UI 可操作，数据接 mock 可展示

**Phase 6: 前后端联调**
- **Goal**: Flutter ↔ FastAPI 端到端打通
- **Scope**: 对接所有 API 接口 + 处理进度 SSE 推送 + 问答流式响应
- **Success signal**: 完整流程跑通：粘贴链接 → 处理后 → 文章列表更新 → 问答

**Phase 7: 收尾优化**
- **Goal**: MVP 交付准备
- **Scope**: 错误处理完善 + 性能优化 + 演示脚本
- **Success signal**: 无崩溃、流程流畅、可演示

### Parallelism Notes

Phase 2（后端）和 Phase 3（Flutter 骨架）可以并行：后端专注 API + 数据库 + AI 管线，Flutter 专注路由 + Provider + 页面骨架。两者通过 API 契约（设计文档已定义好接口）对齐。Phase 5（Flutter 页面实现）和 Phase 6（联调）也可以并行：页面 UI 可实现后直接用 mock 数据调试，后端 API 就绪后再切换为真实接口。

---

## Decisions Log

| Decision | Choice | Alternatives | Rationale |
|----------|--------|--------------|-----------|
| 知识管理范式 | LLM Wiki + RAG 混合 | 纯RAG / 纯LLM Wiki | 深度知识编译+碎片知识检索互补 |
| 后端架构 | FastAPI + MCP Client | Flutter直连MCP | MCP仅限LLM客户端，Flutter无法直连 |
| 视频转文字 | whisper.cpp（本地） | Whisper API（付费） | 免费、本地运行、CPU可用 |
| LLM API | 用户自配（OpenAI/Claude） | 内置Key | 个人工具，尊重用户选择 |
| 并发处理 | 串行（一次一个任务） | 并行队列 | MVP简化，避免复杂度 |

---

## Research Summary

**Market Context**
当前 AI 知识管理市场主要有三大范式：RAG（检索时推导）、LLM Wiki（摄入时编译）、Agent Memory（持续自维护）。本项目采用 LLM Wiki + RAG 混合方案，在深度研究型知识（LLM Wiki 编译）和碎片化知识（RAG 检索）之间取得平衡。

**Technical Context**
- Python 3.13.5 + FastAPI + LangChain 已就绪
- Flutter 需要安装 SDK（约 2GB）
- whisper.cpp 需要下载编译（约 500MB 模型）
- 设计文档（`docs/superpowers/specs/2026-05-13-knowledge-organizer-design.md`）已覆盖完整技术方案和 Flutter 组件清单

---

*Generated: 2026-05-13*
*Status: DRAFT - needs validation*
