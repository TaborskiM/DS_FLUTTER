// lib/points.dart
import 'package:flutter/foundation.dart';
import '../data/services/gamification_service.dart';

/// Points awarded per difficulty level.
/// Games using these values do NOT need to change.
const Map<String, int> kPointsByDifficulty = {
  'easy': 50,
  'medium': 100,
  'hard': 200,
};

class PointsService extends ChangeNotifier {
  static final PointsService instance = PointsService._internal();

  PointsService._internal();

  int _points = 0;

  int get points => _points;

  /// Called by games: PointsService.instance.addPoints(amount)
  /// This now ALSO gives XP automatically.
  Future<void> addPoints(int amount) async {
    if (amount <= 0) return;

    // Add normal points.
    _points += amount;
    notifyListeners();

    // Convert points → XP (you can tune multiplier)
    final xpAmount = amount * 5; // Example: 1 point = 5 XP
    await GamificationService.instance.addXp(xpAmount);
  }

  /// Optional: award points based on difficulty string.
  /// Games that already call addPoints() will still work normally.
  Future<void> addPointsByDifficulty(String difficulty) async {
    final amount = kPointsByDifficulty[difficulty] ?? 0;
    await addPoints(amount);
  }

  void resetPoints() {
    _points = 0;
    notifyListeners();
  }
}
