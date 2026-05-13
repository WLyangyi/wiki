import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/secure_storage_service.dart';

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

enum AuthStatus { loading, locked, unlocked, firstTime }

class AuthState {
  final AuthStatus status;
  final String? error;

  const AuthState({this.status = AuthStatus.loading, this.error});

  AuthState copyWith({AuthStatus? status, String? error}) {
    return AuthState(status: status ?? this.status, error: error);
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final SecureStorageService _storage;

  AuthNotifier(this._storage) : super(const AuthState()) {
    _checkInitialState();
  }

  Future<void> _checkInitialState() async {
    final hasPassword = await _storage.hasPassword();
    state = state.copyWith(
      status: hasPassword ? AuthStatus.locked : AuthStatus.firstTime,
    );
  }

  Future<bool> unlock(String password) async {
    final stored = await _storage.readPassword();
    if (stored == password) {
      state = state.copyWith(status: AuthStatus.unlocked);
      return true;
    }
    if (state.status == AuthStatus.firstTime && password.length >= 4) {
      await _storage.savePassword(password);
      state = state.copyWith(status: AuthStatus.unlocked);
      return true;
    }
    state = state.copyWith(error: '密码不正确');
    return false;
  }

  void lock() {
    state = state.copyWith(status: AuthStatus.locked);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return AuthNotifier(storage);
});
