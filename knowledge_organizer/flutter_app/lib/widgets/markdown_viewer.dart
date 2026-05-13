import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

class MarkdownViewer extends StatelessWidget {
  final String content;
  final bool selectable;

  const MarkdownViewer({
    super.key,
    required this.content,
    this.selectable = true,
  });

  @override
  Widget build(BuildContext context) {
    if (content.isEmpty) {
      return const Center(
        child: Text(
          '暂无内容',
          style: TextStyle(color: Colors.white38),
        ),
      );
    }

    return Markdown(
      data: content,
      selectable: selectable,
      styleSheet: MarkdownStyleSheet(
        h1: const TextStyle(
          color: Colors.white,
          fontSize: 28,
          fontWeight: FontWeight.bold,
          height: 1.4,
        ),
        h2: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.bold,
          height: 1.3,
        ),
        h3: const TextStyle(
          color: Color(0xFF00D9FF),
          fontSize: 20,
          fontWeight: FontWeight.w600,
          height: 1.3,
        ),
        p: const TextStyle(
          color: Color(0xFFCCD6F6),
          fontSize: 16,
          height: 1.8,
          letterSpacing: 0.3,
        ),
        strong: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
        a: const TextStyle(
          color: Color(0xFF6C63FF),
          decoration: TextDecoration.underline,
        ),
        blockquote: const TextStyle(
          color: Color(0xFF8892B0),
          fontSize: 15,
          fontStyle: FontStyle.italic,
        ),
        blockquoteDecoration: const BoxDecoration(
          color: Color(0xFF1A1F3A),
          border: Border(
            left: BorderSide(
              color: Color(0xFF6C63FF),
              width: 4,
            ),
          ),
        ),
        code: const TextStyle(
          color: Color(0xFF00D9FF),
          backgroundColor: Color(0xFF151930),
          fontSize: 14,
          fontFamily: 'monospace',
        ),
        codeblockDecoration: BoxDecoration(
          color: const Color(0xFF151930),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF6C63FF).withAlpha(40),
          ),
        ),
        listBullet: const TextStyle(
          color: Color(0xFF6C63FF),
          fontSize: 16,
        ),
        horizontalRuleDecoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Colors.white.withAlpha(20),
              width: 1,
            ),
          ),
        ),
      ),
      styleSheetTheme: MarkdownStyleSheetBaseTheme.material,
    );
  }
}
