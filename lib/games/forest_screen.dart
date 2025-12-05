import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:ds_flutter/data/services/auth_service.dart';
import 'package:ds_flutter/constants/points.dart';

/// Creative single-field forest game
/// - One field area (no cards)
/// - Player chooses tool: Seed or Water
/// - Tap a spot to plant seed (seed state -> sprout -> tree)
/// - Watering shows splash animation and speeds growth
/// - Trees grow with smooth animations and little leaf particles
/// - Difficulty controls number of spots and time limit

class ForestScreen extends StatefulWidget {
  const ForestScreen({Key? key}) : super(key: key);

  @override
  State<ForestScreen> createState() => _ForestScreenState();
}

class _ForestScreenState extends State<ForestScreen> with TickerProviderStateMixin {
  String? _difficulty;
  int spots = 6;
  int targetGrowCount = 6;
  int timeLimitSeconds = 60;
  int _secondsLeft = 0;
  Timer? _timer;
  bool _running = false;
  bool _showResult = false;
  bool _won = false;

  late FieldController _fieldController;

  @override
  void initState() {
    super.initState();
    _setupDefaults();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showDifficultyBottomSheet();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fieldController.dispose();
    super.dispose();
  }

  void _setupDefaults() {
    spots = 6;
    targetGrowCount = spots;
    timeLimitSeconds = 60;
    _secondsLeft = timeLimitSeconds;
    _running = false;
    _showResult = false;
    _won = false;
    _fieldController = FieldController(spots, this);
  }

  void _applyDifficulty(String diff) {
    setState(() {
      _difficulty = diff;
      if (diff == 'easy') {
        spots = 4;
        timeLimitSeconds = 70;
      } else if (diff == 'medium') {
        spots = 6;
        timeLimitSeconds = 60;
      } else {
        spots = 10;
        timeLimitSeconds = 45;
      }
      targetGrowCount = spots;
      _secondsLeft = timeLimitSeconds;
      _running = true;
      _showResult = false;
      _won = false;
      _fieldController.dispose();
      _fieldController = FieldController(spots, this);
      _startTimer();
    });
  }

