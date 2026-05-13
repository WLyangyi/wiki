"""内容获取路由 —— URL 解析与预览。

POST /api/fetch
    解析用户粘贴的链接，调用对应平台的 MCP Server 获取内容预览
    （标题、作者、封面图、简介），不写入数据库。
"""

from fastapi import APIRouter, Depends

from dependencies import get_db, success, fail

router = APIRouter(tags=["内容获取"])

from pydantic import BaseModel, field_validator


class FetchRequest(BaseModel):
    url: str
    platform: str  # wechat / douyin / bilibili

    @field_validator("platform")
    @classmethod
    def validate_platform(cls, v: str) -> str:
        allowed = {"wechat", "douyin", "bilibili"}
        if v not in allowed:
            raise ValueError(f"platform 必须是 {allowed} 之一")
        return v


@router.post("/api/fetch")
async def fetch_content(req: FetchRequest) -> dict:
    """解析 URL，返回内容预览（标题/作者/封面/简介）。"""
    # TODO: 调用 MCP Client 获取内容预览
    # from services.mcp_client import MCPClient
    # client = MCPClient(platform=req.platform)
    # preview = await client.fetch_preview(req.url)
    # return success(data=preview)

    return success(data={
        "title": "（示例）等待 MCP Server 实现",
        "author": "",
        "preview": "",
        "cover_url": None,
        "platform": req.platform,
        "url": req.url,
    })
