import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/processing_status.dart';
import '../services/api_service.dart';

class ProcessingNotifier extends StateNotifier<ProcessingStatus?> {
  final ApiService _api;

  ProcessingNotifier(this._api) : super(null);

  Future<void> startProcessing(String url, String platform,
      {String? title}) async {
    state =
        const ProcessingStatus(step: ProcessingStep.fetching, progress: 10);
    try {
      final data =
          await _api.triggerProcess(url, platform, title: title);
      state = state!.copyWith(
        step: ProcessingStep.organizing,
        progress: 50,
        articleId: data['article_id'] as String,
      );
      await Future.delayed(const Duration(seconds: 1));
      state = state!.copyWith(step: ProcessingStep.saving, progress: 80);
      await Future.delayed(const Duration(milliseconds: 500));
      state = state!.copyWith(step: ProcessingStep.done, progress: 100);
    } catch (e) {
      state = ProcessingStatus(
        step: ProcessingStep.failed,
        errorMessage: e.toString(),
      );
    }
  }

  void reset() {
    state = null;
  }
}

final processingProvider =
    StateNotifierProvider<ProcessingNotifier, ProcessingStatus?>((ref) {
  final api = ref.watch(apiServiceProvider);
  return ProcessingNotifier(api);
});
