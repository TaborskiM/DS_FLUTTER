// lib/services/gamification_service.dart
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GamificationService extends ChangeNotifier {
  static const _xpKey = 'user_xp';
  static const _badgesKey = 'user_badges';

  GamificationService._internal();

  static final GamificationService instance = GamificationService._internal();

  int _xp = 0;
  List<String> _badges = [];

  int get xp => _xp;
  List<String> get badges => List.unmodifiable(_badges);

  /// Compute level from xp using progressive thresholds.
  /// Level 1: 0..(baseXp-1), Level 2: baseXp..(2*baseXp-1) etc. with scaling.
  int get level {
    // We'll use a scalable threshold formula: xp required for level n = base * n^1.4
    const base = 300; // base XP for level 1->2
    double lvl = 1;
    while (_xp >= _xpForLevel(lvl)) {
      lvl++;
      // safety cap
      if (lvl > 1000) break;
    }
    return (lvl - 1).toInt() + 1;
  }

  /// XP required to reach level (level starting at 1).
  int xpForNextLevel() {
    int current = level;
    return _xpForLevel(current.toDouble()).toInt();
  }
  void syncFromPoints(int points) {
    if (_xp > 0) return; // prevent double sync
    _xp = points * 5; // same multiplier as PointsService
    notifyListeners();
  }

  double progressToNextLevel() {
    int currLevel = level;
    double currLevelXp = _xpForLevel(currLevel - 1);
    double nextLevelXp = _xpForLevel(currLevel.toDouble());
    if (nextLevelXp - currLevelXp == 0) return 0.0;
    return (_xp - currLevelXp) / (nextLevelXp - currLevelXp);
  }

  /// Add xp and optionally a badge name if awarded.
  Future<void> addXp(int amount, {String? badge}) async {
    if (amount <= 0) return;
    _xp += amount;
    if (badge != null && badge.isNotEmpty) {
      if (!_badges.contains(badge)) _badges.add(badge);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_xpKey, _xp);
    await prefs.setStringList(_badgesKey, _badges);
  }

  Future<void> reset() async {
    _xp = 0;
    _badges = [];
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_xpKey);
    await prefs.remove(_badgesKey);
  }

  Future<void> loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    _xp = prefs.getInt(_xpKey) ?? 0;
    _badges = prefs.getStringList(_badgesKey) ?? [];
    notifyListeners();
  }

  // Private helper: xp threshold formula (monotonic increasing)
  double _xpForLevel(double level) {
    // level 0 xp = 0
    if (level <= 0) return 0;
    const base = 300.0;
    // exponent > 1 gives escalating cost per level
    return base * math.pow(level, 1.4);
  }
}
