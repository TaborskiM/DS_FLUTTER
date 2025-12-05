import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';
import '../models/user_model.dart';

class AuthService {
  static const String _usersKey = 'local_users_map_v1';
  static const String _currentUserKey = 'local_current_user_v1';

  static String hashPassword(String plain) {
    final bytes = utf8.encode(plain);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }


  Future<Map<String, String>> _loadUsersMap() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_usersKey);
    if (jsonStr == null || jsonStr.isEmpty) return {};
    final Map<String, dynamic> raw = json.decode(jsonStr) as Map<String, dynamic>;
    return raw.map((k, v) => MapEntry(k, v.toString()));
  }

  Future<void> _saveUsersMap(Map<String, String> map) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usersKey, json.encode(map));
  }


  Future<bool> registerUser(UserModel user) async {
    final users = await _loadUsersMap();
    final key = user.username.toLowerCase();
    if (users.containsKey(key)) {
      return false;
    }
    users[key] = user.toJson();
    await _saveUsersMap(users);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentUserKey, key);
    return true;
  }

  Future<UserModel?> login(String usernameOrEmail, String plainPassword) async {
    final users = await _loadUsersMap();
    final hashed = AuthService.hashPassword(plainPassword);

    final key = usernameOrEmail.toLowerCase();
    if (users.containsKey(key)) {
      final u = UserModel.fromJson(users[key]!);
      if (u.passwordHash == hashed) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_currentUserKey, key);
        return u;
      }
      return null;
    }

    for (final v in users.values) {
      final u = UserModel.fromJson(v);
      if (u.email.toLowerCase() == usernameOrEmail.toLowerCase() && u.passwordHash == hashed) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_currentUserKey, u.username.toLowerCase());
        return u;
      }
    }
    return null;
  }

  Future<UserModel?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_currentUserKey);
    if (key == null) return null;
    final users = await _loadUsersMap();
    final data = users[key.toLowerCase()];
    if (data == null) return null;
    return UserModel.fromJson(data);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
  }

  Future<UserModel?> updateUser(UserModel updated) async {
    final users = await _loadUsersMap();
    final key = updated.username.toLowerCase();
    if (!users.containsKey(key)) return null;
    users[key] = updated.toJson();
    await _saveUsersMap(users);
    return updated;
  }

  Future<void> deleteUser(String username) async {
    final users = await _loadUsersMap();
    users.remove(username.toLowerCase());
    await _saveUsersMap(users);
    final prefs = await SharedPreferences.getInstance();
    final cur = prefs.getString(_currentUserKey);
    if (cur != null && cur.toLowerCase() == username.toLowerCase()) {
      await prefs.remove(_currentUserKey);
    }
  }

  Future<UserModel?> addPointsForCurrentUser(int pointsToAdd) async {
    final prefs = await SharedPreferences.getInstance();
    final currentKey = prefs.getString(_currentUserKey);
    if (currentKey == null) return null;

    final users = await _loadUsersMap();
    final key = currentKey.toLowerCase();
    final raw = users[key];
    if (raw == null) return null;

    final user = UserModel.fromJson(raw);

    final updated = user.copyWith(points: user.points + pointsToAdd);

    users[key] = updated.toJson();
    await _saveUsersMap(users);

    await prefs.setString(_currentUserKey, key);

    return updated;
  }
}
