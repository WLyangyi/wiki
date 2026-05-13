enum ProcessingStep {
  fetching('获取中', '正在从平台抓取内容...'),
  transcribing('转写中', '正在将音频转为文字...'),
  organizing('整理中', 'AI 正在提炼知识要点...'),
  saving('保存中', '正在写入知识库...'),
  done('完成', '知识已整理完毕'),
  failed('失败', '处理失败');

  final String label;
  final String description;
  const ProcessingStep(this.label, this.description);
}

class ProcessingStatus {
  final ProcessingStep step;
  final int progress;
  final String? articleId;
  final String? errorMessage;

  const ProcessingStatus({
    this.step = ProcessingStep.fetching,
    this.progress = 0,
    this.articleId,
    this.errorMessage,
  });

  ProcessingStatus copyWith({
    ProcessingStep? step,
    int? progress,
    String? articleId,
    String? errorMessage,
  }) {
    return ProcessingStatus(
      step: step ?? this.step,
      progress: progress ?? this.progress,
      articleId: articleId ?? this.articleId,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  factory ProcessingStatus.fromJson(Map<String, dynamic> json) {
    return ProcessingStatus(
      step: _parseStep(json['step'] as String?),
      progress: json['progress'] as int? ?? 0,
      articleId: json['article_id'] as String?,
      errorMessage: json['error_message'] as String?,
    );
  }

  static ProcessingStep _parseStep(String? step) {
    switch (step) {
      case 'fetching':
        return ProcessingStep.fetching;
      case 'transcribing':
        return ProcessingStep.transcribing;
      case 'organizing':
        return ProcessingStep.organizing;
      case 'saving':
        return ProcessingStep.saving;
      case 'done':
        return ProcessingStep.done;
      case 'failed':
        return ProcessingStep.failed;
      default:
        return ProcessingStep.fetching;
    }
  }
}
