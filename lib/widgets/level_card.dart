// lib/widgets/level_card.dart
import 'package:flutter/material.dart';
import '../data/services/gamification_service.dart';

class LevelCard extends StatelessWidget {
  const LevelCard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GamificationService.instance,
      builder: (context, _) {
        final g = GamificationService.instance;
        final level = g.level;
        final xp = g.xp;
        final nextXp = g.xpForNextLevel();
        final progress = g.progressToNextLevel().clamp(0.0, 1.0);

        return Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  child: Text(
                    '$level',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Level $level',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(value: progress),
                      const SizedBox(height: 6),
                      Text(
                        '$xp XP • Next: $nextXp XP',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.emoji_events_outlined),
              ],
            ),
          ),
        );
      },
    );
  }
}
