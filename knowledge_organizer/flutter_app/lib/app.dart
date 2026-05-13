import 'package:flutter/material.dart';
import 'screens/lock_screen.dart';
import 'screens/platform_select_screen.dart';
import 'screens/knowledge_home_screen.dart';
import 'screens/article_detail_screen.dart';
import 'screens/processing_screen.dart';
import 'screens/qa_screen.dart';
import 'screens/settings_screen.dart';

class KnowledgeOrganizerApp extends StatelessWidget {
  const KnowledgeOrganizerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '知识整理助手',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0E21),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF6C63FF),
          secondary: Color(0xFF00D9FF),
          surface: Color(0xFF1A1F3A),
          error: Color(0xFFFF6B6B),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1A1F3A),
          elevation: 8,
          shadowColor: const Color(0xFF6C63FF).withAlpha(40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1A1F3A).withAlpha(180),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Colors.white.withAlpha(20),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: Color(0xFF6C63FF),
              width: 2,
            ),
          ),
          labelStyle: TextStyle(color: Colors.white.withAlpha(140)),
          hintStyle: TextStyle(color: Colors.white.withAlpha(100)),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6C63FF),
            foregroundColor: Colors.white,
            elevation: 4,
            shadowColor: const Color(0xFF6C63FF).withAlpha(80),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      initialRoute: '/lock',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/lock':
            return _pageRoute(const LockScreen(), settings);
          case '/platforms':
            return _pageRoute(const PlatformSelectScreen(), settings);
          case '/home':
            return _pageRoute(const KnowledgeHomeScreen(), settings);
          case '/processing':
            final args = settings.arguments as Map<String, String>;
            return _pageRoute(
              ProcessingScreen(url: args['url']!, platform: args['platform']!),
              settings,
            );
          case '/article':
            final articleId = settings.arguments as String;
            return _pageRoute(ArticleDetailScreen(articleId: articleId), settings);
          case '/qa':
            return _pageRoute(const QaScreen(), settings);
          case '/settings':
            return _pageRoute(const SettingsScreen(), settings);
          default:
            return _pageRoute(const LockScreen(), settings);
        }
      },
    );
  }

  PageRouteBuilder _pageRoute(Widget page, RouteSettings settings) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.05, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 350),
    );
  }
}
