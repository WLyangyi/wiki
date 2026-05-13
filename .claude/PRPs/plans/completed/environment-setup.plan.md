# Plan: 环境搭建 — 知识整理助手

## Summary

在 Windows 11 上搭建完整的知识整理助手开发环境：安装 Flutter SDK（含 Android 构建工具）、确认 Python 后端依赖就绪、确认 faster-whisper 替代 whisper.cpp 的可行性、初始化项目目录结构，确保各组件可独立验证。

## User Story

As a 开发者,
I want 所有开发工具和依赖安装到位、项目结构初始化完毕,
So that 后续后端、前端、MCP Server 开发工作可以无缝开始。

## Problem → Solution

[当前：只有 Python FastAPI/LangChain 就绪，Flutter 未安装，项目目录为空] →
[目标：`flutter doctor` 通过、Python 后端可启动、whisper 可调用、目录结构完整]

## Metadata

- **Complexity**: Medium
- **Source PRD**: `.claude/PRPs/prds/knowledge-organizer.prd.md`
- **PRD Phase**: Phase 1 — 环境搭建
- **Estimated Files**: 5-8（项目骨架文件 + README + 配置文件）

---

## UX Design

N/A — 内部环境搭建，无用户界面变更。

---

## Mandatory Reading

| Priority | File | Lines | Why |
|---|---|---|---|
| P0 (critical) | `docs/superpowers/specs/2026-05-13-knowledge-organizer-design.md` | 全部 | 项目架构、目录结构、技术栈定义 |

## External Documentation

| Topic | Source | Key Takeaway |
|---|---|---|
| Flutter SDK Windows 安装 | `https://docs.flutter.dev/get-started/install/windows` | 推荐用 Git Clone 或手动下载 zip，配置环境变量 |
| faster-whisper | `https://github.com/SYSTRAN/faster-whisper` | Python 包，比 whisper.cpp 更快，v1.2.1 已安装可用 |
| Android SDK 配置 | `https://docs.flutter.dev/get-started/install/windows#android-setup` | Flutter Android 构建需要 Android Studio 或仅 command line tools |

---

## Patterns to Mirror

N/A — 新项目，无既有代码模式需要遵循。

---

## Files to Create

| File | Action | Justification |
|---|---|---|
| `knowledge_organizer/` | CREATE DIR | 项目根目录 |
| `knowledge_organizer/backend/` | CREATE DIR | FastAPI 后端 |
| `knowledge_organizer/backend/main.py` | CREATE | FastAPI 最小入口，验证后端可运行 |
| `knowledge_organizer/backend/requirements.txt` | CREATE | Python 依赖清单 |
| `knowledge_organizer/flutter_app/` | CREATE | Flutter 项目（由 `flutter create` 生成） |
| `knowledge_organizer/mcp_servers/` | CREATE DIR | MCP Server 目录 |
| `knowledge_organizer/data/` | CREATE DIR + 子目录 | 本地知识库文件存储 |
| `knowledge_organizer/data/raw/` | CREATE DIR 含子目录 | 原文存档 |
| `knowledge_organizer/data/wiki/` | CREATE DIR 含子目录 | AI 整理版 |

## NOT Building

- 不在此阶段安装 Android Studio 完整 IDE（仅安装 Android SDK command line tools 满足 `flutter doctor`）
- 不在此阶段配置 iOS 构建 macOS/Windows 桌面构建
- 不在此阶段编译 whisper.cpp（使用已安装的 faster-whisper Python 包替代）

---

## Step-by-Step Tasks

### Task 1: 创建项目目录结构
- **ACTION**: 按设计文档的项目结构章节，创建完整的目录骨架
- **IMPLEMENT**: 创建以下目录树：
  ```
  knowledge_organizer/
  ├── backend/
  ├── flutter_app/          # 由 flutter create 生成
  ├── mcp_servers/
  │   ├── content_wechat/
  │   ├── content_douyin/
  │   └── content_bilibili/
  ├── data/
  │   ├── raw/
  │   │   ├── wechat/
  │   │   ├── douyin/
  │   │   └── bilibili/
  │   └── wiki/
  │       └── 碎片笔记/
  │           ├── wechat/
  │           ├── douyin/
  │           └── bilibili/
  ```
- **IMPORTS**: 无
- **GOTCHA**: 目录名 `碎片笔记` 含中文，Python 和 Flutter 路径处理需要确认兼容
- **VALIDATE**: `ls -R knowledge_organizer/` 确认结构完整

### Task 2: 验证 Python 后端环境
- **ACTION**: 确认所有 Python 依赖已安装，创建最小 FastAPI 应用验证
- **IMPLEMENT**:
  1. 检查关键包：fastapi, uvicorn, langchain, langchain-openai, httpx, faster-whisper, aiosqlite
  2. 创建 `backend/main.py`（最小 FastAPI 应用 + /health 端点）
  3. 创建 `backend/requirements.txt`（锁定版本）
  4. 启动 uvicorn 确认后端可运行
- **IMPORTS**: fastapi, uvicorn
- **GOTCHA**: faster-whisper 首次加载模型会自动下载（~500MB），确保网络通畅
- **VALIDATE**: `uvicorn backend.main:app --reload` 启动成功，/health 返回 200

