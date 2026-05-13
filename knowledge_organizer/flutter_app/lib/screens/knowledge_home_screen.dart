import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/article.dart';
import '../providers/article_list_provider.dart';
import '../widgets/article_card.dart';
import '../widgets/shimmer_loading.dart';

class KnowledgeHomeScreen extends ConsumerStatefulWidget {
  const KnowledgeHomeScreen({super.key});
  @override
  ConsumerState<KnowledgeHomeScreen> createState() => _KnowledgeHomeScreenState();
}

class _KnowledgeHomeScreenState extends ConsumerState<KnowledgeHomeScreen> {
  String? _platformFilter;
  final TextEditingController _urlController = TextEditingController();
  String _selectedPlatform = 'wechat';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(articleListProvider.notifier).loadArticles(refresh: true);
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _showAddBottomSheet() {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => _AddContentSheet(
        urlController: _urlController,
        selectedPlatform: _selectedPlatform,
        onPlatformChanged: (p) => _selectedPlatform = p,
        onSubmit: () {
          final url = _urlController.text.trim();
          if (url.isNotEmpty) {
            Navigator.pop(ctx);
            Navigator.of(context).pushNamed('/processing',
              arguments: {'url': url, 'platform': _selectedPlatform});
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(articleListProvider);
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(title: Text(_platformLabel), backgroundColor: Colors.transparent, elevation: 0,
        leading: Builder(builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu, color: Colors.white),
          onPressed: () => Scaffold.of(ctx).openDrawer()))),
      drawer: _buildDrawer(),
      body: RefreshIndicator(
        onRefresh: () => ref.read(articleListProvider.notifier).loadArticles(refresh: true),
        color: const Color(0xFF6C63FF), backgroundColor: const Color(0xFF1A1F3A),
        child: _buildBody(state)),
      floatingActionButton: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(color: const Color(0xFF6C63FF).withAlpha(100), blurRadius: 20, spreadRadius: 2),
            BoxShadow(color: const Color(0xFF00D9FF).withAlpha(50), blurRadius: 14)]),
        child: FloatingActionButton(
          onPressed: _showAddBottomSheet,
          backgroundColor: Colors.transparent,
          child: Container(
            width: 56, height: 56,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF00D9FF)],
                begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: const Icon(Icons.add, color: Colors.white, size: 28))),
      ),
    ));
  }

  String get _platformLabel {
    switch (_platformFilter) {
      case 'wechat': return '微信公众号';
      case 'douyin': return '抖音';
      case 'bilibili': return 'B站';
      default: return '知识库';
    }
  }

  Widget _buildDrawer() {
    return Drawer(backgroundColor: const Color(0xFF0A0E21),
      child: SafeArea(child: Column(children: [
        Container(width: double.infinity, padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
          decoration: const BoxDecoration(gradient: LinearGradient(
            colors: [Color(0xFF6C63FF), Color(0xFF00D9FF)],
            begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 56, height: 56,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withAlpha(30)),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 28)),
            const SizedBox(height: 16),
            const Text('知识整理助手',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1)),
            const SizedBox(height: 4),
            Text('你的个人知识库',
              style: TextStyle(color: Colors.white.withAlpha(180), fontSize: 13))]))),
        Padding(padding: const EdgeInsets.all(16),
          child: Row(children: [
            _buildFilterChip('全部', null), const SizedBox(width: 8),
            _buildFilterChip('微信', 'wechat'), const SizedBox(width: 8),
            _buildFilterChip('抖音', 'douyin'), const SizedBox(width: 8),
            _buildFilterChip('B站', 'bilibili')])),
        const Divider(color: Color(0xFF1A1F3A), height: 1),
        ListTile(leading: const Icon(Icons.home, color: Color(0xFF6C63FF)),
          title: const Text('首页', style: TextStyle(color: Colors.white)),
          onTap: () => Navigator.pop(context)),
        ListTile(leading: const Icon(Icons.settings, color: Color(0xFF8892B0)),
          title: const Text('设置', style: TextStyle(color: Colors.white)),
          onTap: () { Navigator.pop(context); Navigator.pushNamed(context, '/settings'); }),
        ListTile(leading: const Icon(Icons.info_outline, color: Color(0xFF8892B0)),
          title: const Text('关于', style: TextStyle(color: Colors.white)),
          onTap: () => Navigator.pop(context))]))));
  }

  Widget _buildFilterChip(String label, String? platform) {
    final isSelected = _platformFilter == platform;
    return GestureDetector(onTap: () {
      setState(() => _platformFilter = platform);
      ref.read(articleListProvider.notifier).setPlatformFilter(platform);
      Navigator.pop(context);
    }, child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF6C63FF).withAlpha(40) : const Color(0xFF1A1F3A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isSelected ? const Color(0xFF6C63FF) : Colors.white.withAlpha(20))),
      child: Text(label, style: TextStyle(
        color: isSelected ? const Color(0xFF6C63FF) : Colors.white.withAlpha(140),
        fontSize: 12, fontWeight: FontWeight.w500)))));
  }

  Widget _buildBody(ArticleListState state) {
    if (state.isLoading && state.articles.isEmpty) {
      return ListView.builder(padding: const EdgeInsets.only(top: 8),
        itemCount: 5, itemBuilder: (_, __) => const ArticleCardShimmer());
    }
    if (state.error != null && state.articles.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.wifi_off, color: Color(0xFF8892B0), size: 48),
        const SizedBox(height: 16),
        Text(state.error!, style: const TextStyle(color: Color(0xFF8892B0))),
        const SizedBox(height: 16),
        ElevatedButton(onPressed: () => ref.read(articleListProvider.notifier).loadArticles(refresh: true),
          child: const Text('重试'))]));
    }
    if (state.articles.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.inbox_outlined, color: Colors.white.withAlpha(40), size: 64),
        const SizedBox(height: 16),
        Text('还没有知识笔记', style: TextStyle(color: Colors.white.withAlpha(100), fontSize: 16)),
        const SizedBox(height: 8),
        Text('点击加号按钮添加', style: TextStyle(color: Colors.white.withAlpha(60), fontSize: 13))]));
    }
    return ListView.builder(padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: state.articles.length,
      itemBuilder: (context, index) {
        final article = state.articles[index];
        return DismissibleArticleCard(article: article, index: index,
          onTap: () => Navigator.of(context).pushNamed('/article', arguments: article.id),
          onDismissed: (a) => ref.read(articleListProvider.notifier).deleteArticle(a.id));
      });
  }
}

