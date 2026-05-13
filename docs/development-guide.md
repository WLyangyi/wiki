# 开发文档

## 1. 开发环境配置

### 1.1 环境总览

| 组件 | 版本 | 路径 |
|------|------|------|
| Flutter | 3.32.0 | `D:\tools\flutter` |
| Dart | 3.8.0 | 随 Flutter SDK |
| Python | 3.13 | 系统 PATH |
| faster-whisper | 1.2.1 | pip 安装 |
| FastAPI | 0.135.1 | pip 安装 |

### 1.2 Windows 环境注意事项

**Flutter 命令调用**：MINGW bash 中直接执行 `flutter` 会 hang，需通过 cmd 中转：

```bash
cmd //c D:\tools\flutter\bin\flutter.bat <command>
```

**Python 命令**：UVicorn 不在 MINGW PATH 中时，使用：

```bash
python -m uvicorn main:app --reload
```

**代理配置**（国内开发者）：

```bash
# Clash 代理
export http_proxy=http://127.0.0.1:7897
export https_proxy=http://127.0.0.1:7897
```

### 1.3 快速开始

```bash
# 1. 启动后端
cd knowledge_organizer/backend
pip install -r requirements.txt
python -m uvicorn main:app --reload

# 2. 启动 Flutter（另一个终端）
cd knowledge_organizer/flutter_app
cmd //c D:\tools\flutter\bin\flutter.bat pub get
cmd //c D:\tools\flutter\bin\flutter.bat run -d chrome

# 3. 验证健康检查
curl http://localhost:8000/health
# → {"status": "ok"}
```

---

## 2. 项目结构

```
knowledge_organizer/
├── flutter_app/                    # Flutter 移动端（Dart）
│   └── lib/
│       ├── main.dart               # 入口
│       ├── app.dart                # 路由 + Riverpod 配置
│       ├── models/                 # 数据模型（DTO）
│       ├── providers/              # Riverpod Provider 定义
│       ├── services/               # API 调用 + 密码管理
│       ├── screens/                # 8 个页面
│       └── widgets/                # 可复用组件
│
├── backend/                        # Python FastAPI 后端
│   ├── main.py                     # 应用入口 + 中间件
│   ├── requirements.txt            # Python 依赖
│   ├── routers/                    # API 路由
│   ├── services/                   # 业务逻辑层
│   ├── langchain_pipelines/        # AI 管线
│   └── prompts/                    # LLM 提示词模板
│
├── mcp_servers/                    # 各平台 MCP Server
│   ├── content_wechat/             # 微信公众号
│   ├── content_douyin/             # 抖音
│   └── content_bilibili/           # B站
│
└── data/                           # 本地数据存储
    ├── raw/                        # 原文存档（Markdown）
    └── wiki/                       # AI 整理版知识库
```

---

## 3. 开发命令速查

### 3.1 Python 后端

```bash
cd knowledge_organizer/backend

# 安装 / 更新依赖
pip install -r requirements.txt

# 开发服务器（热重载）
python -m uvicorn main:app --reload

# 局域网访问
python -m uvicorn main:app --host 0.0.0.0 --port 8000

# 健康检查
curl http://localhost:8000/health
```

### 3.2 Flutter 前端

```bash
cd knowledge_organizer/flutter_app

# 安装依赖
cmd //c D:\tools\flutter\bin\flutter.bat pub get

# 代码分析
cmd //c D:\tools\flutter\bin\flutter.bat analyze

# Web 模式运行（无 Android SDK 时的替代方案）
cmd //c D:\tools\flutter\bin\flutter.bat run -d chrome

# 构建 Android APK
cmd //c D:\tools\flutter\bin\flutter.bat build apk --debug

# 代码生成（如需）
cmd //c D:\tools\flutter\bin\flutter.bat pub run build_runner build
```

### 3.3 faster-whisper 验证

```bash
python -c "from faster_whisper import WhisperModel; m = WhisperModel('tiny', device='cpu', compute_type='int8')"
```

---

## 4. 代码规范

### 4.1 Dart / Flutter

| 项目 | 规范 |
|------|------|
| 状态管理 | Riverpod（`flutter_riverpod`） |
| 路由 | `MaterialApp` 路由 / GoRouter |
| 文件命名 | `snake_case`（如 `article_list.dart`） |
| 类命名 | `PascalCase`（如 `ArticleListScreen`） |
| 变量 / 函数 | `camelCase`（如 `fetchArticles()`） |
| 组件粒度 | 一个文件一个 Widget class |
| 异步 | 优先 `async/await` |

### 4.2 Python

| 项目 | 规范 |
|------|------|
| 框架 | FastAPI 异步风格 |
| 路由函数 | `async def` |
| 文件命名 | `snake_case` |
| 类命名 | `PascalCase` |
| 函数 / 变量 | `snake_case` |
| 类型注解 | 所有参数和返回值必须标注 |
| 依赖管理 | 锁定在 `requirements.txt` |

### 4.3 通用原则

- **不硬编码密钥**：API Key 等通过 `flutter_secure_storage` 存储
- **错误处理**：后端统一异常处理，前端展示友好错误
- **日志**：后端使用 Python `logging` 模块记录关键操作

---

## 5. 开发工作流

### 5.1 实施阶段

| # | 阶段 | 状态 |
|---|------|------|
| 1 | 环境搭建 | ✅ 完成 |
| 2 | 后端核心（FastAPI + 数据库 + LangChain） | ⏳ 进行中 |
| 3 | Flutter 骨架（路由 + Riverpod + 页面框架） | ⏳ 待开始 |
| 4 | MCP Servers（3 个平台内容获取） | ⏳ 待开始 |
| 5 | Flutter 页面实现（组件 + 动画） | ⏳ 待开始 |
| 6 | 前后端联调 | ⏳ 待开始 |
| 7 | 收尾优化 | ⏳ 待开始 |

Phase 2 和 Phase 3 可并行开发。Phase 5 和 Phase 6 可并行开发。

### 5.2 迭代流程

1. 确认当前阶段目标
2. 参考详细计划文档（`.claude/PRPs/plans/`）
3. 先实现核心数据模型，再实现业务逻辑，最后接入 UI
4. 运行 `flutter analyze` + 测试验证
5. 提交代码

### 5.3 调试建议

- **后端**：FastAPI 自动生成 `/docs` 交互式 API 文档
- **Flutter**：使用 `debugPrint()` + Flutter DevTools
- **状态**：Riverpod 的 `ProviderObserver` 跟踪状态变化

---

## 6. 常见问题

| 问题 | 解决 |
|------|------|
| `flutter` 在 Git Bash 中 hang | 改用 `cmd //c D:\tools\flutter\bin\flutter.bat` |
| 无 Android SDK | Web 模式替代：`flutter run -d chrome` |
| Pub get 网络失败 | 配置代理或使用国内镜像 |
| uvicorn 找不到 | 使用 `python -m uvicorn` |
| faster-whisper 模型下载慢 | 配置代理或使用国内 HuggingFace 镜像 |
| GitHub 访问慢 | 开启 Clash 代理（`http://127.0.0.1:7897`） |

---

## 7. 相关文档

| 文档 | 路径 |
|------|------|
| 项目总览 | `CLAUDE.md` |
| PRD | `.claude/PRPs/prds/knowledge-organizer.prd.md` |
| 详细设计 | `docs/superpowers/specs/2026-05-13-knowledge-organizer-design.md` |
| 技术架构 | `docs/technical-architecture.md` |
