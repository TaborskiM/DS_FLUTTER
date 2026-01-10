// lib/games/drone_cleanup.dart
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

import 'package:ds_flutter/data/services/auth_service.dart';
import 'package:ds_flutter/constants/points.dart';
import 'package:ds_flutter/routes.dart';

/// Pollution Clean-Up Drone — درون التنظيف
/// Joystick: Dual-Ring Sci-Fi (bottom-center), medium (radius 80)
class DroneCleanupPage extends StatefulWidget {
  const DroneCleanupPage({Key? key}) : super(key: key);

  @override
  State<DroneCleanupPage> createState() => _DroneCleanupPageState();
}

class _DroneCleanupPageState extends State<DroneCleanupPage>
    with TickerProviderStateMixin {
  // --- Game state
  String? _difficulty; // 'easy'|'medium'|'hard'
  bool _running = false;
  bool _finished = false;
  bool _pointsAwarded = false;

  int _score = 0;
  double _battery = 1.0; // 0..1
  int _level = 1;

  final math.Random _rnd = math.Random();

  // --- Drone state
  Offset _dronePos = Offset(160, 240);
  double _droneSize = 56;
  Offset _droneVelocity = Offset.zero;
  double _droneSpeed = 160; // px/sec base

  // --- Joystick (dual-ring sci-fi)
  final double _joystickRadius = 80.0; // medium
  Offset _joystickThumb = Offset.zero; // relative to center
  bool _joystickActive = false;

  // --- Items
  final List<_SpawnedItem> _items = [];

  // --- Game loop (Ticker)
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  // --- Spawn control
  double _spawnAccumulator = 0.0;
  double _spawnInterval = 1.0; // seconds
  int _maxConcurrent = 5;

  // Level timer
  double _levelTimer = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..stop();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showDifficultyBottomSheet());
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // ---------------- Difficulty / Setup ----------------
  Future<void> _showDifficultyBottomSheet() async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            padding: const EdgeInsets.only(top: 12, left: 16, right: 16, bottom: 18),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: SafeArea(
              top: false,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 72, height: 6, margin: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(6))),
                const SizedBox(height: 6),
                Text('درون التنظيف — Pollution Drone', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade900)),
                const SizedBox(height: 8),
                _difficultyTile(title: 'سهل', subtitle: 'معدل ظهور منخفض — بطارية أطول', key: 'easy', color: Colors.green),
                const SizedBox(height: 10),
                _difficultyTile(title: 'متوسط', subtitle: 'معدل متوسط، مخاطر أعلى', key: 'medium', color: Colors.orange),
                const SizedBox(height: 10),
                _difficultyTile(title: 'صعب', subtitle: 'كثير من المخاطر — مكافآت أعلى', key: 'hard', color: Colors.red),
                const SizedBox(height: 12),
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
              ]),
            ),
          ),
        );
      },
    );
  }

  Widget _difficultyTile({required String title, required String subtitle, required String key, required Color color}) {
    return InkWell(
      onTap: () {
        Navigator.pop(context);
        _applyDifficulty(key);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 86,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
        child: Row(children: [
          Container(width: 56, height: 56, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: Icon(Icons.air, color: color)),
          const SizedBox(width: 12),
          Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(fontSize: 16, color: color, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text(subtitle, style: TextStyle(color: Colors.grey.shade700))])),
          Icon(Icons.arrow_forward_ios, color: color, size: 18),
        ]),
      ),
    );
  }

  void _applyDifficulty(String key) {
    setState(() {
      _difficulty = key;
      _score = 0;
      _battery = 1.0;
      _level = 1;
      _finished = false;
      _pointsAwarded = false;
      _items.clear();
      _dronePos = Offset(MediaQuery.of(context).size.width * 0.5, 240);
      _droneVelocity = Offset.zero;

      if (key == 'easy') {
        _spawnInterval = 1.2;
        _maxConcurrent = 5;
        _droneSpeed = 160;
      } else if (key == 'medium') {
        _spawnInterval = 0.9;
        _maxConcurrent = 7;
        _droneSpeed = 200;
      } else {
        _spawnInterval = 0.6;
        _maxConcurrent = 9;
        _droneSpeed = 240;
      }

      _startGameLoop();
    });
  }

  // ---------------- Game loop ----------------
  void _startGameLoop() {
    _lastTick = Duration.zero;
    _spawnAccumulator = 0.0;
    _levelTimer = 0.0;
    _running = true;
    _ticker.start();
  }

  void _stopGameLoop() {
    _running = false;
    _ticker.stop();
  }

  void _onTick(Duration elapsed) {
    if (!mounted) return;
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    _update(dt);
  }

  // ---------------- Update logic ----------------
  void _update(double dt) {
    if (!_running || _finished) return;

    // move drone with velocity
    final screen = MediaQuery.of(context).size;
    final maxX = screen.width;
    final maxY = screen.height - (_joystickRadius + 90); // keep above joystick safely
    final newPos = _dronePos + _droneVelocity * dt;
    final clamped = Offset(
      newPos.dx.clamp(40.0, maxX - 40.0),
      newPos.dy.clamp(140.0, maxY - 40.0),
    );
    _dronePos = clamped;

    // battery drains slowly; moving drains more
    final moveDrain = (_droneVelocity.distance / _droneSpeed) * 0.003;
    _battery -= (0.0012 + moveDrain) * dt;
    _battery = _battery.clamp(0.0, 1.0);

    // spawn items
    _spawnAccumulator += dt;
    if (_spawnAccumulator >= _spawnInterval) {
      _spawnAccumulator -= _spawnInterval;
      if (_items.length < _maxConcurrent) {
        _items.add(_randomSpawnItem(screen));
      }
    }

    // update items positions and collisions
    for (int i = _items.length - 1; i >= 0; i--) {
      final it = _items[i];
      final updated = it.copyWith(x: it.x - it.speed * dt);
      _items[i] = updated;

      if (updated.x < -80) {
        _items.removeAt(i);
        continue;
      }

      // collision
      final itemCenter = Offset(updated.x + updated.size / 2, updated.y + updated.size / 2);
      final droneCenter = Offset(_dronePos.dx, _dronePos.dy);
      final distance = (itemCenter - droneCenter).distance;
      if (distance < (updated.size / 2 + _droneSize / 2) * 0.9) {
        _handleItemCollision(updated);
        _items.removeAt(i);
      }
    }

    // level ups
    _levelTimer += dt;
    if (_levelTimer >= 18.0) {
      _levelTimer = 0.0;
      _level++;
      _spawnInterval = math.max(0.25, _spawnInterval * 0.92);
      _droneSpeed *= 1.06;
    }

    // check battery end
    if (_battery <= 0.0) {
      _battery = 0.0;
      _endGame();
    }

    // ---- extra ending condition: score target reached ----
    // target scores: easy=300, medium=600, hard=900
    final difficulty = _difficulty ?? 'easy';
    int targetScore;
    if (difficulty == 'easy') {
      targetScore = 300;
    } else if (difficulty == 'medium') {
      targetScore = 600;
    } else {
      targetScore = 900;
    }

    if (_score >= targetScore) {
      _endGame();
    }

    // redraw
    setState(() {});
  }

  // ---------------- Items & collisions ----------------
  _SpawnedItem _randomSpawnItem(Size screen) {
    final types = _getWeightedItemTypes();
    final type = types[_rnd.nextInt(types.length)];
    final yMin = 160.0;
    final yMax = screen.height - 260.0;
    final y = yMin + _rnd.nextDouble() * (math.max(0.0, yMax - yMin));
    final size = type == _ItemType.battery ? 36.0 : (type == _ItemType.hazard ? 52.0 : 44.0);
    final speedBase = (type == _ItemType.hazard) ? (_droneSpeed * 0.6) : (_droneSpeed * 0.45);
    final speed = speedBase * (0.7 + _rnd.nextDouble() * 0.9);
    final x = screen.width + 60.0 + _rnd.nextDouble() * 120.0;
    return _SpawnedItem(type: type, x: x, y: y, size: size, speed: speed);
  }

  List<_ItemType> _getWeightedItemTypes() {
    final list = <_ItemType>[];
    final hazardWeight = _difficulty == 'hard' ? 4 : (_difficulty == 'medium' ? 3 : 2);
    final trashWeight = (_difficulty == 'easy') ? 6 : (_difficulty == 'medium' ? 5 : 4);
    final batteryWeight = 2;
    list.addAll(List.filled(trashWeight, _ItemType.trash));
    list.addAll(List.filled(hazardWeight, _ItemType.hazard));
    list.addAll(List.filled(batteryWeight, _ItemType.battery));
    return list;
  }

  void _handleItemCollision(_SpawnedItem it) {
    if (it.type == _ItemType.trash) {
      final gained = 10 + (_difficulty == 'hard' ? 10 : (_difficulty == 'medium' ? 6 : 4));
      _score += gained;
      _battery += 0.02;
      _battery = _battery.clamp(0.0, 1.0);
      // small feedback: TODO add particle
    } else if (it.type == _ItemType.hazard) {
      final damage = (_difficulty == 'hard') ? 0.18 : (_difficulty == 'medium' ? 0.12 : 0.08);
      _battery -= damage;
      _score = math.max(0, _score - 8);
    } else {
      _battery += 0.28;
      _battery = _battery.clamp(0.0, 1.0);
      _score += 18;
    }
  }

  // ---------------- Joystick controls (bottom-center) ----------------
  // We'll present the joystick as a centered stack aligned bottom-center.
  // Use local positions relative to joystick widget center.

  void _onJoystickPanStart(DragStartDetails details, RenderBox box) {
    final local = box.globalToLocal(details.globalPosition);
    final center = Offset(box.size.width / 2, box.size.height / 2);
    final delta = local - center;
    _joystickActive = true;
    _updateJoystickThumb(delta);
  }

  void _onJoystickPanUpdate(DragUpdateDetails details, RenderBox box) {
    final local = box.globalToLocal(details.globalPosition);
    final center = Offset(box.size.width / 2, box.size.height / 2);
    final delta = local - center;
    _updateJoystickThumb(delta);
  }

  void _onJoystickPanEnd() {
    // animate thumb back to center smoothly
    _joystickActive = false;
    // reset velocity and thumb
    _droneVelocity = Offset.zero;
    // small spring animation for thumb
    final initial = _joystickThumb;
    final controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
    final anim = Tween<Offset>(begin: initial, end: Offset.zero).animate(CurvedAnimation(parent: controller, curve: Curves.elasticOut));
    controller.addListener(() {
      _joystickThumb = anim.value;
      setState(() {});
    });
    controller.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        controller.dispose();
      }
    });
    controller.forward();
  }

  void _updateJoystickThumb(Offset rawDelta) {
    final max = _joystickRadius;
    final dist = rawDelta.distance;
    final limited = dist > max ? rawDelta / dist * max : rawDelta;
    _joystickThumb = limited;

    // normalized direction
    final nx = limited.dx / max;
    final ny = limited.dy / max;

    // set velocity (note: we invert y because UI y positive downwards)
    _droneVelocity = Offset(nx * _droneSpeed, ny * _droneSpeed);

    setState(() {});
  }

  // ---------------- End game & points ----------------
  void _endGame() {
    _finished = true;
    _stopGameLoop();
    _awardPointsAndShowDialog();
  }

  Future<void> _awardPointsAndShowDialog() async {
    if (!_pointsAwarded) {
      _pointsAwarded = true;
      final pts = kPointsByDifficulty[_difficulty] ?? 50;
      final auth = Provider.of<AuthService>(context, listen: false);
      await auth.addPointsForCurrentUser(pts);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('حصلت +$pts نقاط!')));
      }
    }

    if (!mounted) return;
    await Future.delayed(const Duration(milliseconds: 220));
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _resultDialog(),
    );
  }

  Widget _resultDialog() {
    final cleaned = _score;
    final success = _battery > 0.0;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(
              padding: const EdgeInsets.all(18),
              color: const Color(0xFF071827).withOpacity(0.95),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(success ? 'تم التنظيف! 🎉' : 'انتهت البطارية', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 8),
                Text('النقاط: $cleaned', style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 6),
                Text(success ? 'أنقذت البيئة — عمل رائع!' : 'حاول مرة أخرى واعتني بالبطارية', style: TextStyle(color: Colors.white.withOpacity(0.85)), textAlign: TextAlign.center),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context); // close dialog
                        _showDifficultyBottomSheet();
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E5FF), foregroundColor: Colors.black87),
                      child: const Text('إعادة اللعب'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pop(context, true); // return to map/home
                      },
                      style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.white.withOpacity(0.08)), foregroundColor: Colors.white),
                      child: const Text('العودة للخريطة'),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------- Build UI ----------------
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: true);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF061021),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: const Text('درون التنظيف', style: TextStyle(color: Colors.white)),
          leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white), onPressed: () => Navigator.maybePop(context)),
          actions: [
            IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: () => _showDifficultyBottomSheet()),
          ],
        ),
        body: SafeArea(
          bottom: true,
          child: Stack(
            children: [
              // background
              Positioned.fill(child: _buildBackground()),

              // HUD top (now includes goal progress under battery)
              Positioned(top: 12, left: 12, right: 12, child: _buildHUD(auth)),

              // game area
              Positioned.fill(top: 92, bottom: _joystickRadius + 110, child: _buildGameArea()),

              // joystick bottom-center
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 22.0),
                  child: _buildJoystickWidget(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF071525), Color(0xFF061021)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: CustomPaint(painter: _StarsPainter()),
    );
  }

  Widget _buildHUD(AuthService auth) {
    // compute the target for the current difficulty
    final difficulty = _difficulty ?? 'easy';
    final int targetScore = (difficulty == 'easy') ? 300 : (difficulty == 'medium' ? 600 : 900);
    final double progress = (targetScore > 0) ? (_score / targetScore).clamp(0.0, 1.0) : 0.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _hudBox(title: 'النقاط', value: '$_score'),
            _hudBox(title: 'الطاقة', child: _batteryBar()),
            _hudBox(title: 'المستوى', value: '$_level'),
          ],
        ),

        const SizedBox(height: 8),

        // Mission target box + progress bar (placed under battery bar)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.04))),
          child: Column(
            children: [
              Row(
                children: [
                  Text('هدف المهمة', style: TextStyle(color: Colors.white.withOpacity(0.85), fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('$targetScore نقطة', textAlign: TextAlign.right, style: TextStyle(color: Colors.white.withOpacity(0.75))),
                  ),
                  const SizedBox(width: 8),
                  Text('${(_score)}/${targetScore}', style: TextStyle(color: Colors.white.withOpacity(0.95), fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              // thin progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: Colors.white.withOpacity(0.04),
                  valueColor: AlwaysStoppedAnimation(progress >= 1.0 ? Colors.greenAccent : const Color(0xFF00E5FF)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _hudBox({String? title, String? value, Widget? child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.04))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(title ?? '', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
        const SizedBox(height: 6),
        child ?? Text(value ?? '', style: TextStyle(color: Colors.white.withOpacity(0.95), fontWeight: FontWeight.bold)),
      ]),
    );
  }

  Widget _batteryBar() {
    return SizedBox(
      width: 120,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Container(height: 18, decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(8))),
          FractionallySizedBox(widthFactor: _battery, child: Container(height: 18, decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF00E5FF), Color(0xFF4CAF50)]), borderRadius: BorderRadius.circular(8)))),
          Positioned.fill(child: Center(child: Text('${(_battery * 100).round()}%', style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12)))),
        ],
      ),
    );
  }

  Widget _buildGameArea() {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final h = constraints.maxHeight;

      return Stack(children: [
        // drone
        Positioned(
          left: _dronePos.dx - _droneSize / 2,
          top: _dronePos.dy - _droneSize / 2,
          child: SizedBox(width: _droneSize, height: _droneSize, child: CustomPaint(painter: _DronePainter())),
        ),

        // items
        ..._items.map((it) {
          return Positioned(
            left: it.x,
            top: it.y,
            child: SizedBox(width: it.size, height: it.size, child: CustomPaint(painter: _ItemPainter(type: it.type))),
          );
        }).toList(),
      ]);
    });
  }

  // ---------------- Joystick widget (dual-ring sci-fi) ----------------
  Widget _buildJoystickWidget() {
    return LayoutBuilder(builder: (context, box) {
      final size = Size(_joystickRadius * 2 + 16, _joystickRadius * 2 + 16);
      return GestureDetector(
        onPanStart: (d) {
          final renderBox = context.findRenderObject() as RenderBox;
          _onJoystickPanStart(DragStartDetails(globalPosition: d.globalPosition), renderBox);
        },
        onPanUpdate: (d) {
          final renderBox = context.findRenderObject() as RenderBox;
          _onJoystickPanUpdate(DragUpdateDetails(globalPosition: d.globalPosition, delta: d.delta), renderBox);
        },
        onPanEnd: (_) => _onJoystickPanEnd(),
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // outer ring glowing
              Container(
                width: _joystickRadius * 2,
                height: _joystickRadius * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [const Color(0xFF00E5FF).withOpacity(0.06), Colors.transparent]),
                ),
              ),
              // dual rings
              Container(
                width: _joystickRadius * 2 - 10,
                height: _joystickRadius * 2 - 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.06), width: 2),
                ),
              ),
              Container(
                width: _joystickRadius * 1.3,
                height: _joystickRadius * 1.3,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.04), width: 1.4),
                ),
              ),

              // thumb
              Transform.translate(
                offset: _joystickThumb,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [const Color(0xFFB388FF), const Color(0xFF00E5FF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    boxShadow: [BoxShadow(color: const Color(0xFF00E5FF).withOpacity(0.2), blurRadius: 18, spreadRadius: 4)],
                    border: Border.all(color: Colors.white.withOpacity(0.12), width: 2),
                  ),
                  child: const Icon(Icons.gamepad, color: Colors.black),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

// ---------------- small data & painters ----------------
enum _ItemType { trash, hazard, battery }

class _SpawnedItem {
  final _ItemType type;
  final double x;
  final double y;
  final double size;
  final double speed;

  _SpawnedItem({required this.type, required this.x, required this.y, required this.size, required this.speed});

  _SpawnedItem copyWith({double? x, double? y, double? size, double? speed}) {
    return _SpawnedItem(type: type, x: x ?? this.x, y: y ?? this.y, size: size ?? this.size, speed: speed ?? this.speed);
  }
}

class _DronePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;

    // body
    final bodyRect = Rect.fromCenter(center: size.center(Offset.zero), width: size.width * 0.86, height: size.height * 0.46);
    paint.color = Colors.white.withOpacity(0.95);
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)), paint);

    // cockpit
    paint.color = const Color(0xFF00E5FF);
    final cockpit = Rect.fromCenter(center: size.center(Offset(-0.0, -4)), width: size.width * 0.6, height: size.height * 0.34);
    canvas.drawRRect(RRect.fromRectAndRadius(cockpit, const Radius.circular(6)), paint);

    // rotors (simple circles)
    paint.color = Colors.white.withOpacity(0.95);
    final r = size.width * 0.18;
    canvas.drawCircle(Offset(size.width * 0.14, size.height * 0.06), r, paint);
    canvas.drawCircle(Offset(size.width * 0.86, size.height * 0.06), r, paint);

    // propeller blades (thin)
    paint.color = Colors.white.withOpacity(0.5);
    paint.strokeWidth = 2;
    canvas.drawLine(Offset(size.width * 0.14 - 10, size.height * 0.06), Offset(size.width * 0.14 + 10, size.height * 0.06), paint);
    canvas.drawLine(Offset(size.width * 0.86 - 10, size.height * 0.06), Offset(size.width * 0.86 + 10, size.height * 0.06), paint);

    // bottom scoop
    paint.color = Colors.tealAccent.shade700;
    final scoop = Rect.fromCenter(center: size.center(Offset(0, size.height * 0.18)), width: size.width * 0.6, height: size.height * 0.15);
    canvas.drawRRect(RRect.fromRectAndRadius(scoop, const Radius.circular(6)), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ItemPainter extends CustomPainter {
  final _ItemType type;
  _ItemPainter({required this.type});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;

    if (type == _ItemType.trash) {
      // bag/bottle shape
      paint.color = Colors.orangeAccent;
      final path = Path();
      path.moveTo(size.width * 0.5, 0);
      path.lineTo(size.width * 0.85, size.height * 0.25);
      path.lineTo(size.width * 0.65, size.height);
      path.lineTo(size.width * 0.35, size.height);
      path.lineTo(size.width * 0.15, size.height * 0.25);
      path.close();
      canvas.drawPath(path, paint);

      paint.color = Colors.white.withOpacity(0.9);
      canvas.drawCircle(Offset(size.width * 0.65, size.height * 0.25), size.width * 0.06, paint);
    } else if (type == _ItemType.hazard) {
      paint.color = Colors.redAccent;
      final body = Rect.fromLTWH(size.width * 0.12, size.height * 0.18, size.width * 0.76, size.height * 0.64);
      canvas.drawRRect(RRect.fromRectAndRadius(body, const Radius.circular(6)), paint);
      paint.color = Colors.black;
      paint.strokeWidth = 2;
      canvas.drawLine(Offset(size.width * 0.18, size.height * 0.32), Offset(size.width * 0.82, size.height * 0.32), paint);
      paint.color = Colors.yellowAccent.shade700;
      final tri = Path();
      tri.moveTo(size.width * 0.5, size.height * 0.28);
      tri.lineTo(size.width * 0.68, size.height * 0.6);
      tri.lineTo(size.width * 0.32, size.height * 0.6);
      tri.close();
      canvas.drawPath(tri, paint);
    } else {
      paint.color = Colors.greenAccent.shade700;
      final rect = Rect.fromLTWH(size.width * 0.12, size.height * 0.18, size.width * 0.76, size.height * 0.64);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)), paint);
      paint.color = Colors.greenAccent;
      canvas.drawRect(Rect.fromLTWH(size.width * 0.36, size.height * 0.06, size.width * 0.28, size.height * 0.06), paint);
      paint.color = Colors.white;
      paint.strokeWidth = 2;
      canvas.drawLine(Offset(size.width * 0.36, size.height * 0.46), Offset(size.width * 0.64, size.height * 0.46), paint);
      canvas.drawLine(Offset(size.width * 0.36, size.height * 0.56), Offset(size.width * 0.64, size.height * 0.56), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ItemPainter oldDelegate) => false;
}

class _StarsPainter extends CustomPainter {
  final math.Random rnd = math.Random();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.03);
    for (int i = 0; i < 40; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * (size.height * 0.6);
      final r = rnd.nextDouble() * 2;
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