### Task 3: 安装 Flutter SDK
- **ACTION**: 安装 Flutter SDK 并配置环境
- **IMPLEMENT**: 
  1. 从 Flutter 官网下载 SDK zip 或 git clone stable 分支到 `D:\tools\flutter`
  2. 添加 flutter bin 目录到系统 PATH
  3. 运行 `flutter doctor` 检查状态
  4. 配置 Android SDK（用 command line tools 或 Android Studio）
  5. 接受 Android licenses
- **IMPORTS**: 无
- **GOTCHA**: 
  - 建议安装在短路径（如 `D:\tools\flutter`）
  - `flutter doctor` 报 Android SDK 缺失时，安装 cmdline-tools
- **VALIDATE**: `flutter doctor` 中 Flutter SDK 和 Android toolchain 显示绿色勾

### Task 4: 初始化 Flutter 项目
- **ACTION**: 在 flutter_app 目录创建 Flutter 项目
- **IMPLEMENT**:
  ```bash
  cd knowledge_organizer/flutter_app
  flutter create --org com.knowledgeorg --project-name flutter_app --platforms android,web .
  ```
- **IMPORTS**: 无
- **GOTCHA**: Flutter 3.x 支持 `--platforms android,web`。iOS 需要 macOS
- **VALIDATE**: `flutter analyze` 无错误

### Task 5: 添加 Flutter 依赖
- **ACTION**: 将设计文档需要的 Flutter 包添加到 pubspec.yaml
- **IMPLEMENT**:
  ```yaml
  dependencies:
    flutter_riverpod: ^2.6.1
    http: ^1.2.0
    flutter_secure_storage: ^9.2.0
    flutter_markdown: ^0.7.6
    shared_preferences: ^2.3.0
    path_provider: ^2.1.0
  ```
- **GOTCHA**: flutter_secure_storage 在 Windows 上可能需要额外配置
- **VALIDATE**: `flutter pub get` 成功

### Task 6: 验证 faster-whisper
- **ACTION**: 确认 faster-whisper 可加载模型
- **IMPLEMENT**:
  ```python
  from faster_whisper import WhisperModel
  model = WhisperModel("tiny", device="cpu", compute_type="int8")
  print("Whisper model loaded successfully")
  ```
- **GOTCHA**: 首次运行自动下载模型到 `~\.cache\huggingface\hub\`
- **VALIDATE**: 模型加载成功无报错

---

## Testing Strategy

N/A — 环境搭建阶段，验证环境本身的可运行性。

### Edge Cases Checklist
- [ ] Flutter SDK 路径包含空格或中文
- [ ] Android SDK path 未设置
- [ ] 磁盘空间不足
- [ ] 网络不稳定（模型下载中断）

---

## Validation Commands

### Python 后端
```bash
cd knowledge_organizer/backend && uvicorn main:app --reload
```
EXPECT: 服务在 http://localhost:8000 启动

### Flutter 环境
```bash
flutter doctor
```
EXPECT: Flutter SDK 和 Android toolchain 无错误

### Flutter 构建验证
```bash
cd knowledge_organizer/flutter_app && flutter pub get && flutter analyze
```
EXPECT: pub get 成功，analyze 无错误

### Whisper 验证
```bash
python -c "from faster_whisper import WhisperModel; m = WhisperModel('tiny', device='cpu', compute_type='int8'); print('OK')"
```
EXPECT: 输出 "OK"

---

## Acceptance Criteria

- [ ] `knowledge_organizer/` 目录结构完整
- [ ] Flutter 3.x SDK 安装完成，`flutter doctor` 通过
- [ ] Flutter 项目初始化成功，`flutter pub get` + `flutter analyze` 通过
- [ ] Python FastAPI 后端可启动，health endpoint 可达
- [ ] faster-whisper 模型可加载
- [ ] 项目可进入 Phase 2 + Phase 3 并行开发

## Completion Checklist
- [ ] 项目目录结构就绪
- [ ] Flutter SDK 安装并验证
- [ ] Python 后端依赖完整
- [ ] faster-whisper 验证通过
- [ ] 所有配置文件和依赖清单版本锁定

## Risks

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Flutter SDK 下载失败 | Low | High | 用 git clone 替代 zip 下载 |
| faster-whisper 模型下载慢 | Medium | Medium | 先 tiny 模型验证，后台下 small |
| Android SDK 配置复杂 | Medium | Medium | 可用 Flutter web 模式替代验证 |
| flutter_secure_storage 兼容性 | Low | Low | 可降级为 shared_preferences |

## Notes

**关键决策变更：** 设计文档原定使用 whisper.cpp，但实际环境中 `faster-whisper` v1.2.1（基于 CTranslate2）已安装且可正常工作。它比 whisper.cpp 在 CPU 上快 3-4 倍，且有更好的 Python 生态集成。因此使用 faster-whisper 替代编译 whisper.cpp。

**Flutter 目标平台：** MVP 阶段以 Android 真机/模拟器为主。Web 模式作为无 Android SDK 时的备选。

**Phase 2 + 3 并行：** 本阶段完成后，后端（Phase 2）和 Flutter 骨架（Phase 3）可完全并行推进，节省 2-3 天工期。
