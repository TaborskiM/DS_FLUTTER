import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ds_flutter/routes.dart';
import 'package:ds_flutter/data/services/auth_service.dart';
import 'package:ds_flutter/data/models/user_model.dart';
import 'package:ds_flutter/data/services/gamification_service.dart';
import 'package:ds_flutter/constants/points.dart';


class HomePageFuturistic extends StatefulWidget {
  const HomePageFuturistic({Key? key}) : super(key: key);

  @override
  State<HomePageFuturistic> createState() => _HomePageFuturisticState();
}

class _HomePageFuturisticState extends State<HomePageFuturistic>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _fadeIn;

  UserModel? _currentUser;

  final List<Map<String, dynamic>> _games = [
    {
      'title': 'غابة المستقبل',
      'background': 'assets/images/forest.jpg',
      'progress': 0.0,
      'route': AppRoutes.forest,
      'locked': false,
    },
    {
      'title': 'الشاطئ النظيف',
      'background': 'assets/images/beach.jpg',
      'progress': 0.0,
      'route': AppRoutes.beach,
      'locked': false,
    },
    {
      'title': 'مهمة إعادة التدوير',
      'background': 'assets/images/recycling.jpg',
      'progress': 0.0,
      'route': AppRoutes.recycle,
      'locked': false,
    },
    {
      'title': 'لغز توفير الطاقة',
      'background': 'assets/images/energy_saving.jpg',
      'progress': 0.0,
      'route': AppRoutes.energy_saver,
      'locked': false,
    },
    {
      'title': 'لعبة المسابقات',
      'background': 'assets/images/quiz.jpg',
      'progress': 0.0,
      'route': AppRoutes.quiz,
      'locked': false,
    },
    {
      'title': 'درون التنظيف',
      'background': 'assets/images/drone.jpg',
      'progress': 0.0,
      'route': AppRoutes.drone,
      'locked': false,
    },
  ];

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeIn = CurvedAnimation(parent: _anim, curve: Curves.easeIn);
    Future.delayed(const Duration(milliseconds: 150), () => _anim.forward());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthService>(context, listen: false);
    _currentUser = auth.currentUser;

    if (_currentUser != null) {
      GamificationService.instance
          .syncFromPoints(_currentUser!.points);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _logout() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    await auth.logout();

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  Future<void> _reloadUser() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final user = await auth.getCurrentUser();

    if (!mounted) return;
    setState(() => _currentUser = user);
  }

  void _onCardTap(Map<String, dynamic> item) async {
    final locked = (item['locked'] ?? false) as bool;
    if (locked) {
      _showLockedDialog(item['title'] as String);
      return;
    }

    final route = item['route'];
    if (route is String) {
      final res = await Navigator.pushNamed(context, route);
      if (res == true) {
        await _reloadUser();
      }
      return;
    }
  }

  void _showLockedDialog(String title) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: const EdgeInsets.only(top: 12, left: 16, right: 16, bottom: 18),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 6,
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'قيد التطوير',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey.shade900,
                  ),
                ),
                const SizedBox(height: 12),
                Text('اللعبة "$title" قيد التطوير حالياً — سنضيفها قريباً!'),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E5FF),
                      foregroundColor: Colors.black87,
                    ),
                    child: const Text('حسناً'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF061021),

        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: const SizedBox.shrink(),
          actions: [
            PopupMenuButton<String>(
              color: const Color(0xFF0D1E2D),
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onSelected: (value) {
                if (value == "profile") {
                  Navigator.pushNamed(context, '/profile');
                } else if (value == "logout") {
                  _logout();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: "profile",
                  child: Row(
                    children: const [
                      Icon(Icons.person, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        "الملف الشخصي",
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: "logout",
                  child: Row(
                    children: const [
                      Icon(Icons.logout, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        "تسجيل الخروج",
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),

        body: _buildBody(auth),
        floatingActionButton: FloatingActionButton(
          onPressed: () => Navigator.pushNamed(context, AppRoutes.chat),
          backgroundColor: const Color(0xFF00E5FF),
          child: const Icon(Icons.chat_bubble, color: Colors.black87),
        ),
      ),
    );
  }

  Widget _buildBody(AuthService auth) {
    return SafeArea(
      child: Stack(
        children: [
          Positioned.fill(child: _backgroundDecoration()),
          Column(
            children: [
              const SizedBox(height: 12),
              _neonHeader(auth),

              Transform.translate(
                offset: const Offset(0, -22),
                child: Center(
                  child: Container(
                    width: 140,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF00E5FF), Color(0xFFB388FF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF00E5FF).withOpacity(0.25),
                          blurRadius: 28,
                          spreadRadius: 4,
                        ),
                      ],
                      border: Border.all(
                        color: Colors.white.withOpacity(0.15),
                        width: 3,
                      ),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/logo/logo.png', // <-- use transparent PNG here
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 6),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: _buildGameGrid(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _neonHeader(AuthService auth) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 110,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF061A2B), Color(0xFF062435)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.36),
                blurRadius: 24,
                offset: const Offset(0, 8),
              )
            ],
            border: Border.all(color: Colors.white.withOpacity(0.02)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _NeonStat(number: '6', label: 'الألعاب', icon: Icons.videogame_asset),
                _NeonStat(
                  number: '${auth.currentUser?.points ?? 0}',
                  label: 'النقاط',
                  icon: Icons.star,
                ),
                AnimatedBuilder(
                  animation: GamificationService.instance,
                  builder: (context, _) {
                    final level = GamificationService.instance.level;
                    return _NeonStat(
                      number: '$level',
                      label: 'المستوى',
                      icon: Icons.emoji_events,
                    );
                  },
                ),

              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGameGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 720 ? 2 : 1;
        return GridView.builder(
          padding: const EdgeInsets.only(bottom: 20),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 1.6,
          ),
          itemCount: _games.length,
          itemBuilder: (ctx, idx) {
            final item = _games[idx];
            return _FrostedGameCard(
              title: item['title'] as String,
              iconAsset: item['icon'] as String?,
              backgroundAsset: item['background'] as String?,
              progress: (item['progress'] as num).toDouble(),
              locked: (item['locked'] ?? false) as bool,
              onTap: () => _onCardTap(item),
            );
          },
        );
      },
    );
  }

  Widget _backgroundDecoration() {
    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF061021), Color(0xFF071A2A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        ),
        Positioned(
          top: -40,
          right: -60,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [const Color(0xFF00E5FF).withOpacity(0.08), Colors.transparent],
              ),
            ),
          ),
        ),
        Positioned(
          left: -40,
          bottom: -40,
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [const Color(0xFFB388FF).withOpacity(0.06), Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NeonStat extends StatelessWidget {
  final String number;
  final String label;
  final IconData icon;
  const _NeonStat({
    Key? key,
    required this.number,
    required this.label,
    required this.icon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      height: 86,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.04)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            number,
            style: TextStyle(
              color: Colors.white.withOpacity(0.95),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: const Color(0xFF00E5FF)),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: Colors.white.withOpacity(0.8))),
            ],
          ),
        ],
      ),
    );
  }
}

