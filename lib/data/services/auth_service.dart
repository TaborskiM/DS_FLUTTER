import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';
import 'package:ds_flutter/constants/points.dart';
import '../store_items.dart';
import '../models/user_model.dart';

class AuthService extends ChangeNotifier {
  static const String _usersKey = 'local_users_map_v1';
  static const String _currentUserKey = 'local_current_user_v1';

  UserModel? _currentUser;
  bool _initializing = true;
  bool _loading = false;
  String? _error;

  // ---------------------------
  // Public Getters (REQUIRED)
  // ---------------------------
  bool get isInitializing => _initializing;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _loading;
  UserModel? get currentUser => _currentUser;
  String? get error => _error;

  AuthService() {
    _initialize();
  }

  // ---------------------------
  // Initialization
  // ---------------------------
  Future<void> _initialize() async {
    _initializing = true;
    notifyListeners();

    _currentUser = await getCurrentUser();

    _initializing = false;
    notifyListeners();
  }

  // ---------------------------
  // Password hashing
  // ---------------------------
  static String hashPassword(String plain) {
    final bytes = utf8.encode(plain);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // ---------------------------
  // User storage helpers
  // ---------------------------
  Future<Map<String, String>> _loadUsersMap() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_usersKey);
    if (jsonStr == null || jsonStr.isEmpty) return {};
    final Map<String, dynamic> raw = json.decode(jsonStr);
    return raw.map((k, v) => MapEntry(k, v.toString()));
  }

  Future<void> _saveUsersMap(Map<String, String> map) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usersKey, json.encode(map));
  }

  // ---------------------------
  // Register
  // ---------------------------
  Future<bool> registerUser(UserModel user) async {
    _loading = true;
    _error = null;
    notifyListeners();

    final users = await _loadUsersMap();
    final key = user.username.toLowerCase();

    if (users.containsKey(key)) {
      _error = "اسم المستخدم مستخدم بالفعل";
      _loading = false;
      notifyListeners();
      return false;
    }

    users[key] = user.toJson();
    await _saveUsersMap(users);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentUserKey, key);

    _currentUser = user;

    _loading = false;
    notifyListeners();
    return true;
  }

  // ---------------------------
  // Login
  // ---------------------------
  Future<bool> login(String usernameOrEmail, String plainPassword) async {
    _loading = true;
    _error = null;
    notifyListeners();

    final users = await _loadUsersMap();
    final hashed = hashPassword(plainPassword);

    final key = usernameOrEmail.toLowerCase();

    // login by username
    if (users.containsKey(key)) {
      final user = UserModel.fromJson(users[key]!);
      if (user.passwordHash == hashed) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_currentUserKey, key);

        _currentUser = user;
        _loading = false;
        notifyListeners();
        return true;
      }
      _error = "كلمة المرور غير صحيحة";
      _loading = false;
      notifyListeners();
      return false;
    }

    // login by email
    for (final raw in users.values) {
      final user = UserModel.fromJson(raw);
      if (user.email.toLowerCase() == usernameOrEmail.toLowerCase()) {
        if (user.passwordHash == hashed) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_currentUserKey, user.username.toLowerCase());

          _currentUser = user;
          _loading = false;
          notifyListeners();
          return true;
        }
        _error = "كلمة المرور غير صحيحة";
        _loading = false;
        notifyListeners();
        return false;
      }
    }

    _error = "المستخدم غير موجود";
    _loading = false;
    notifyListeners();
    return false;
  }

  // ---------------------------
  // Load current user
  // ---------------------------
  Future<UserModel?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_currentUserKey);

    if (key == null) return null;

    final users = await _loadUsersMap();
    final data = users[key.toLowerCase()];
    if (data == null) return null;

    return UserModel.fromJson(data);
  }

  // ---------------------------
  // Logout
  // ---------------------------
  Future<void> logout() async {
    _loading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);

    _currentUser = null;

    _loading = false;
    notifyListeners();
  }

  // ---------------------------
  // Update user
  // ---------------------------
  Future<UserModel?> updateUser(UserModel updated) async {
    final users = await _loadUsersMap();
    final key = updated.username.toLowerCase();

    if (!users.containsKey(key)) return null;

    users[key] = updated.toJson();
    await _saveUsersMap(users);

    _currentUser = updated;
    notifyListeners();

    return updated;
  }

  // ---------------------------
  // Delete user
  // ---------------------------
  Future<void> deleteUser(String username) async {
    final users = await _loadUsersMap();
    users.remove(username.toLowerCase());
    await _saveUsersMap(users);

    final prefs = await SharedPreferences.getInstance();
    final cur = prefs.getString(_currentUserKey);

    if (cur != null && cur.toLowerCase() == username.toLowerCase()) {
      await prefs.remove(_currentUserKey);
      _currentUser = null;
    }

    notifyListeners();
  }

  // ---------------------------
  // Add points to current user
  // ---------------------------
  Future<UserModel?> addPointsForCurrentUser(int pointsToAdd) async {
    final prefs = await SharedPreferences.getInstance();
    final currentKey = prefs.getString(_currentUserKey);

    if (currentKey == null) return null;

    final users = await _loadUsersMap();
    final raw = users[currentKey.toLowerCase()];
    if (raw == null) return null;

    final user = UserModel.fromJson(raw);
    final updated = user.copyWith(points: user.points + pointsToAdd);

    users[currentKey.toLowerCase()] = updated.toJson();
    await _saveUsersMap(users);

    // 🔥 ADD GAMIFICATION HERE (OPTION A)
    PointsService.instance.addPoints(pointsToAdd);

    _currentUser = updated;
    notifyListeners();

    return updated;
  }
  Future<bool> buyItem(StoreItem item) async {
    if (_currentUser == null) return false;

    // Already owned
    if (_currentUser!.ownedItems.contains(item.id)) {
      _error = "العنصر تم شراؤه مسبقًا";
      notifyListeners();
      return false;
    }

    // Not enough points
    if (_currentUser!.points < item.price) {
      _error = "النقاط غير كافية";
      notifyListeners();
      return false;
    }

    final prefs = await SharedPreferences.getInstance();
    final currentKey = prefs.getString(_currentUserKey);
    if (currentKey == null) return false;

    final users = await _loadUsersMap();
    final raw = users[currentKey.toLowerCase()];
    if (raw == null) return false;

    final user = UserModel.fromJson(raw);

    final updatedUser = user.copyWith(
      points: user.points - item.price,
      ownedItems: [...user.ownedItems, item.id],
    );

    users[currentKey.toLowerCase()] = updatedUser.toJson();
    await _saveUsersMap(users);

    _currentUser = updatedUser;
    notifyListeners();

    return true;
  }

}
