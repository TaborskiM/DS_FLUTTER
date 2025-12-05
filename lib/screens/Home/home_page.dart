import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:ds_flutter/routes.dart';
import 'package:ds_flutter/data/services/auth_service.dart';
import 'package:ds_flutter/data/models/user_model.dart';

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
  final AuthService _auth = AuthService();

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
      'icon': 'assets/icons/sea.png',
      'progress': 0.0,
      'route': AppRoutes.beach,
      'locked': false,
    },
    {
      'title': 'مهمة إعادة التدوير',
      'icon': 'assets/icons/recycle.png',
      'progress': 0.0,
      'route': AppRoutes.recycle,
      'locked': false,
    },
    {
      'title': 'تنظيف البحر',
      'icon': 'assets/icons/sea_2.png',
      'progress': 0.0,
      'route': null,
      'locked': true,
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

    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    final u = await _auth.getCurrentUser();
    if (!mounted) return;
    setState(() {
      _currentUser = u;
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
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
        // reload user (points updated)
        await _loadCurrentUser();
      }
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('فتح: ${item['title']}')),
    );
  }

  void _showLockedDialog(String title) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding:
          const EdgeInsets.only(top: 12, left: 16, right: 16, bottom: 18),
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
                Text(
                    'اللعبة "$title" قيد التطوير حالياً — سنضيفها قريباً! شكرًا لصبرك.'),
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF061021),
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(child: _backgroundDecoration()),
              Column(
                children: [
                  const SizedBox(height: 12),
                  _neonHeader(),
                  Transform.translate(
                    offset: const Offset(0, -22),
                    child: Center(
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                              colors: [Color(0xFF00E5FF), Color(0xFFB388FF)]),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00E5FF).withOpacity(0.14),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            )
                          ],
                          border: Border.all(color: Colors.white12),
                        ),
                        child: ClipOval(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Image.asset(
                              'assets/logo.png',
                              fit: BoxFit.contain,
                              errorBuilder: (c, e, s) =>
                              const Center(child: Text('🔆', style: TextStyle(fontSize: 36))),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: FadeTransition(
                      opacity: _fadeIn,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                vertical: 18, horizontal: 18),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.03),
                              borderRadius: BorderRadius.circular(18),
                              border:
                              Border.all(color: Colors.white.withOpacity(0.04)),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'ألعاب البيئة التعليمية',
                                  style: TextStyle(
                                      color: Colors.white.withOpacity(0.95),
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 10, horizontal: 12),
                                  decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.02),
                                      borderRadius: BorderRadius.circular(12)),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.eco,
                                          size: 18, color: Color(0xFF00E5FF)),
                                      const SizedBox(width: 8),
                                      Text(
                                          'اختر لعبة وابدأ رحلتك في حماية البيئة!',
                                          style: TextStyle(
                                              color: Colors.white.withOpacity(0.75))),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: LayoutBuilder(builder: (context, constraints) {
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
                      }),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        floatingActionButton: FloatingActionButton(
          onPressed: () => Navigator.pushNamed(context, AppRoutes.chat),
          backgroundColor: const Color(0xFF00E5FF),
          child: const Icon(Icons.chat_bubble, color: Colors.black87),
          tooltip: 'المساعد',
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      ),
    );
  }

  Widget _neonHeader() {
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
                end: Alignment.bottomRight),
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
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        colors: [Color(0xFF041825), Color(0xFF002F3A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight),
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _NeonStat(number: '3', label: 'الألعاب', icon: Icons.videogame_asset),
                      _NeonStat(number: '${_currentUser?.points ?? 0}', label: 'النقاط', icon: Icons.star),
                      _NeonStat(number: '-', label: 'المستوى', icon: Icons.emoji_events),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 6,
                top: 6,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.03),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white.withOpacity(0.04))),
                  child: IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: Icon(Icons.arrow_back_ios_new, color: Colors.white.withOpacity(0.9)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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
                )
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
        Positioned.fill(
          child: Opacity(
            opacity: 0.02,
            child: Image.asset('assets/grid_overlay.png', fit: BoxFit.cover, errorBuilder: (c, e, s) => const SizedBox.shrink()),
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
  const _NeonStat({Key? key, required this.number, required this.label, required this.icon}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      height: 86,
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.04))),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(number, style: TextStyle(color: Colors.white.withOpacity(0.95), fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 16, color: const Color(0xFF00E5FF)), const SizedBox(width: 6), Text(label, style: TextStyle(color: Colors.white.withOpacity(0.8)))]),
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

  LinearGradient _cardGradient(bool dark) {
    if (dark) {
      return const LinearGradient(colors: [Color(0xFF0F3B47), Color(0xFF052B34)]);
    }
    return const LinearGradient(colors: [Color(0xFF073D4F), Color(0xFF0A2E3A)]);
  }

  @override
  Widget build(BuildContext context) {
    final dark = (title.hashCode % 2 == 0);
    final safeProgress = (progress.clamp(0.0, 1.0) as double);

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // background image (full cover) if provided
            if (backgroundAsset != null)
              Positioned.fill(
                child: Image.asset(
                  backgroundAsset!,
                  fit: BoxFit.contain ,
                  errorBuilder: (c, e, s) => const SizedBox.shrink(),
                ),
              ),

            // Frosted glass overlay + gradient
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: backgroundAsset == null
                        ? _cardGradient(dark)
                        : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.black.withOpacity(0.35),
                        Colors.black.withOpacity(0.55),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.03)),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.36), blurRadius: 18, offset: const Offset(0, 8))],
                  ),
                  child: Stack(
                    children: [
                      // small icon in top-left when no background image
                      if (backgroundAsset == null)
                        Positioned(
                          left: 12,
                          top: 12,
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: iconAsset != null
                                ? Image.asset(
                              iconAsset!,
                              fit: BoxFit.contain,
                              errorBuilder: (c, e, s) =>
                                  Icon(Icons.park, color: Colors.white70, size: 36),
                            )
                                : Icon(Icons.park, color: Colors.white70, size: 36),
                          ),
                        ),

                      // locked badge
                      if (locked)
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.95), borderRadius: BorderRadius.circular(12)),
                            child: Row(children: const [
                              Icon(Icons.lock, size: 16),
                              SizedBox(width: 6),
                              Text('قيد التطوير', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))
                            ]),
                          ),
                        ),

                      // title and chevron
                      Positioned(
                        left: 12,
                        bottom: 26,
                        right: 14,
                        child: Row(
                          children: [
                            Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white))),
                            if (!locked)
                              Icon(Icons.chevron_left, color: Colors.white70)
                            else
                              const SizedBox.shrink(),
                          ],
                        ),
                      ),

                      // progress bar
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 8,
                        child: LinearProgressIndicator(
                          value: safeProgress,
                          backgroundColor: Colors.white.withOpacity(0.06),
                          valueColor: AlwaysStoppedAnimation<Color>(const Color(0xFF00E5FF)),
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
