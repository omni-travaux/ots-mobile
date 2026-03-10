import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_service.dart';
import 'auth_provider.dart';

class AuthNotifier extends Notifier<bool> {
  @override
  bool build() {
    // Initialize asynchronously; start with false
    Future.microtask(() async {
      state = await ref.read(authServiceProvider).isLoggedIn();
    });
    return false;
  }

  Future<void> login(String username, String password) async {
    final authService = ref.read(authServiceProvider);
    await authService.login(username, password);
    await authService.saveUsername(username);
    state = true;
  }

  Future<void> logout() async {
    await ref.read(authServiceProvider).logout();
    state = false;
  }

  void forceLogout() {
    ref.read(authServiceProvider).logout();
    state = false;
  }
}

final authNotifierProvider = NotifierProvider<AuthNotifier, bool>(() {
  return AuthNotifier();
});
