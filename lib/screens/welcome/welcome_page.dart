import 'dart:ui';
import 'package:flutter/material.dart';

class WelcomePageFuturistic extends StatefulWidget {
  const WelcomePageFuturistic({Key? key}) : super(key: key);

  @override
  State<WelcomePageFuturistic> createState() => _WelcomePageFuturisticState();
}

class _WelcomePageFuturisticState extends State<WelcomePageFuturistic>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;
  late final Animation<double> _logoFloat;
  late final Animation<Offset> _contentOffset;
  late final Animation<double> _contentFade;

  @override
  void initState() {
    super.initState();

    _ctl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _logoFloat = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -8.0), weight: 50),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 0.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _ctl, curve: Curves.easeInOut));

    _contentOffset = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctl, curve: Curves.easeOutCubic));
    _contentFade = CurvedAnimation(parent: _ctl, curve: Curves.easeOut);

    _ctl.repeat(reverse: true);
    Future.delayed(const Duration(milliseconds: 220), () {
      _ctl.forward();
    });
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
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
              Positioned.fill(child: _buildBackgroundLayers()),
              Column(
                children: [
                  const SizedBox(height: 20),
                  _buildNeonHeader(context),
                  AnimatedBuilder(
                    animation: _logoFloat,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _logoFloat.value),
                        child: child,
                      );
                    },
                    child: Center(
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF00E5FF), Color(0xFFB388FF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00E5FF).withOpacity(0.18),
                              blurRadius: 22,
                              spreadRadius: 2,
                            ),
                            BoxShadow(
                              color: const Color(0xFFB388FF).withOpacity(0.12),
                              blurRadius: 14,
                              spreadRadius: 1,
                            )
                          ],
                          border: Border.all(color: Colors.white12, width: 1.0),
                        ),
                        child: ClipOval(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Image.asset(
                              'assets/logo/logo.jpg',
                              fit: BoxFit.contain,
                              errorBuilder: (context, _, __) {
                                return const Center(
                                    child: Text('🔆', style: TextStyle(fontSize: 42)));
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Expanded(
                    child: SlideTransition(
                      position: _contentOffset,
                      child: FadeTransition(
                        opacity: _contentFade,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          child: _buildGlassCard(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackgroundLayers() {
    return Stack(
      children: [
        Positioned(
          top: -80,
          left: -80,
          child: Container(
            width: 420,
            height: 420,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF0B2540).withOpacity(0.0),
                  const Color(0xFF002B3B).withOpacity(0.28),
                ],
                radius: 0.7,
              ),
            ),
          ),
        ),
        Positioned(
          right: 30,
          top: 100,
          child: _orb(84, const Color(0xFF00E5FF).withOpacity(0.06)),
        ),
        Positioned(
          left: 24,
          top: 170,
          child: _orb(56, const Color(0xFFB388FF).withOpacity(0.05)),
        ),
        Positioned.fill(
          child: Opacity(
            opacity: 0.03,
            child: Image.asset(
              'assets/grid_overlay.png',
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => const SizedBox.shrink(),
            ),
          ),
        )
      ],
    );
  }

  Widget _orb(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.6), blurRadius: 30, spreadRadius: 4),
        ],
      ),
    );
  }

  Widget _buildNeonHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              alignment: Alignment.center,
              child: Text(
                'أرضي',
                style: TextStyle(
                  color: const Color(0xFFEDE7F6),
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  shadows: [
                    Shadow(
                        blurRadius: 12,
                        color: const Color(0xFF00E5FF).withOpacity(0.15),
                        offset: const Offset(0, 2)),
                  ],
                ),
              ),
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF0A1624).withOpacity(0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.18)),
            ),
            child: const Icon(Icons.explore_outlined, color: Color(0xFF00E5FF)),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassCard(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.28),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                'أهلًا بك في تجربة إنقاذ الكوكب المستقبلية',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.95),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'مهمات تفاعليّة، تحدّيات ممتعة، ومكافآت رقمية — هل أنت مستعد؟',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.72),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pushNamed(context, '/login');
                  },
                  icon: const Icon(Icons.flight_takeoff, size: 22),
                  label: const Text('ابدأ الآن'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E5FF),
                    foregroundColor: Colors.black87,
                    elevation: 12,
                    shadowColor: const Color(0xFF00E5FF).withOpacity(0.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 18),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pushNamed(context, '/signup');
                  },
                  icon: const Icon(Icons.person_add, size: 20),
                  label: const Text('سجّل حسابًا'),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: const Color(0xFFB388FF).withOpacity(0.9), width: 1.8),
                    foregroundColor: const Color(0xFFB388FF),
                    backgroundColor: Colors.white.withOpacity(0.02),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 18),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  _featureChip('مهمات يومية', icon: Icons.task_alt),
                  _featureChip('رسوم متحرّكة', icon: Icons.movie),
                  _featureChip('شخصيّة مرافق', icon: Icons.android),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () {},
                    child: Text(
                      'سياسة الخصوصية',
                      style: TextStyle(color: Colors.white.withOpacity(0.6)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton(
                    onPressed: () {},
                    child: Text(
                      'المساعدة',
                      style: TextStyle(color: Colors.white.withOpacity(0.6)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _featureChip(String label, {required IconData icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.04)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFFB388FF)),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.9))),
        ],
      ),
    );
  }
}
