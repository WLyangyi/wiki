"""B站内容获取 MCP Server。

提供 B 站视频内容预览和字幕提取功能。

运行方式：
    python main.py --port 9003

API 端点：
    POST /preview    - 获取视频预览信息
    POST /fetch      - 抓取视频信息
    POST /subtitle   - 提取视频字幕
"""

import argparse
from typing import Any, Dict

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

app = FastAPI(title="B站内容获取服务", version="0.1.0")


class PreviewRequest(BaseModel):
    url: str


class FetchRequest(BaseModel):
    url: str


class SubtitleRequest(BaseModel):
    video_url: str


async def _extract_bilibili_preview(url: str) -> Dict[str, Any]:
    """提取B站视频预览信息。"""
    return {
        "id": f"preview_{hash(url) % 1000000}",
        "title": f"B站视频预览 - {url[:50]}...",
        "author": "UP主",
        "cover_url": None,
        "preview": "B站视频简介内容",
        "platform": "bilibili",
        "url": url,
    }


async def _extract_bilibili_content(url: str) -> Dict[str, Any]:
    """抓取B站视频信息。"""
    return {
        "id": f"article_{hash(url) % 1000000}",
        "platform": "bilibili",
        "url": url,
        "title": f"B站视频标题 - {url[:50]}...",
        "author": "UP主",
        "published_at": None,
        "content": "# B站视频内容\n\n视频简介：这是一个精彩的B站视频。\n\n时长：约10分钟\n\n标签：科技, 数码, 测评",
        "images": [],
        "video_url": None,
    }


async def _extract_bilibili_subtitle(video_url: str) -> Dict[str, Any]:
    """提取B站视频字幕。"""
    return {
        "success": True,
        "text": "视频字幕内容将在这里显示...",
        "source": "builtin",
        "segments": [],
        "error": None,
    }


@app.post("/preview")
async def preview(req: PreviewRequest) -> Dict[str, Any]:
    """获取B站视频预览信息。"""
    if not req.url or ("bilibili" not in req.url.lower() and "b23.tv" not in req.url.lower()):
        raise HTTPException(status_code=400, detail="无效的B站链接")
    return await _extract_bilibili_preview(req.url)


@app.post("/fetch")
async def fetch(req: FetchRequest) -> Dict[str, Any]:
    """抓取B站视频信息。"""
    if not req.url or ("bilibili" not in req.url.lower() and "b23.tv" not in req.url.lower()):
        raise HTTPException(status_code=400, detail="无效的B站链接")
    return await _extract_bilibili_content(req.url)


@app.post("/subtitle")
async def subtitle(req: SubtitleRequest) -> Dict[str, Any]:
    """提取B站视频字幕。"""
    return await _extract_bilibili_subtitle(req.video_url)


@app.get("/health")
async def health_check() -> Dict[str, str]:
    """健康检查。"""
    return {"status": "ok"}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=9003)
    args = parser.parse_args()

    import uvicorn
    uvicorn.run("main:app", host="127.0.0.1", port=args.port, reload=True)


if __name__ == "__main__":
    main()