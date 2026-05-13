import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlatformSelectScreen extends StatelessWidget {
  const PlatformSelectScreen({super.key});

  static const _platforms = [
    _PlatformInfo(
      id: 'wechat',
      name: '微信',
      description: '抓取公众号文章内容',
      accent: Color(0xFF07C160),
      icon: Icons.chat_bubble,
    ),
    _PlatformInfo(
      id: 'douyin',
      name: '抖音',
      description: '抓取短视频内容',
      accent: Color(0xFFFF0050),
      icon: Icons.music_note,
    ),
    _PlatformInfo(
      id: 'bilibili',
      name: 'B站',
      description: '抓取B站视频内容',
      accent: Color(0xFF00A1D6),
      icon: Icons.play_circle,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(
        title: const Text('选择内容平台'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '请选择内容来源',
                style: TextStyle(
                  color: Colors.white.withAlpha(160),
                  fontSize: 14,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.builder(
                  itemCount: _platforms.length,
                  itemBuilder: (context, index) {
                    return _PlatformCard(
                      platform: _platforms[index],
                      index: index,
                      onTap: () {
                        Navigator.of(context).pushNamed(
                          '/home',
                          arguments: _platforms[index].id,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlatformInfo {
  final String id;
  final String name;
  final String description;
  final Color accent;
  final IconData icon;

  const _PlatformInfo({
    required this.id,
    required this.name,
    required this.description,
    required this.accent,
    required this.icon,
  });
}

class _PlatformCard extends StatefulWidget {
  final _PlatformInfo platform;
  final int index;
  final VoidCallback onTap;

  const _PlatformCard({
    required this.platform,
    required this.index,
    required this.onTap,
  });

  @override
  State<_PlatformCard> createState() => _PlatformCardState();
}

class _PlatformCardState extends State<_PlatformCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmerController;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final platform = widget.platform;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      transform: Matrix4.identity()
        ..translate(0.0, _isPressed ? 4.0 : 0.0),
      margin: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTapDown: (_) {
          setState(() => _isPressed = true);
          _shimmerController.forward().then((_) {
            _shimmerController.reset();
            setState(() => _isPressed = false);
            widget.onTap();
          });
        },
        onTapCancel: () {
          setState(() => _isPressed = false);
        },
        child: AnimatedBuilder(
          animation: _shimmerController,
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: [
                    platform.accent.withAlpha(20),
                    const Color(0xFF1A1F3A),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: platform.accent.withAlpha(
                    (60 + _shimmerController.value * 80).toInt(),
                  ),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: platform.accent.withAlpha(
                      (20 + _shimmerController.value * 30).toInt(),
                    ),
                    blurRadius: 16,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: platform.accent.withAlpha(30),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        platform.icon,
                        color: platform.accent,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            platform.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            platform.description,
                            style: TextStyle(
                              color: Colors.white.withAlpha(120),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      color: platform.accent.withAlpha(120),
                      size: 18,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
