"""路由模块 —— 按业务领域拆分的 API 端点。

各模块导出的 APIRouter 实例在 main.py 中注册:
    app.include_router(fetch.router)
    app.include_router(process.router)
    app.include_router(articles.router)
    app.include_router(qa.router)
    app.include_router(settings.router)
"""