  Future<void> _awardPointsIfNeeded() async {
    if (!_won) return;
    if (_difficulty == null) return;

    final diff = _difficulty!;
    final awarded = kPointsByDifficulty[diff] ?? 50;

    final updated = await AuthService().addPointsForCurrentUser(awarded);
    if (!mounted) return;

    if (updated != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حصلت +$awarded نقاط — المجموع الآن ${updated.points}')),
      );
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() {
        if (_secondsLeft > 0) {
          _secondsLeft--;
        } else {
          _endGame();
        }
      });
    });
  }

  void _endGame() {
    _timer?.cancel();
    _running = false;
    _won = _fieldController.countMature() >= targetGrowCount;
    _showResult = true;
    setState(() {});
    if (_won) _awardPointsIfNeeded();
  }

  void _resetSameDifficulty() {
    if (_difficulty != null) {
      _applyDifficulty(_difficulty!);
    } else {
      _setupDefaults();
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) => _showDifficultyBottomSheet());
    }
  }

  String _readableDifficulty() {
    if (_difficulty == null) return '';
    if (_difficulty == 'easy') return 'سهل';
    if (_difficulty == 'medium') return 'متوسط';
    return 'صعب';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF061021),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(onPressed: () => Navigator.maybePop(context), icon: Icon(Icons.arrow_back_ios_new, color: Colors.white)),
          title: Text('غابة المستقبل — ${_readableDifficulty()}', style: const TextStyle(color: Colors.white)),
          centerTitle: true,
          actions: [
            IconButton(
              onPressed: () {
                setState(() {
                  if (_running) {
                    _timer?.cancel();
                    _fieldController.pause();
                  } else {
                    if (_difficulty != null) {
                      _startTimer();
                      _fieldController.resume();
                    }
                  }
                  _running = !_running;
                });
              },
              icon: Icon(_running ? Icons.pause_circle_filled : Icons.play_circle_fill, color: Colors.white),
            ),
          ],
        ),
        body: Stack(
          children: [
            Positioned.fill(child: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF061021), Color(0xFF08303D)])))),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  InfoBar(secondsLeft: _secondsLeft, target: targetGrowCount, grown: _fieldController.countMature()),
                  const SizedBox(height: 12),
                  Expanded(
                    child: FieldWidget(
                      controller: _fieldController,
                      running: _running,
                      onMatureChanged: () {
                        // if we reached goal, finish
                        if (_fieldController.countMature() >= targetGrowCount && _running) {
                          _endGame();
                        }
                        setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (c) => AlertDialog(
                              backgroundColor: const Color(0xFF071827),
                              title: const Text('نصيحة'),
                              content: const Text('قم بزرع البذور في بقاع متفرقة واسقِها بذكاء. سقي متكرر يسرّع النمو.'),
                              actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('حسناً'))],
                            ),
                          );
                        },
                        icon: const Icon(Icons.lightbulb, color: Color(0xFF00E5FF)),
                        label: Text('نصيحة', style: TextStyle(color: Colors.white.withOpacity(0.9))),
                      ),
                      ElevatedButton.icon(
                        onPressed: _resetSameDifficulty,
                        icon: const Icon(Icons.refresh),
                        label: const Text('إعادة'),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E5FF), foregroundColor: Colors.black87),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_showResult)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.55),
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 26),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(color: const Color(0xFF071827), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(0.06))),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(_won ? 'مبروك! زرعتَ كل الأشجار 🌳' : 'انتهى الوقت', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        Text(_won ? 'أحسنت! زرعتَ ${_fieldController.countMature()} شجرة.' : 'زرعت ${_fieldController.countMature()} شجرة فقط. حاول مرّةً أخرى!', style: TextStyle(color: Colors.white.withOpacity(0.9)), textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(10)),
                          child: Text('لماذا الأشجار؟\nالأشجار تقلّل الحرارة، تنقّي الهواء، تدعم الحياة وتمنع التعرية. كل شجرة تحسّن مستقبلنا.', style: TextStyle(color: Colors.white.withOpacity(0.85)), textAlign: TextAlign.center),
                        ),
                        const SizedBox(height: 14),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          ElevatedButton(onPressed: _resetSameDifficulty, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E5FF), foregroundColor: Colors.black87), child: const Text('أعد المحاولة')),
                          const SizedBox(width: 12),
                          OutlinedButton(
                            onPressed: () async {
                              if (_won && _difficulty != null) {
                                final awarded = kPointsByDifficulty[_difficulty!] ?? 50;
                                final updated = await AuthService().addPointsForCurrentUser(awarded);
                                if (updated != null && mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('حصلت +$awarded نقاط — المجموع الآن ${updated.points}')),
                                  );
                                }
                              }
                              Navigator.pop(context, true);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(color: Colors.white.withOpacity(0.12)),
                            ),
                            child: const Text('العودة إلى الصفحة الرئيسية'),
                          ),
                        ]),
                      ]),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDifficultyBottomSheet() async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            padding: const EdgeInsets.only(top: 12, bottom: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 72, height: 6, margin: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(6))),
                  const SizedBox(height: 6),
                  Text('غابة المستقبل', style: TextStyle(color: Colors.green.shade800, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('اختر مستوى الصعوبة:', style: TextStyle(color: Colors.grey.shade600)),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      children: [
                        _difficultyTile(title: 'سهل', subtitle: '4 بقع - مبتدئ', icon: Icons.tag_faces_outlined, accent: Colors.green.shade600, onTap: () {
                          Navigator.pop(ctx);
                          _applyDifficulty('easy');
                        }),
                        const SizedBox(height: 10),
                        _difficultyTile(title: 'متوسط', subtitle: '6 بقع - تحدٍّ ممتع', icon: Icons.psychology_outlined, accent: Colors.orange.shade700, onTap: () {
                          Navigator.pop(ctx);
                          _applyDifficulty('medium');
                        }),
                        const SizedBox(height: 10),
                        _difficultyTile(title: 'صعب', subtitle: '10 بقع - للمحترفين', icon: Icons.trending_up_outlined, accent: Colors.red.shade600, onTap: () {
                          Navigator.pop(ctx);
                          _applyDifficulty('hard');
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text('إلغاء', style: TextStyle(color: Colors.grey.shade700))),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _difficultyTile({required String title, required String subtitle, required IconData icon, required Color accent, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 86,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(width: 56, height: 56, margin: const EdgeInsets.only(left: 12, right: 6), decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white), child: Icon(icon, color: accent, size: 28)),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontSize: 18, color: accent, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
              ]),
            ),
            Icon(Icons.arrow_forward_ios, color: accent, size: 18),
          ],
        ),
      ),
    );
  }
}

