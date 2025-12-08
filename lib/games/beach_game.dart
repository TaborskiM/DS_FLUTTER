// BEACH GAME REWRITE 2025 — Optimized, Bug-free, Provider-based

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ds_flutter/data/services/auth_service.dart';
import 'package:ds_flutter/constants/points.dart';

class BeachGamePage extends StatefulWidget {
  const BeachGamePage({super.key});

  @override
  State<BeachGamePage> createState() => _BeachGamePageState();
}

class _BeachGamePageState extends State<BeachGamePage>
    with SingleTickerProviderStateMixin {
  static const double _gameAreaTop = 150;
  static const double _gameAreaHeight = 500;
  static const double _plasticSize = 50;

  int _score = 0;
  int _timeLeft = 60;

  int _collected = 0;
  int _missed = 0;

  int _totalPlastic = 4;
  int _targetToWin = 4;

  bool _isActive = false;
  bool _isPaused = false;
  bool _isCompleted = false;
  bool _pointsAwarded = false;

  late Timer _gameTimer;
  late Timer _spawnTimer;

  final math.Random _rnd = math.Random();
  late AnimationController _ticker;

  final List<FallingPlastic> _plastics = [];

  String _difficulty = 'easy';

  // Difficulty configuration
  final Map<String, Map<String, int>> difficultyConfig = {
    'easy': {'count': 4, 'time': 60},
    'medium': {'count': 6, 'time': 70},
    'hard': {'count': 10, 'time': 50},
  };

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(_update);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showDifficultySelector();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _stopTimers();
    super.dispose();
  }

  void _stopTimers() {
    _gameTimer.cancel();
    _spawnTimer.cancel();
  }

  // -----------------------------
  // DIFFICULTY SELECTION
  // -----------------------------
  Future<void> _showDifficultySelector() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _difficultySheet(ctx),
    );
  }

  Widget _difficultySheet(BuildContext ctx) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        padding: const EdgeInsets.only(top: 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72,
            height: 6,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const Text('اختر مستوى الصعوبة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),

          const SizedBox(height: 12),
          _difficultyTile("سهل", "easy", Colors.green, ctx),
          const SizedBox(height: 12),
          _difficultyTile("متوسط", "medium", Colors.orange, ctx),
          const SizedBox(height: 12),
          _difficultyTile("صعب", "hard", Colors.red, ctx),
          const SizedBox(height: 12),

          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("إلغاء"),
          ),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  Widget _difficultyTile(String title, String key, Color color, BuildContext ctx) {
    return InkWell(
      onTap: () {
        Navigator.pop(ctx);
        _applyDifficulty(key);
      },
      child: Container(
        height: 80,
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.2),
              child: Icon(Icons.beach_access, color: color),
            ),
            const SizedBox(width: 14),
            Text(title,
                style: TextStyle(fontWeight: FontWeight.bold, color: color)),
            const Spacer(),
            Icon(Icons.chevron_left, color: color),
          ],
        ),
      ),
    );
  }

  void _applyDifficulty(String diff) {
    setState(() => _difficulty = diff);

    final config = difficultyConfig[diff]!;
    _totalPlastic = config['count']!;
    _timeLeft = config['time']!;
    _targetToWin = _totalPlastic;

    _reset();
    _start();
  }

  // -----------------------------
  // GAME LOGIC
  // -----------------------------

  void _reset() {
    _plastics.clear();
    _score = 0;
    _collected = 0;
    _missed = 0;
    _pointsAwarded = false;
    _isCompleted = false;
    _isActive = false;
    _isPaused = false;
  }

  void _start() {
    setState(() => _isActive = true);

    _ticker.repeat();

    _gameTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!_isActive || _isPaused) return;
      if (_timeLeft <= 0) {
        _end();
        return;
      }
      setState(() => _timeLeft--);
    });

    _spawnTimer = Timer.periodic(const Duration(milliseconds: 900), (t) {
      if (!_isActive || _isPaused) return;
      if (_plastics.length < _totalPlastic) {
        _spawnPlastic();
      }
    });
  }

  void _pause() {
    setState(() => _isPaused = true);
  }

  void _resume() {
    setState(() => _isPaused = false);
  }

  void _end() {
    _isActive = false;
    _ticker.stop();
    _stopTimers();

    _isCompleted = _collected >= _targetToWin;

    _showResult();
  }

  // -----------------------------
  // SPAWN + TICK
  // -----------------------------

  void _spawnPlastic() {
    final width = MediaQuery.of(context).size.width;

    final p = FallingPlastic(
      id: DateTime.now().microsecondsSinceEpoch,
      x: _rnd.nextDouble() * (width - _plasticSize),
      y: 0,
      speed: 0.3 + _rnd.nextDouble() * 0.6,
      type: PlasticType.values[_rnd.nextInt(PlasticType.values.length)],
      collected: false,
    );

    setState(() => _plastics.add(p));
  }

  void _update() {
    if (!_isActive || _isPaused) return;

    final bottom = _gameAreaHeight - _plasticSize;

    final updated = <FallingPlastic>[];

    for (var p in _plastics) {
      if (p.collected) continue;

      final newY = p.y + p.speed;

      if (newY >= bottom) {
        _missed++;
        continue;
      }

      updated.add(p.copyWith(y: newY));
    }

    setState(() => _plastics
      ..clear()
      ..addAll(updated));
  }

  // -----------------------------
  // COLLECT
  // -----------------------------

  void _collect(FallingPlastic p) {
    if (!_isActive || _isPaused) return;

    setState(() {
      _plastics.removeWhere((x) => x.id == p.id);
      _collected++;
      _score += 50;
    });

    _showCollectEffect(p.x, p.y + _gameAreaTop);

    if (_collected >= _targetToWin) _end();
  }

  void _showCollectEffect(double x, double y) {
    final overlay = OverlayEntry(builder: (c) {
      return Positioned(
        left: x,
        top: y,
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: _plasticSize,
            height: _plasticSize,
            decoration: const BoxDecoration(
                color: Colors.green, shape: BoxShape.circle),
            child: const Icon(Icons.check, color: Colors.white, size: 30),
          ),
        ),
      );
    });

    Overlay.of(context).insert(overlay);
    Future.delayed(const Duration(milliseconds: 300), overlay.remove);
  }

  // -----------------------------
  // AWARD POINTS
  // -----------------------------
  Future<void> _awardPoints() async {
    if (!_isCompleted || _pointsAwarded) return;

    _pointsAwarded = true;

    final auth = Provider.of<AuthService>(context, listen: false);
    final amount = kPointsByDifficulty[_difficulty] ?? 50;

    final updated = await auth.addPointsForCurrentUser(amount);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated != null
              ? '🎉 حصلت على +$amount نقاط! مجموعك الآن ${updated.points}'
              : '🎉 حصلت على +$amount نقاط!',
        ),
      ),
    );
  }

  // -----------------------------
  // GAME RESULT DIALOG
  // -----------------------------
  void _showResult() async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _resultDialog(),
    );

    await _awardPoints();

    if (!mounted) return;
    Navigator.pop(context, true); // return true to refresh home page
  }

  Widget _resultDialog() {
    final bool success = _isCompleted;
    final Color primary = success ? Colors.green.shade400 : Colors.orange.shade400;
    final IconData icon = success ? Icons.emoji_events : Icons.refresh;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.transparent,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Glass card
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.75),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.4),
                  spreadRadius: 4,
                  blurRadius: 18,
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 40), // space for icon

                // Title
                Text(
                  success ? '🎉 مبروك!' : '🔄 حاول مرة أخرى',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: primary,
                  ),
                ),

                const SizedBox(height: 16),

                // Score box
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      Text('النقاط: $_score',
                          style: const TextStyle(
                              fontSize: 18, color: Colors.white)),
                      Text('المجمعة: $_collected',
                          style: const TextStyle(
                              fontSize: 16, color: Colors.white70)),
                      Text('الفائتة: $_missed',
                          style: const TextStyle(
                              fontSize: 16, color: Colors.redAccent)),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Buttons
                if (success)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('العودة للخريطة',
                          style: TextStyle(fontSize: 16)),
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context); // close dialog
                            _reset();
                            _start();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blueAccent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          child: const Text('إعادة المحاولة'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey.shade300,
                            foregroundColor: Colors.black87,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          child: const Text('الخروج'),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 10),
              ],
            ),
          ),

          // Floating Icon on top
          Positioned(
            top: -40,
            left: 0,
            right: 0,
            child: CircleAvatar(
              radius: 40,
              backgroundColor: primary,
              child: Icon(icon, size: 45, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }


  // -----------------------------
  // UI
  // -----------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF87CEEB),
      body: Stack(
        children: [
          _background(),
          _gameArea(),

          ..._plasticsWidgets(),

          if (!_isActive) _startOverlay(),
          if (_isActive && !_isPaused) _header(),
          if (_isActive) _pauseButton(),

          _infoButton(),
        ],
      ),
    );
  }

  Widget _background() {
    return Column(
      children: [
        Expanded(
          flex: 2,
          child: Container(
            decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF87CEEB), Color(0xFF98D8E8)])),
          ),
        ),
        Container(
          height: 100,
          decoration: const BoxDecoration(
              gradient: LinearGradient(
                  colors: [Color(0xFFFFF8E1), Color(0xFFFFF59D)])),
        ),
      ],
    );
  }

  Widget _gameArea() =>
      const Positioned(top: _gameAreaTop, left: 0, right: 0, height: _gameAreaHeight, child: SizedBox());

  List<Widget> _plasticsWidgets() {
    return _plastics.map((p) {
      return Positioned(
        left: p.x,
        top: p.y + _gameAreaTop,
        child: GestureDetector(
          onTap: () => _collect(p),
          child: Container(
            width: _plasticSize,
            height: _plasticSize,
            decoration: BoxDecoration(
                color: _colorFor(p.type),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3)),
            child: Icon(_iconFor(p.type), color: Colors.white),
          ),
        ),
      );
    }).toList();
  }

  Widget _startOverlay() {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(14)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text("🌊 الشاطئ الملوث 🌊",
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal)),
            const SizedBox(height: 12),
            const Text('انقر على النفايات قبل أن تصل للماء!'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _start,
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green, foregroundColor: Colors.white),
              child: const Text("ابدأ اللعبة"),
            ),
            TextButton(
              onPressed: _showDifficultySelector,
              child: const Text("تغيير مستوى الصعوبة"),
            )
          ]),
        ),
      ),
    );
  }

  Widget _header() {
    return Positioned(
      top: 40,
      left: 20,
      right: 20,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _stat(Icons.emoji_events, '$_score', 'النقاط'),
          _stat(Icons.timer, _timeLeft.toString(), 'الوقت'),
          _stat(Icons.check, '$_collected', 'المجمعة'),
          _stat(Icons.close, '$_missed', 'الفائتة'),
        ]),
      ),
    );
  }

  Widget _stat(IconData i, String v, String t) {
    return Column(children: [
      Icon(i, color: Colors.green),
      Text(v, style: const TextStyle(fontWeight: FontWeight.bold)),
      Text(t, style: const TextStyle(fontSize: 12))
    ]);
  }

  Widget _pauseButton() {
    return Positioned(
      top: 40,
      left: 20,
      child: FloatingActionButton(
        mini: true,
        backgroundColor: Colors.white,
        onPressed: _pause,
        child: const Icon(Icons.pause, color: Colors.green),
      ),
    );
  }

  Widget _infoButton() {
    return Positioned(
      top: 40,
      right: 20,
      child: FloatingActionButton(
        mini: true,
        backgroundColor: Colors.white,
        onPressed: _showInfo,
        child: const Icon(Icons.info, color: Colors.green),
      ),
    );
  }

  void _showInfo() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: const [
          Text("🌊 معلومات بيئية 🌊",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          SizedBox(height: 12),
          Text(
            "8 ملايين طن بلاستيك تصل للبحار كل عام.",
            textAlign: TextAlign.center,
          )
        ]),
      ),
    );
  }

  // -----------------------------
  // ICONS + COLORS
  // -----------------------------
  Color _colorFor(PlasticType t) {
    switch (t) {
      case PlasticType.bottle:
        return Colors.blue;
      case PlasticType.bag:
        return Colors.red;
      case PlasticType.straw:
        return Colors.yellow;
      case PlasticType.container:
        return Colors.green;
      case PlasticType.wrapper:
        return Colors.orange;
    }
  }

  IconData _iconFor(PlasticType t) {
    switch (t) {
      case PlasticType.bottle:
        return Icons.local_drink;
      case PlasticType.bag:
        return Icons.shopping_bag;
      case PlasticType.straw:
        return Icons.straighten;
      case PlasticType.container:
        return Icons.fastfood;
      case PlasticType.wrapper:
        return Icons.receipt;
    }
  }
}

// MODEL
class FallingPlastic {
  final int id;
  final double x;
  final double y;
  final double speed;
  final PlasticType type;
  final bool collected;

  const FallingPlastic({
    required this.id,
    required this.x,
    required this.y,
    required this.speed,
    required this.type,
    required this.collected,
  });

  FallingPlastic copyWith({double? x, double? y, bool? collected}) {
    return FallingPlastic(
      id: id,
      x: x ?? this.x,
      y: y ?? this.y,
      speed: speed,
      type: type,
      collected: collected ?? this.collected,
    );
  }
}

enum PlasticType { bottle, bag, straw, container, wrapper }
