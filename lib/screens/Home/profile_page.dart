// lib/pages/profile_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/services/gamification_service.dart';
import '../../widgets/level_card.dart';
import '../../data/services/auth_service.dart';
import '../../data/store_items.dart';
class ProfilePage extends StatefulWidget {
  const ProfilePage({Key? key}) : super(key: key);

  static const routeName = '/profile';

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  void initState() {
    super.initState();
    // Load XP & badges if not already loaded
    GamificationService.instance.loadFromStorage();
  }

  @override
  Widget build(BuildContext context) {
    final g = GamificationService.instance;
    final auth = context.watch<AuthService>();
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const LevelCard(),
            const SizedBox(height: 16),

            /// --- Player Card ---
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      child: Icon(Icons.person),
                    ),
                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Player',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),

                          Text(
                            'Total XP: ${g.xp}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),

                          const SizedBox(height: 8),

                          ElevatedButton(
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Reset progress?'),
                                  content: const Text(
                                      'This will reset XP and badges.'),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        GamificationService.instance.reset();
                                        Navigator.pop(ctx);
                                      },
                                      child: const Text('Reset'),
                                    ),
                                  ],
                                ),
                              );
                            },
                            child: const Text('Reset progress'),
                          ),
                          const SizedBox(height: 8),

                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pushNamed(context, '/store');
                            },
                            icon: const Icon(Icons.store),
                            label: const Text('Open Store'),
                          ),

                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            /// --- Badges Header ---
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Badges',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            const SizedBox(height: 8),

            /// --- Badges List ---
            AnimatedBuilder(
              animation: GamificationService.instance,
              builder: (context, _) {
                final badges = GamificationService.instance.badges;

                if (badges.isEmpty) {
                  return Text(
                    'No badges yet — play games to earn badges!',
                    style: Theme.of(context).textTheme.bodySmall,
                  );
                }

                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: badges.map((b) {
                    return Chip(
                      label: Text(b),
                      avatar: const Icon(Icons.star_border),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 24),

            /// --- Store Items Header ---
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Purchased Items',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),

            const SizedBox(height: 8),

            /// --- Store Items List ---
            if (user == null || user.ownedItems.isEmpty)
              Text(
                'No items purchased yet — visit the store!',
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: user.ownedItems.map((id) {
                  final item = storeItems.firstWhere(
                        (i) => i.id == id,
                    orElse: () => StoreItem(
                      id: id,
                      name: id,
                      price: 0,
                      icon: '❓',
                    ),
                  );

                  return Chip(
                    avatar: Text(item.icon),
                    label: Text(item.name),
                  );
                }).toList(),
              ),

          ],
        ),
      ),
    );
  }
}