// --- Small reusable UI pieces ---
class InfoBar extends StatelessWidget {
  final int secondsLeft;
  final int target;
  final int grown;
  const InfoBar({Key? key, required this.secondsLeft, required this.target, required this.grown}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [const Icon(Icons.timer, color: Color(0xFF00E5FF)), const SizedBox(width: 8), Text('الوقت: $secondsLeft s', style: TextStyle(color: Colors.white.withOpacity(0.9)))]),
          Row(children: [const Icon(Icons.flag, color: Colors.amber), const SizedBox(width: 8), Text('الهدف: $target', style: TextStyle(color: Colors.white.withOpacity(0.9)))]),
          Row(children: [const Icon(Icons.nature, color: Colors.greenAccent), const SizedBox(width: 8), Text('نمت: $grown', style: TextStyle(color: Colors.white.withOpacity(0.9)))]),
        ],
      ),
    );
  }
}

// --- Field Controller: owns patch states and animation controllers ---
class FieldController {
  final int count;
  final TickerProvider vsync;
  final List<Patch> patches = [];

  FieldController(this.count, this.vsync) {
    final rnd = Random();
    for (int i = 0; i < count; i++) {
      // random offset so field looks organic
      final dx = 0.12 + rnd.nextDouble() * 0.76; // fraction of width
      final dy = 0.28 + rnd.nextDouble() * 0.48;
      patches.add(Patch(idx: i, pos: Offset(dx, dy), vsync: vsync));
    }
  }

  void dispose() {
    for (final p in patches) p.dispose();
  }

  void pause() {
    for (final p in patches) p.pause();
  }

  void resume() {
    for (final p in patches) p.resume();
  }

  int countMature() => patches.where((p) => p.stage >= 1.0).length;
}

class Patch {
  final int idx;
  final Offset pos; // relative 0..1
  final AnimationController growthCtrl;
  double stage = 0.0; // 0..1 where 1 is mature
  bool hasSeed = false;
  bool isMature = false;

  // watering controller for splash effect
  final AnimationController splashCtrl;
  final TickerProvider vsync;

  Patch({required this.idx, required this.pos, required this.vsync})
      : growthCtrl = AnimationController(vsync: vsync, duration: const Duration(seconds: 8)),
        splashCtrl = AnimationController(vsync: vsync, duration: const Duration(milliseconds: 800)) {
    growthCtrl.addListener(() {
      stage = growthCtrl.value;
      isMature = stage >= 0.99;
    });
  }

  void plant() {
    if (hasSeed) return;
    hasSeed = true;
    // small pop when planting
    growthCtrl.value = 0.05;
  }

  void water({double boost = 0.12}) {
    // watering gives a bump to growth and shows splash
    final newVal = (growthCtrl.value + boost).clamp(0.0, 1.0);
    growthCtrl.animateTo(newVal, duration: const Duration(milliseconds: 700), curve: Curves.easeOut);
    splashCtrl.forward(from: 0.0);
  }

  void dispose() {
    growthCtrl.dispose();
    splashCtrl.dispose();
  }

  void pause() {
    growthCtrl.stop();
    splashCtrl.stop();
  }

  void resume() {
    // nothing automatic
  }
}

