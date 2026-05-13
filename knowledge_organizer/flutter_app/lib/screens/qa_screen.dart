import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/qa_provider.dart';
import '../widgets/chat_bubble.dart';

class QaScreen extends ConsumerStatefulWidget {
  const QaScreen({super.key});
  @override
  ConsumerState<QaScreen> createState() => _QaScreenState();
}

class _QaScreenState extends ConsumerState<QaScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    _inputController.clear();
    ref.read(qaProvider.notifier).ask(text);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final qaState = ref.watch(qaProvider);
    ref.listen(qaProvider, (_, next) {
      _scrollToBottom();
    });

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(
        title: const Text('知识问答'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Color(0xFF8892B0)),
            onPressed: () {
              ref.read(qaProvider.notifier).clearMessages();
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0A0E21), Color(0xFF121536), Color(0xFF0A0E21)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter)),
        child: Column(children: [
          Expanded(
            child: qaState.messages.isEmpty
                ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.smart_toy_outlined, color: Colors.white.withAlpha(40), size: 64),
                    const SizedBox(height: 16),
                    Text('基于你的知识库提问',
                      style: TextStyle(color: Colors.white.withAlpha(100), fontSize: 16))]))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.only(top: 16, bottom: 8),
                    itemCount: qaState.messages.length,
                    itemBuilder: (context, index) {
                      return ChatBubble(message: qaState.messages[index], index: index);
                    })),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1F3A),
              border: Border(top: BorderSide(color: Colors.white.withAlpha(10)))),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _inputController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: '输入你的问题...',
                    hintStyle: const TextStyle(color: Color(0xFF8892B0)),
                    filled: true,
                    fillColor: const Color(0xFF0A0E21),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
                  onSubmitted: (_) => _sendMessage())),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _sendMessage,
                child: Container(
                  width: 44, height: 44,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF00D9FF)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight)),
                  child: const Icon(Icons.send_rounded, color: Colors.white, size: 20)))])),
        ])));
  }
}
