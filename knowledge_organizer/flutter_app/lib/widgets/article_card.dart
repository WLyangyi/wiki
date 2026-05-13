import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/article.dart';

class ArticleCard extends StatelessWidget {
  final Article article;
  final VoidCallback? onTap;
  final int index;

  const ArticleCard({
    super.key,
    required this.article,
    this.onTap,
    this.index = 0,
  });

  Color get _platformColor {
    switch (article.platform) {
      case 'wechat':
        return const Color(0xFF07C160);
      case 'douyin':
        return const Color(0xFFFF0050);
      case 'bilibili':
        return const Color(0xFF00A1D6);
      default:
        return const Color(0xFF6C63FF);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusBadge = _buildStatusBadge();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
            color: const Color(0xFF1A1F3A),
            borderRadius: BorderRadius.circular(16),
            elevation: 8,
            shadowColor: const Color(0xFF6C63FF).withAlpha(30),
            child: InkWell(
              onTap: article.isDone || article.isFailed ? onTap : null,
              borderRadius: BorderRadius.circular(16),
              splashColor: const Color(0xFF6C63FF).withAlpha(30),
              highlightColor: const Color(0xFF6C63FF).withAlpha(15),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32, height: 32,
                          decoration: BoxDecoration(color: _platformColor.withAlpha(30), borderRadius: BorderRadius.circular(8)),
                          child: Icon(_platformIcon, color: _platformColor, size: 18),
                        ),
                        const SizedBox(width: 10),
                        Text(article.platformLabel,
                          style: TextStyle(color: _platformColor, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
                        if (statusBadge != null) ...[
                          const SizedBox(width: 10), statusBadge,
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      article.title.isNotEmpty ? article.title : '无标题',
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600, height: 1.4, letterSpacing: 0.2),
                    ),
                    if (article.summary != null && article.summary!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(article.summary!, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withAlpha(140), fontSize: 14, height: 1.5)),
                    ],
                    if (article.tags.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(spacing: 6, runSpacing: 6,
                        children: article.tags.map((tag) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6C63FF).withAlpha(30),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFF6C63FF).withAlpha(60)),
                            ),
                            child: Text(tag, style: const TextStyle(color: Color(0xFFB4AFFF), fontSize: 11, fontWeight: FontWeight.w500)),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Text(
                        DateFormat('yyyy-MM-dd HH:mm').format(article.createdAt),
                        style: TextStyle(color: Colors.white.withAlpha(80), fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
IconData get _platformIcon {
    switch (article.platform) {
      case 'wechat': return Icons.chat_bubble;
      case 'douyin': return Icons.music_note;
      case 'bilibili': return Icons.play_circle;
      default: return Icons.link;
    }
  }

  Widget? _buildStatusBadge() {
    if (article.isProcessing) return const _ProcessingBadge();
    if (article.isFailed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFF6B6B).withAlpha(20),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFF6B6B).withAlpha(60)),
        ),
        child: const Text('失败',
          style: TextStyle(color: Color(0xFFFF6B6B), fontSize: 11, fontWeight: FontWeight.w600)),
      );
    }
    return null;
  }
}

class _ProcessingBadge extends StatefulWidget {
  const _ProcessingBadge();
  @override
  State<_ProcessingBadge> createState() => _ProcessingBadgeState();
}

class _ProcessingBadgeState extends State<_ProcessingBadge> with SingleTickerProviderStateMixin {
  late AnimationController _spinner;
  @override
  void initState() { super.initState(); _spinner = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(); }
  @override
  void dispose() { _spinner.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF00D9FF).withAlpha(20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF00D9FF).withAlpha(60)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        AnimatedBuilder(animation: _spinner, builder: (context, child) {
          return Transform.rotate(angle: _spinner.value * 2 * 3.14159,
            child: const Icon(Icons.sync, color: Color(0xFF00D9FF), size: 13));
        }),
        const SizedBox(width: 4),
        const Text('处理中', style: TextStyle(color: Color(0xFF00D9FF), fontSize: 11, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class DismissibleArticleCard extends StatelessWidget {
  final Article article;
  final VoidCallback? onTap;
  final ValueChanged<Article> onDismissed;
  final int index;

  const DismissibleArticleCard({
    super.key, required this.article, this.onTap, required this.onDismissed, this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(article.id), direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(color: const Color(0xFFFF6B6B), borderRadius: BorderRadius.circular(16)),
        alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF1A1F3A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('确认删除', style: TextStyle(color: Colors.white)),
          content: const Text('删除后无法恢复，确定要删除这篇笔记吗？', style: TextStyle(color: Color(0xFF8892B0))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消', style: TextStyle(color: Color(0xFF8892B0)))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除', style: TextStyle(color: Color(0xFFFF6B6B)))),
          ],
        ));
      },
      onDismissed: (_) => onDismissed(article),
      child: ArticleCard(article: article, onTap: onTap, index: index),
    );
  }
}