// --- Field widget: draws the field and patches ---
class FieldWidget extends StatefulWidget {
  final FieldController controller;
  final bool running;
  final VoidCallback onMatureChanged;

  const FieldWidget({Key? key, required this.controller, required this.running, required this.onMatureChanged}) : super(key: key);

  @override
  State<FieldWidget> createState() => _FieldWidgetState();
}

class _FieldWidgetState extends State<FieldWidget> {
  String _tool = 'seed'; // 'seed' or 'water'

  @override
  void initState() {
    super.initState();
    for (final p in widget.controller.patches) {
      p.growthCtrl.addListener(_onPatchUpdated);
      p.splashCtrl.addListener(() => setState(() {}));
    }
  }

  @override
  void didUpdateWidget(covariant FieldWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // sync listeners if controller changed
    if (oldWidget.controller != widget.controller) {
      for (final p in oldWidget.controller.patches) {
        p.growthCtrl.removeListener(_onPatchUpdated);
      }
      for (final p in widget.controller.patches) {
        p.growthCtrl.addListener(_onPatchUpdated);
      }
    }
  }

  @override
  void dispose() {
    for (final p in widget.controller.patches) {
      p.growthCtrl.removeListener(_onPatchUpdated);
    }
    super.dispose();
  }

  void _onPatchUpdated() {
    // notify parent when mature count changes
    widget.onMatureChanged();
    setState(() {});
  }

  void _handleTapDown(TapDownDetails details, BoxConstraints bc) {
    final local = details.localPosition;
    final w = bc.maxWidth;
    final h = bc.maxHeight;
    // find nearest patch within radius
    Patch? nearest;
    double best = 9999;
    for (final p in widget.controller.patches) {
      final dx = p.pos.dx * w - local.dx;
      final dy = p.pos.dy * h - local.dy;
      final d = sqrt(dx * dx + dy * dy);
      if (d < best) {
        best = d;
        nearest = p;
      }
    }

    if (nearest != null && best < min(w, h) * 0.18) {
      if (_tool == 'seed') {
        if (!nearest.hasSeed) {
          nearest.plant();
          // gentle growth animation
          nearest.growthCtrl.animateTo(0.18, duration: const Duration(milliseconds: 500), curve: Curves.elasticOut);
        }
      } else {
        // water tool
        nearest.water(boost: 0.22);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(builder: (context, bc) {
            return GestureDetector(
              onTapDown: (d) => _handleTapDown(d, bc),
              child: Stack(
                children: [
                  // background soil field with subtle animation
                  Positioned.fill(child: AnimatedSoil()),
                  // patches
                  ...widget.controller.patches.map((p) => _buildPatchWidget(p, bc)),
                  // tool palette
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _toolButton(icon: Icons.grass, label: 'زرع', selected: _tool == 'seed', onTap: () => setState(() => _tool = 'seed')),
                        const SizedBox(height: 8),
                        _toolButton(icon: Icons.water_drop, label: 'سقي', selected: _tool == 'water', onTap: () => setState(() => _tool = 'water')),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        // progress bar showing average growth
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0),
          child: Column(children: [
            Text('تقدّم الحقل', style: TextStyle(color: Colors.white.withOpacity(0.9))),
            const SizedBox(height: 6),
            AnimatedBuilder(
              animation: Listenable.merge(widget.controller.patches.map((p) => p.growthCtrl).toList()),
              builder: (context, _) {
                final avg = widget.controller.patches.map((p) => p.stage).fold(0.0, (a, b) => a + b) / max(1, widget.controller.patches.length);
                return LinearProgressIndicator(value: avg, minHeight: 10, backgroundColor: Colors.white.withOpacity(0.06), color: const Color(0xFF00E5FF));
              },
            ),
          ]),
        ),
      ],
    );
  }

  Widget _toolButton({required IconData icon, required String label, required bool selected, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: selected ? Colors.white.withOpacity(0.12) : Colors.black.withOpacity(0.25), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [Icon(icon, color: Colors.white), const SizedBox(width: 8), Text(label, style: const TextStyle(color: Colors.white))]),
      ),
    );
  }

  Widget _buildPatchWidget(Patch p, BoxConstraints bc) {
    final w = bc.maxWidth;
    final h = bc.maxHeight;
    final cx = p.pos.dx * w;
    final cy = p.pos.dy * h;
    return Positioned(
      left: cx - 48,
      top: cy - 48,
      width: 96,
      height: 96,
      child: PatchVisual(patch: p),
    );
  }
}

// Soil background with subtle waving animation
class AnimatedSoil extends StatefulWidget {
  @override
  State<AnimatedSoil> createState() => _AnimatedSoilState();
}

class _AnimatedSoilState extends State<AnimatedSoil> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return CustomPaint(
          painter: EarthSoilPainter(offset: _ctrl.value),
          child: Container(),
        );
      },
    );
  }
}

