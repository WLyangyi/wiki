import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  final FlutterSecureStorage _storage;
  static const _passwordKey = 'app_password';
  static const _apiKeyKey = 'api_key';

  SecureStorageService() : _storage = const FlutterSecureStorage();

  AndroidOptions get _androidOptions =>
      const AndroidOptions(encryptedSharedPreferences: true);

  Future<void> savePassword(String password) async {
    await _storage.write(key: _passwordKey, value: password);
  }

  Future<String?> readPassword() async {
    return await _storage.read(key: _passwordKey);
  }

  Future<void> deletePassword() async {
    await _storage.delete(key: _passwordKey);
  }

  Future<bool> hasPassword() async {
    final pwd = await _storage.read(key: _passwordKey);
    return pwd != null && pwd.isNotEmpty;
  }

  Future<void> saveApiKey(String apiKey) async {
    await _storage.write(key: _apiKeyKey, value: apiKey);
  }

  Future<String?> readApiKey() async {
    return await _storage.read(key: _apiKeyKey);
  }

  Future<void> deleteApiKey() async {
    await _storage.delete(key: _apiKeyKey);
  }

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