class _AddContentSheet extends StatefulWidget {
  final TextEditingController urlController;
  final String selectedPlatform;
  final ValueChanged<String> onPlatformChanged;
  final VoidCallback onSubmit;

  const _AddContentSheet({required this.urlController, required this.selectedPlatform,
    required this.onPlatformChanged, required this.onSubmit});
  @override
  State<_AddContentSheet> createState() => _AddContentSheetState();
}

class _AddContentSheetState extends State<_AddContentSheet> {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Color(0xFF1A1F3A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Padding(padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.white.withAlpha(40), borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 20),
          const Text('添加内容', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('贴入公众号或短视频链接',
            style: TextStyle(color: Colors.white.withAlpha(120), fontSize: 13)),
          const SizedBox(height: 20),
          Row(children: [
            _platformChip('微信', 'wechat', const Color(0xFF07C160)), const SizedBox(width: 8),
            _platformChip('抖音', 'douyin', const Color(0xFFFF0050)), const SizedBox(width: 8),
            _platformChip('B站', 'bilibili', const Color(0xFF00A1D6))]),
          const SizedBox(height: 16),
          TextField(controller: widget.urlController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(hintText: '请输入链接 URL',
              hintStyle: TextStyle(color: Color(0xFF8892B0)),
              prefixIcon: Icon(Icons.link, color: Color(0xFF6C63FF)))),
          const SizedBox(height: 20),
          SizedBox(height: 52,
            child: ElevatedButton(onPressed: widget.onSubmit,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              child: const Text('开始处理', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)))),
          const SizedBox(height: 12)])));
  }

  Widget _platformChip(String label, String id, Color color) {
    final isSelected = widget.selectedPlatform == id;
    return GestureDetector(onTap: () => widget.onPlatformChanged(id),
      child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withAlpha(30) : const Color(0xFF0A0E21),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? color : Colors.white.withAlpha(20), width: 1.5)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(id == 'wechat' ? Icons.chat_bubble : id == 'douyin' ? Icons.music_note : Icons.play_circle,
            color: isSelected ? color : const Color(0xFF8892B0), size: 16),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: isSelected ? color : const Color(0xFF8892B0), fontSize: 13, fontWeight: FontWeight.w500))])));
  }
}