class EarthSoilPainter extends CustomPainter {
  final double offset;
  EarthSoilPainter({required this.offset});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Base earth color
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF3B2F23),
          const Color(0xFF2C241B),
          const Color(0xFF241D16)
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(rect);

    canvas.drawRect(rect, paint);

    // Tiny rocks
    final rockPaint = Paint()..color = Colors.grey.shade300.withOpacity(0.18);
    for (int i = 0; i < 90; i++) {
      final dx = (Random(i + 999).nextDouble() * size.width);
      final dy = (Random(i * 33).nextDouble() * size.height);
      final w = 3.0 + Random(i).nextDouble() * 2.5;
      final h = 2.0 + Random(i * 4).nextDouble() * 1.8;
      canvas.drawOval(Rect.fromCenter(center: Offset(dx, dy), width: w, height: h), rockPaint);
    }

    // Scattered leaves
    final leafPaint2 = Paint()..color = const Color(0xFF6D4C41).withOpacity(0.25);
    for (int i = 0; i < 50; i++) {
      final dx = (Random(i * 77).nextDouble() * size.width);
      final dy = (Random(i * 12).nextDouble() * size.height);
      final rotation = (Random(i).nextDouble() * pi / 1.2);
      final leafPath = Path();
      leafPath.moveTo(dx, dy);
      leafPath.quadraticBezierTo(dx + 8 * cos(rotation), dy + 3 * sin(rotation), dx + 14 * cos(rotation), dy + 6 * sin(rotation));
      leafPath.quadraticBezierTo(dx + 8 * cos(rotation), dy + 9 * sin(rotation), dx, dy);
      canvas.drawPath(leafPath, leafPaint2);
    }

    // 🍁 Autumn-colored leaves
    final autumnColors = [
      const Color(0xFFD84315), // orange
      const Color(0xFFBF360C), // dark orange
      const Color(0xFF8D6E63), // brown
      const Color(0xFF795548), // deep brown
    ];

    for (int i = 0; i < 40; i++) {
      final dx = (Random(i * 991).nextDouble() * size.width);
      final dy = (Random(i * 551).nextDouble() * size.height);
      final paint = Paint()..color = autumnColors[i % autumnColors.length].withOpacity(0.45);
      final rot = Random(i).nextDouble() * pi;
      final leaf = Path();
      leaf.moveTo(dx, dy);
      leaf.quadraticBezierTo(dx + 10 * cos(rot), dy + 4 * sin(rot), dx + 16 * cos(rot), dy + 8 * sin(rot));
      leaf.quadraticBezierTo(dx + 10 * cos(rot), dy + 12 * sin(rot), dx, dy);
      canvas.drawPath(leaf, paint);
    }

    // 🌾 Dry grass strands
    final grassPaint = Paint()..color = const Color(0xFFC8B68A).withOpacity(0.35);
    for (int i = 0; i < 70; i++) {
      final dx = (Random(i * 45).nextDouble() * size.width);
      final dy = (Random(i * 89).nextDouble() * size.height);
      final h = 10 + Random(i).nextDouble() * 18;
      final sway = sin(offset * 6 + i) * 4;
      final path = Path();
      path.moveTo(dx, dy);
      path.quadraticBezierTo(dx + sway, dy - h * 0.5, dx + sway * 0.8, dy - h);
      canvas.drawPath(path, grassPaint);
    }

    // 🪵 Small broken branches
    final branchPaint = Paint()
      ..color = const Color(0xFF5D4037).withOpacity(0.4)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 35; i++) {
      final dx = (Random(i * 321).nextDouble() * size.width);
      final dy = (Random(i * 654).nextDouble() * size.height);
      final len = 12 + Random(i).nextDouble() * 18;
      final angle = Random(i).nextDouble() * pi;
      final x2 = dx + cos(angle) * len;
      final y2 = dy + sin(angle) * len;
      canvas.drawLine(Offset(dx, dy), Offset(x2, y2), branchPaint);
    }

    // 🪨 Larger stones with shading
    for (int i = 0; i < 40; i++) {
      final dx = (Random(i * 777).nextDouble() * size.width);
      final dy = (Random(i * 999).nextDouble() * size.height);
      final r = 10 + Random(i).nextDouble() * 12;

      final stoneBase = Paint()..color = Colors.grey.shade600.withOpacity(0.32);
      final stoneShade = Paint()..color = Colors.black.withOpacity(0.15);

      // main stone
      canvas.drawOval(
        Rect.fromCenter(center: Offset(dx, dy), width: r * 1.8, height: r * 1.2),
        stoneBase,
      );

      // shadow offset
      canvas.drawOval(
        Rect.fromCenter(center: Offset(dx + 4, dy + 3), width: r * 1.3, height: r * 0.9),
        stoneShade,
      );
    }

    // Noise-like organic darker patches
    final leafPaint = Paint()..color = const Color(0xFF4CAF50).withOpacity(0.22);
    for (int i = 0; i < 50; i++) {
      final dx = (Random(i * 77).nextDouble() * size.width);
      final dy = (Random(i * 12).nextDouble() * size.height);
      final rotation = (Random(i).nextDouble() * pi / 1.2);
      final leafPath = Path();
      leafPath.moveTo(dx, dy);
      leafPath.quadraticBezierTo(dx + 8 * cos(rotation), dy + 3 * sin(rotation), dx + 14 * cos(rotation), dy + 6 * sin(rotation));
      leafPath.quadraticBezierTo(dx + 8 * cos(rotation), dy + 9 * sin(rotation), dx, dy);
      canvas.drawPath(leafPath, leafPaint);
    }

    // Noise-like organic darker patches
    final noisePaint = Paint()..color = Colors.black.withOpacity(0.04);

    for (int i = 0; i < 140; i++) {
      final dx = (Random(i).nextDouble() * size.width);
      final dy = (Random(i * 2).nextDouble() * size.height);
      final r = 18 + sin(offset * 6 + i) * 6;
      canvas.drawCircle(Offset(dx, dy), r, noisePaint);
    }

    // Subtle darker waves (soil layers)
    final wavePaint = Paint()..color = Colors.black.withOpacity(0.06);
    for (int i = 0; i < 6; i++) {
      final y = size.height * (0.15 + i * 0.12 + sin(offset * 2 * pi + i) * 0.02);
      final path = Path()..moveTo(0, y);
      for (double x = 0; x <= size.width; x += 18) {
        final nx = x / size.width;
        final val = sin((nx * 4) + offset * 4 + i) * 10;
        path.lineTo(x, y + val);
      }
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
      path.close();
      canvas.drawPath(path, wavePaint);
    }
  }

  @override
  bool shouldRepaint(covariant EarthSoilPainter oldDelegate) =>
      (oldDelegate.offset - offset).abs() > 0.01;
}

