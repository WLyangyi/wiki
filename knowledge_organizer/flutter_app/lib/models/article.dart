class Article {
  final String id;
  final String platform;
  final String url;
  final String title;
  final String? rawPath;
  final String? wikiPath;
  final String? summary;
  final List<String> tags;
  final String status;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? wikiContent;

  const Article({
    required this.id,
    required this.platform,
    required this.url,
    required this.title,
    this.rawPath,
    this.wikiPath,
    this.summary,
    this.tags = const [],
    this.status = 'pending',
    this.errorMessage,
    required this.createdAt,
    required this.updatedAt,
    this.wikiContent,
  });

  factory Article.fromJson(Map<String, dynamic> json) {
    return Article(
      id: json['id'] as String,
      platform: json['platform'] as String,
      url: json['url'] as String,
      title: json['title'] as String? ?? '',
      rawPath: json['raw_path'] as String?,
      wikiPath: json['wiki_path'] as String?,
      summary: json['summary'] as String?,
      tags: _parseTags(json['tags']),
      status: json['status'] as String? ?? 'pending',
      errorMessage: json['error_message'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? '') ?? DateTime.now(),
      wikiContent: json['wiki_content'] as String?,
    );
  }

  static List<String> _parseTags(dynamic tags) {
    if (tags == null) return [];
    if (tags is List) return tags.cast<String>();
    if (tags is String && tags.isNotEmpty) {
      return tags.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList();
    }
    return [];
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'platform': platform,
        'url': url,
        'title': title,
        'raw_path': rawPath,
        'wiki_path': wikiPath,
        'summary': summary,
        'tags': tags,
        'status': status,
        'error_message': errorMessage,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  String get platformLabel {
    switch (platform) {
      case 'wechat':
        return '微信公众号';
      case 'douyin':
        return '抖音';
      case 'bilibili':
        return 'B站';
      default:
        return platform;
    }
  }

  bool get isProcessing => status == 'processing';
  bool get isDone => status == 'done';
  bool get isFailed => status == 'failed';
}
