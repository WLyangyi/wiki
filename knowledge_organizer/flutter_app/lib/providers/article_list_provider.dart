import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/article.dart';
import '../services/api_service.dart';

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

class ArticleListState {
  final List<Article> articles;
  final bool isLoading;
  final String? error;
  final int total;
  final int page;
  final int pageSize;
  final String? platformFilter;

  const ArticleListState({
    this.articles = const [],
    this.isLoading = false,
    this.error,
    this.total = 0,
    this.page = 1,
    this.pageSize = 20,
    this.platformFilter,
  });

  ArticleListState copyWith({
    List<Article>? articles,
    bool? isLoading,
    String? error,
    int? total,
    int? page,
    int? pageSize,
    String? platformFilter,
  }) {
    return ArticleListState(
      articles: articles ?? this.articles,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      total: total ?? this.total,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      platformFilter: platformFilter ?? this.platformFilter,
    );
  }

  bool get hasMore => articles.length < total;
}

class ArticleListNotifier extends StateNotifier<ArticleListState> {
  final ApiService _api;

  ArticleListNotifier(this._api) : super(const ArticleListState());

  Future<void> loadArticles({bool refresh = false}) async {
    final page = refresh ? 1 : state.page;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = await _api.getArticles(
        page: page,
        pageSize: state.pageSize,
        platform: state.platformFilter,
      );
      final items = (data['items'] as List)
          .map((j) => Article.fromJson(j as Map<String, dynamic>))
          .toList();
      state = state.copyWith(
        articles: refresh ? items : [...state.articles, ...items],
        isLoading: false,
        total: data['total'] as int,
        page: (data['page'] as int) + 1,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setPlatformFilter(String? platform) {
    state = state.copyWith(platformFilter: platform);
    loadArticles(refresh: true);
  }

  Future<void> deleteArticle(String id) async {
    try {
      await _api.deleteArticle(id);
      state = state.copyWith(
        articles: state.articles.where((a) => a.id != id).toList(),
        total: state.total - 1,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final articleListProvider =
    StateNotifierProvider<ArticleListNotifier, ArticleListState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return ArticleListNotifier(api);
});