class _FrostedGameCard extends StatelessWidget {
  final String title;
  final String? iconAsset;
  final String? backgroundAsset;
  final double progress;
  final bool locked;
  final VoidCallback onTap;

  const _FrostedGameCard({
    Key? key,
    required this.title,
    required this.progress,
    required this.onTap,
    this.iconAsset,
    this.backgroundAsset,
    this.locked = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final safeProgress = progress.clamp(0.0, 1.0);

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            if (backgroundAsset != null)
              Positioned.fill(
                child: Image.asset(
                  backgroundAsset!,
                  fit: BoxFit.cover,
                ),
              ),

            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 0, sigmaY: 0),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.03)),
                  ),
                  child: Stack(
                    children: [
                      if (backgroundAsset == null)
                        Positioned(
                          left: 12,
                          top: 12,
                          child: iconAsset != null
                              ? Image.asset(iconAsset!, width: 44, height: 44)
                              : const Icon(Icons.eco, color: Colors.white),
                        ),

                      if (locked)
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.95),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: const [
                                Icon(Icons.lock, size: 16),
                                SizedBox(width: 6),
                                Text(
                                  'قيد التطوير',
                                  style: TextStyle(
                                      fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),

                      Positioned(
                        left: 12,
                        right: 14,
                        bottom: 26,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            if (!locked)
                              const Icon(Icons.chevron_left, color: Colors.white70),
                          ],
                        ),
                      ),

                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 8,
                        child: LinearProgressIndicator(
                          value: safeProgress,
                          backgroundColor: Colors.white.withOpacity(0.06),
                          valueColor:
                          const AlwaysStoppedAnimation<Color>(Color(0xFF00E5FF)),
                          minHeight: 6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
