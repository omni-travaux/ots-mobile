import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class UserInfo {
  final String username;     // preferred_username
  final String? email;
  final String? fullName;    // name
  final String? firstName;   // given_name
  final String? lastName;    // family_name
  final String? sub;         // user ID

  const UserInfo({
    required this.username,
    this.email,
    this.fullName,
    this.firstName,
    this.lastName,
    this.sub,
  });

  /// Best display name: full name → username
  String get displayName => fullName?.trim().isNotEmpty == true ? fullName! : username;

  /// First name for greetings: given_name → first word of name → username
  String get greetingName {
    if (firstName?.trim().isNotEmpty == true) return firstName!;
    final first = fullName?.trim().split(' ').first;
    if (first?.isNotEmpty == true) return first!;
    return username;
  }

  /// Initials for avatar (up to 2 letters)
  String get initials {
    if (firstName != null && lastName != null) {
      return '${firstName![0]}${lastName![0]}'.toUpperCase();
    }
    if (fullName != null && fullName!.trim().isNotEmpty) {
      final parts = fullName!.trim().split(' ');
      if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      return parts[0][0].toUpperCase();
    }
    return username.isNotEmpty ? username[0].toUpperCase() : 'U';
  }
}

class JwtService {
  final _storage = const FlutterSecureStorage();

  Future<UserInfo?> getUserInfo() async {
    final token = await _storage.read(key: 'access_token');
    if (token == null) return null;
    try {
      final parts = token.split('.');
      if (parts.length < 2) return null;
      final normalized = base64Url.normalize(parts[1]);
      final payload = jsonDecode(utf8.decode(base64Url.decode(normalized))) as Map<String, dynamic>;

      return UserInfo(
        username: payload['preferred_username'] as String? ?? 'Utilisateur',
        email: payload['email'] as String?,
        fullName: payload['name'] as String?,
        firstName: payload['given_name'] as String?,
        lastName: payload['family_name'] as String?,
        sub: payload['sub'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}

final jwtServiceProvider = Provider<JwtService>((ref) => JwtService());

final userInfoProvider = FutureProvider<UserInfo?>((ref) async {
  return ref.read(jwtServiceProvider).getUserInfo();
});