class SoilPainter extends CustomPainter {
  final double offset;
  SoilPainter({required this.offset});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()..shader = LinearGradient(colors: [Color(0xFF0B3140), Color(0xFF0B2A35)]).createShader(rect);
    canvas.drawRect(rect, paint);

    // subtle dunes
    final dunePaint = Paint()..color = Colors.brown.withOpacity(0.03);
    for (int i = 0; i < 5; i++) {
      final y = size.height * (0.55 + i * 0.07 + sin(offset * 2 * pi + i) * 0.01);
      final path = Path()..moveTo(0, y);
      for (double x = 0; x <= size.width; x += 20) {
        final nx = x / size.width;
        final val = sin((nx + offset) * (3 + i)) * 8.0;
        path.lineTo(x, y + val);
      }
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
      path.close();
      canvas.drawPath(path, dunePaint);
    }
  }

  @override
  bool shouldRepaint(covariant SoilPainter oldDelegate) => (oldDelegate.offset - offset).abs() > 0.01;
}

// Visual representation of a patch with growth and splash
class PatchVisual extends StatelessWidget {
  final Patch patch;
  const PatchVisual({Key? key, required this.patch}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([patch.growthCtrl, patch.splashCtrl]),
      builder: (context, _) {
        final stage = patch.stage; // 0..1
        final splash = patch.splashCtrl.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            // plant only (removed soil circle background)
            _buildPlant(stage),
            // seed / sprout / tree
            _buildPlant(stage),
            // splash effect
            if (splash > 0.01) CustomPaint(painter: SplashPainter(progress: splash)),
            // label
            Positioned(bottom: 6, child: Text(_labelForStage(stage), style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11))),
          ],
        );
      },
    );
  }

  Widget _buildPlant(double stage) {
    // stage 0..0.15 : seed, 0.15..0.5 sprout, 0.5..1 tree
    if (stage < 0.15) {
      final scale = 0.8 + stage / 0.15 * 0.4;
      return Transform.scale(
        scale: scale,
        child: Icon(Icons.circle, size: 18, color: Colors.amberAccent),
      );
    } else if (stage < 0.5) {
      final t = (stage - 0.15) / (0.5 - 0.15);
      return Transform.translate(
        offset: Offset(0, -20 * (1 - t)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 6 + t * 6, height: 22 * t, decoration: BoxDecoration(color: Colors.green.shade300, borderRadius: BorderRadius.circular(6))),
            const SizedBox(height: 4),
          ],
        ),
      );
    } else {
      final t = (stage - 0.5) / 0.5; // 0..1
      return Transform.scale(
        scale: 0.6 + 0.7 * t,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // canopy
            Container(
              width: 28 + 40 * t,
              height: 18 + 26 * t,
              decoration: BoxDecoration(color: Colors.green.withOpacity(0.95), borderRadius: BorderRadius.circular(40)),
            ),
            // trunk
            Container(width: 8 + 4 * t, height: 18 + 30 * t, decoration: BoxDecoration(color: Colors.brown, borderRadius: BorderRadius.circular(6))),
          ],
        ),
      );
    }
  }

  String _labelForStage(double stage) {
    if (stage < 0.01) return 'الأرض';
    if (stage < 0.15) return 'بذرة';
    if (stage < 0.5) return 'شتيلة';
    if (stage < 1.0) return 'شجرة في النمو';
    return 'شجرة ناضجة';
  }
}

class SplashPainter extends CustomPainter {
  final double progress;
  SplashPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 8);
    final paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 3.0 * (1 - progress)..color = Colors.blue.withOpacity(0.6 * (1 - progress));
    final r = 18 + progress * 28;
    canvas.drawCircle(center, r, paint);

    final drops = 8;
    for (int i = 0; i < drops; i++) {
      final a = (i / drops) * 2 * pi + progress * 4.0;
      final px = center.dx + cos(a) * (r * (0.6 + progress * 0.8));
      final py = center.dy + sin(a) * (r * (0.6 + progress * 0.8));
      final dropPaint = Paint()..color = Colors.lightBlueAccent.withOpacity((1 - progress) * 0.9);
      canvas.drawCircle(Offset(px, py), 3.0 * (1 - progress), dropPaint);
    }
  }

  @override
  bool shouldRepaint(covariant SplashPainter oldDelegate) => (oldDelegate.progress - progress).abs() > 0.01;
}
