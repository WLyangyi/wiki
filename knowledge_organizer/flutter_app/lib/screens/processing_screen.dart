import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/processing_status.dart';
import '../providers/processing_provider.dart';
import '../widgets/processing_animation.dart';

class ProcessingScreen extends ConsumerStatefulWidget {
  final String url;
  final String platform;
  const ProcessingScreen({super.key, required this.url, required this.platform});

  @override
  ConsumerState<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends ConsumerState<ProcessingScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(processingProvider.notifier).startProcessing(
        widget.url, widget.platform);
    });
  }

  @override
  void dispose() {
    ref.read(processingProvider.notifier).reset();
    super.dispose();
  }

  String get _platformLabel {
    switch (widget.platform) {
      case 'wechat': return '微信';
      case 'douyin': return '抖音';
      case 'bilibili': return 'B站';
      default: return widget.platform;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(processingProvider);
    final steps = ProcessingStep.values.where((s) =>
      s != ProcessingStep.done && s != ProcessingStep.failed).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(
        title: const Text('处理中'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 2),
            if (status == null) ...[
              const ProcessingAnimation(size: 120),
              const SizedBox(height: 32),
              Text('正在从$_platformLabel获取内容...',
                style: TextStyle(color: Colors.white.withAlpha(140), fontSize: 14))
            ] else if (status.step == ProcessingStep.failed) ...[
              const Icon(Icons.error_outline, color: Color(0xFFFF6B6B), size: 80),
              const SizedBox(height: 24),
              const Text('处理失败',
                style: TextStyle(color: Color(0xFFFF6B6B), fontSize: 20, fontWeight: FontWeight.w600)),
              if (status.errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(status.errorMessage!,
                  style: TextStyle(color: Colors.white.withAlpha(120), fontSize: 13))
              ],
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  ref.read(processingProvider.notifier).startProcessing(
                    widget.url, widget.platform);
                },
                child: const Text('重试'))
            ] else if (status.step == ProcessingStep.done) ...[
              const Icon(Icons.check_circle, color: Color(0xFF00D9FF), size: 80),
              const SizedBox(height: 24),
              const Text('处理完成',
                style: TextStyle(color: Color(0xFF00D9FF), fontSize: 20, fontWeight: FontWeight.w600)),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  if (status.articleId != null) {
                    Navigator.of(context).pushReplacementNamed(
                      '/article', arguments: status.articleId);
                  }
                },
                child: const Text('查看笔记'))
            ] else ...[
              const ProcessingAnimation(size: 120),
              const SizedBox(height: 32),
              _buildStepIndicator(steps, status.step),
              const SizedBox(height: 16),
              Text('正在从$_platformLabel获取内容...',
                style: TextStyle(color: Colors.white.withAlpha(140), fontSize: 14)),
              const SizedBox(height: 16),
              Text('${status.progress}%',
                style: const TextStyle(color: Color(0xFF6C63FF), fontSize: 24, fontWeight: FontWeight.bold))
            ],
            const Spacer(flex: 3),
          ],
        ),
      ),
    );
  }

  Widget _buildStepIndicator(List<ProcessingStep> steps, ProcessingStep current) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        children: steps.asMap().entries.map((entry) {
          final index = entry.key;
          final step = entry.value;
          final isCurrent = step == current;
          final isCompleted = step.index < current.index;
          return Expanded(
            child: Column(children: [
              Row(children: [
                if (index > 0) Expanded(child: Container(
                  height: 2,
                  color: isCompleted ? const Color(0xFF6C63FF) : Colors.white.withAlpha(20))),
                Container(width: 24, height: 24,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    color: isCurrent ? const Color(0xFF6C63FF) : isCompleted ? const Color(0xFF00D9FF) : Colors.white.withAlpha(20),
                    boxShadow: isCurrent ? [BoxShadow(color: const Color(0xFF6C63FF).withAlpha(80), blurRadius: 8)] : null),
                  child: isCompleted ? const Icon(Icons.check, color: Colors.white, size: 14)
                    : isCurrent ? const Icon(Icons.circle, color: Colors.white, size: 10)
                    : const SizedBox()),
                if (index < steps.length - 1) Expanded(child: Container(
                  height: 2,
                  color: isCompleted ? const Color(0xFF6C63FF) : Colors.white.withAlpha(20)))),
              const SizedBox(height: 4),
              Text(step.label, style: TextStyle(
                color: isCurrent ? const Color(0xFF6C63FF) : isCompleted ? const Color(0xFF00D9FF) : Colors.white.withAlpha(60),
                fontSize: 10, fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400))
            ]));
        }).toList()));
  }
}
