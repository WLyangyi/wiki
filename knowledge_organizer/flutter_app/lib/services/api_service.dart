import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final int code;
  final String message;
  const ApiException(this.code, this.message);
  @override
  String toString() => 'ApiException($code): $message';
}

class ApiService {
  final String baseUrl;
  final http.Client _client;

  ApiService({this.baseUrl = 'http://localhost:8000'})
      : _client = http.Client();

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode == 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['code'] == 0) {
        return body['data'];
      }
      throw ApiException(body['code'] as int, body['message'] as String);
    }
    throw ApiException(response.statusCode, '请求失败: ${response.reasonPhrase}');
  }

  Future<Map<String, dynamic>> healthCheck() async {
    final response = await _client.get(Uri.parse('$baseUrl/health'));
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> fetchPreview(String url, String platform) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/fetch'),
      headers: _headers,
      body: jsonEncode({'url': url, 'platform': platform}),
    );
    return _handleResponse(response) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> triggerProcess(
      String url, String platform, {String? title}) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/process'),
      headers: _headers,
      body: jsonEncode({
        'url': url,
        'platform': platform,
        if (title != null) 'title': title,
      }),
    );
    return _handleResponse(response) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getArticles({
    int page = 1,
    int pageSize = 20,
    String? platform,
  }) async {
    final params = <String, String>{
      'page': page.toString(),
      'page_size': pageSize.toString(),
      if (platform != null) 'platform': platform,
    };
    final uri = Uri.parse('$baseUrl/api/articles').replace(queryParameters: params);
    final response = await _client.get(uri, headers: _headers);
    return _handleResponse(response) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getArticle(String id) async {
    final response = await _client.get(
      Uri.parse('$baseUrl/api/articles/$id'),
      headers: _headers,
    );
    return _handleResponse(response) as Map<String, dynamic>;
  }

  Future<void> deleteArticle(String id) async {
    final response = await _client.delete(
      Uri.parse('$baseUrl/api/articles/$id'),
      headers: _headers,
    );
    _handleResponse(response);
  }

  Future<Stream<String>> askQuestion(String question,
      {String? apiKey}) async {
    final request = http.Request(
      'POST',
      Uri.parse('$baseUrl/api/qa'),
    );
    request.headers.addAll({
      'Content-Type': 'application/json',
      'Accept': 'text/event-stream',
      'Cache-Control': 'no-cache',
      if (apiKey != null) 'X-API-Key': apiKey,
    });
    request.body = jsonEncode({'question': question});

    final streamedResponse = await _client.send(request);
    if (streamedResponse.statusCode != 200) {
      throw ApiException(streamedResponse.statusCode, '问答请求失败');
    }

    return streamedResponse.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .where((line) => line.startsWith('data: '))
        .map((line) => line.substring(6));
  }

  Future<Map<String, dynamic>> getSettings() async {
    final response = await _client.get(
      Uri.parse('$baseUrl/api/settings'),
      headers: _headers,
    );
    return _handleResponse(response) as Map<String, dynamic>;
  }

  Future<void> updateSettings(Map<String, String> updates) async {
    final response = await _client.put(
      Uri.parse('$baseUrl/api/settings'),
      headers: _headers,
      body: jsonEncode(updates),
    );
    _handleResponse(response);
  }

  Future<void> changePassword(String oldPassword, String newPassword) async {
    final response = await _client.put(
      Uri.parse('$baseUrl/api/settings/password'),
      headers: _headers,
      body: jsonEncode({
        'old_password': oldPassword,
        'new_password': newPassword,
      }),
    );
    _handleResponse(response);
  }

  void dispose() {
    _client.close();
  }
}

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());
