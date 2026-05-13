"""字幕提取模块 —— 音视频转文字。

职责：
- 对无内置字幕的视频，调用本地 faster-whisper 模型进行语音转写
- MVP 阶段：返回占位转写结果，待 MCP Server 传回音频后启用真实转写

技术选型：
- faster-whisper（CTranslate2 后端）：CPU 上速度优于原版 whisper
- 模型按需加载，支持 tiny/base/small/medium/large-v3
- compute_type 默认 int8（CPU），GPU 可用 float16

已知限制：
- 中文转写准确度受模型大小影响（推荐 base 以上）
- 首次加载模型会从 HuggingFace 下载（约 1-4 GB），需网络
"""

from __future__ import annotations

import logging
import os
from pathlib import Path
from typing import Any

logger = logging.getLogger(__name__)

DEFAULT_MODEL_SIZE = "tiny"
DEFAULT_DEVICE = "cpu"
DEFAULT_COMPUTE_TYPE = "int8"

_USE_REAL_WHISPER = os.environ.get("KNOWLEDGE_ORG_USE_WHISPER", "").lower() in (
    "1", "true", "yes"
)

_MOCK_TRANSCRIPT = """(MVP placeholder: faster-whisper transcription not enabled.)

This is simulated audio transcription output.

Set KNOWLEDGE_ORG_USE_WHISPER=1 to enable real transcription."""


class SubtitleExtractor:
    """Audio/video transcription extractor using faster-whisper."""

    __slots__ = ("model_size", "device", "compute_type", "_model")

    def __init__(
        self,
        model_size: str = DEFAULT_MODEL_SIZE,
        device: str = DEFAULT_DEVICE,
        compute_type: str = DEFAULT_COMPUTE_TYPE,
    ) -> None:
        valid = {"tiny", "base", "small", "medium", "large-v3"}
        if model_size not in valid:
            raise ValueError(f"Invalid model size {model_size}, must be one of {valid}")
        self.model_size = model_size
        self.device = device
        self.compute_type = compute_type
        self._model: Any = None

    def _load_model(self) -> Any:
        if self._model is not None:
            return self._model
        try:
            from faster_whisper import WhisperModel
        except ImportError:
            raise ImportError("faster-whisper not installed. Run: pip install faster-whisper")
        logger.info("Loading faster-whisper model: size=%s device=%s", self.model_size, self.device)
        self._model = WhisperModel(self.model_size, device=self.device, compute_type=self.compute_type)
        logger.info("Model loaded")
        return self._model

    async def transcribe(self, audio_path: str | Path) -> dict[str, Any]:
        """Transcribe audio/video file to text."""
        # MVP: return placeholder without requiring actual file
        if not _USE_REAL_WHISPER:
            logger.debug("MVP mode: returning placeholder transcript")
            return {
                "text": _MOCK_TRANSCRIPT,
                "segments": [
                    {"start": 0.0, "end": 5.0, "text": "(mock) segment one"},
                    {"start": 5.0, "end": 10.0, "text": "(mock) segment two"},
                ],
                "language": "zh",
                "duration": 10.0,
            }

        # Real transcription path
        p = Path(audio_path)
        if not p.exists():
            raise FileNotFoundError(f"Audio file not found: {p}")

        try:
            model = self._load_model()
        except Exception as e:
            logger.error("Model load failed: %s", e)
            raise RuntimeError(f"Model load failed: {e}") from e

        try:
            segments_result, info = model.transcribe(
                str(p),
                beam_size=5,
                language=None,
                task="transcribe",
                vad_filter=True,
                vad_parameters=dict(min_silence_duration_ms=500),
            )
        except Exception as e:
            logger.error("Transcription failed: %s", e)
            raise RuntimeError(f"Transcription failed: {e}") from e

        full_text_parts: list[str] = []
        segments: list[dict[str, Any]] = []

        for segment in segments_result:
            full_text_parts.append(segment.text.strip())
            segments.append({
                "start": round(segment.start, 2),
                "end": round(segment.end, 2),
                "text": segment.text.strip(),
            })

        result = {
            "text": chr(10).join(full_text_parts),
            "segments": segments,
            "language": info.language,
            "duration": round(info.duration, 2),
        }

        logger.info("Done: lang=%s dur=%.1fs segs=%d", result["language"], result["duration"], len(segments))
        return result

    async def transcribe_to_text(self, audio_path: str | Path) -> str:
        """Convenience: transcribe and return plain text only."""
        result = await self.transcribe(audio_path)
        return result["text"]

    def unload_model(self) -> None:
        """Unload cached model to free memory."""
        if self._model is not None:
            del self._model
            self._model = None
            logger.info("Model unloaded")


_default_extractor: SubtitleExtractor | None = None


def _get_default_extractor() -> SubtitleExtractor:
    global _default_extractor
    if _default_extractor is None:
        _default_extractor = SubtitleExtractor()
    return _default_extractor


async def transcribe(audio_path: str | Path) -> str:
    """Module-level convenience: transcribe audio and return plain text.

    Uses default model config (tiny, cpu, int8).
    """
    extractor = _get_default_extractor()
    return await extractor.transcribe_to_text(audio_path)
