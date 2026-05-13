import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/article.dart';
import '../providers/article_list_provider.dart';
import '../widgets/markdown_viewer.dart';
import '../widgets/shimmer_loading.dart';

class ArticleDetailScreen extends ConsumerStatefulWidget {
  final String articleId;
  const ArticleDetailScreen({super.key, required this.articleId});
  @override
  ConsumerState<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends ConsumerState<ArticleDetailScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(articleListProvider.notifier).loadArticles(refresh: true);
    });
  }

  Future<void> _deleteArticle() async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF1A1F3A),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('确认删除', style: TextStyle(color: Colors.white)),
            content: const Text('删除后无法恢复，确定要删除这篇笔记吗？',
                style: TextStyle(color: Color(0xFF8892B0))),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('取消', style: TextStyle(color: Color(0xFF8892B0)))),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('删除', style: TextStyle(color: Color(0xFFFF6B6B)))),
            ]));
    if (confirmed == true && mounted) {
      await ref.read(articleListProvider.notifier).deleteArticle(widget.articleId);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(articleListProvider);
    final article = state.articles.where((a) => a.id == widget.articleId).firstOrNull;

    if (state.isLoading && article == null) {
      return Scaffold(
          backgroundColor: const Color(0xFF0A0E21),
          appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
          body: const DetailShimmer());
    }
    if (article == null) {
      return Scaffold(
          backgroundColor: const Color(0xFF0A0E21),
          appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
          body: const Center(
              child: Text('未找到笔记', style: TextStyle(color: Color(0xFF8892B0)))));
    }
    return Scaffold(
        backgroundColor: const Color(0xFF0A0E21),
        appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(article.title.isNotEmpty ? article.title : '无标题',
                style: const TextStyle(color: Colors.white, fontSize: 16)),
            actions: [
              IconButton(
                  icon: const Icon(Icons.delete_outline, color: Color(0xFFFF6B6B)),
                  onPressed: _deleteArticle)
            ]),
        body: Column(children: [
          Container(
              height: 2,
              decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF00D9FF)]))),
          Expanded(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(article.title.isNotEmpty ? article.title : '无标题',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            height: 1.4)),
                    const SizedBox(height: 12),
                    Row(children: [
                      _platformBadge(article),
                      const SizedBox(width: 12),
                      Text(article.createdAt.toString().substring(0, 16),
                          style: TextStyle(
                              color: Colors.white.withAlpha(100), fontSize: 12))
                    ]),
                    if (article.tags.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: article.tags.map((tag) {
                            return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                    color: const Color(0xFF6C63FF).withAlpha(30),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                        color: const Color(0xFF6C63FF).withAlpha(60))),
                                child: Text(tag,
                                    style: const TextStyle(
                                        color: Color(0xFFB4AFFF),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500)));
                          }).toList())
                    ],
                    const SizedBox(height: 24),
                    MarkdownViewer(
                        content: article.wikiContent ?? article.summary ?? ''),
                  ]))),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                  color: const Color(0xFF1A1F3A),
                  border: Border(top: BorderSide(color: Colors.white.withAlpha(10)))),
              child: Row(children: [
                _platformBadge(article),
                const Spacer(),
                _ActionChip(
                    icon: Icons.chat,
                    label: 'AI 问答',
                    onTap: () => Navigator.of(context).pushNamed('/qa'))
              ]))
        ]));
  }

  Widget _platformBadge(Article article) {
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: const Color(0xFF1A1F3A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withAlpha(20))),
        child: Text(article.platformLabel,
            style: const TextStyle(color: Color(0xFF8892B0), fontSize: 12)));
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionChip({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: onTap,
        child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF6C63FF), Color(0xFF00D9FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF6C63FF).withAlpha(60), blurRadius: 12)
                ]),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 6),
              Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600))
            ])));
  }
}
