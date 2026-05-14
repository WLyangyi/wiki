"""后端日志配置模块。

提供统一的日志配置，支持彩色输出和不同级别控制。
"""

import logging
import os
from typing import Optional

LOG_LEVEL_MAP = {
    "DEBUG": logging.DEBUG,
    "INFO": logging.INFO,
    "WARNING": logging.WARNING,
    "ERROR": logging.ERROR,
}


class ColorFormatter(logging.Formatter):
    """带颜色的日志格式化器。"""

    COLORS = {
        "DEBUG": "\033[94m",    # 蓝色
        "INFO": "\033[92m",     # 绿色
        "WARNING": "\033[93m",  # 黄色
        "ERROR": "\033[91m",    # 红色
        "CRITICAL": "\033[95m", # 紫色
    }
    RESET = "\033[0m"

    def format(self, record: logging.LogRecord) -> str:
        color = self.COLORS.get(record.levelname, "")
        record.levelname = f"{color}{record.levelname}{self.RESET}"
        record.msg = f"{color}{record.msg}{self.RESET}"
        return super().format(record)


def setup_logging(
    level: str = "INFO",
    color: bool = True,
    log_file: Optional[str] = None,
) -> None:
    """配置日志系统。

    Args:
        level: 日志级别 (DEBUG/INFO/WARNING/ERROR)
        color: 是否启用彩色输出
        log_file: 日志文件路径（可选）
    """
    log_level = LOG_LEVEL_MAP.get(level.upper(), logging.INFO)

    format_str = "%(asctime)s - %(name)s - %(levelname)s - %(message)s"
    
    handlers: list[logging.Handler] = []
    
    console_handler = logging.StreamHandler()
    if color:
        console_handler.setFormatter(ColorFormatter(format_str))
    else:
        console_handler.setFormatter(logging.Formatter(format_str))
    handlers.append(console_handler)

    if log_file:
        file_handler = logging.FileHandler(log_file, encoding="utf-8")
        file_handler.setFormatter(logging.Formatter(format_str))
        handlers.append(file_handler)

    logging.basicConfig(
        level=log_level,
        handlers=handlers,
        force=True,
    )


def get_logger(name: str) -> logging.Logger:
    """获取命名日志器。"""
    return logging.getLogger(name)