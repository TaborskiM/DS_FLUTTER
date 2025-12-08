import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ds_flutter/data/services/auth_service.dart';
import 'package:ds_flutter/constants/points.dart';

class EnergySaverGame extends StatefulWidget {
  const EnergySaverGame({super.key});

  @override
  State<EnergySaverGame> createState() => _EnergySaverGameState();
}

class _EnergySaverGameState extends State<EnergySaverGame>
    with TickerProviderStateMixin {
  String? _difficulty;
  int _timeLimit = 60;
  int _secondsLeft = 60;
  int _combo = 0;
  int _maxCombo = 0;
  int _multiplier = 1;
  Timer? _comboTimer;

  Timer? _timer;
  bool _running = false;

  List<Device> _devices = [];
  int _targetOff = 0;

  int _score = 0;
  bool _won = false;

  bool _resultShown = false;
  bool _pointsAwarded = false;

  late AnimationController _tapAnim;
  late AnimationController _pulseAnim;

  bool _isDoublePoints = false;
  bool _isTimeFreeze = false;
  int _powerUpsCollected = 0;
  List<PowerUp> _activePowerUps = [];

  final Random _random = Random();
  Timer? _eventTimer;
  Timer? _powerUpTimer;
  int _nextEventIn = 0;
  int _nextPowerUpIn = 0;

  final List<OverlayEntry> _overlayEntries = [];

  bool _showHint = true;

  final Map<String, Map<String, dynamic>> difficultyConfig = {
    "easy": {"count": 4, "time": 45, "speed": 1.0},
    "medium": {"count": 6, "time": 60, "speed": 1.2},
    "hard": {"count": 8, "time": 50, "speed": 1.5},
  };

  final List<Map<String, dynamic>> devicePool = [
    {
      "name": "المصباح",
      "icon": Icons.lightbulb,
      "onColor": Colors.amber,
      "offColor": Colors.grey,
      "energy": 50,
      "behavior": "normal"
    },
    {
      "name": "المكيف",
      "icon": Icons.ac_unit,
      "onColor": Colors.blue,
      "offColor": Colors.grey,
      "energy": 120,
      "behavior": "sticky"
    },
    {
      "name": "التلفاز",
      "icon": Icons.tv,
      "onColor": Colors.purple,
      "offColor": Colors.grey,
      "energy": 80,
      "behavior": "normal"
    },
    {
      "name": "المروحة",
      "icon": Icons.toys,
      "onColor": Colors.teal,
      "offColor": Colors.grey,
      "energy": 60,
      "behavior": "normal"
    },
    {
      "name": "الشاحن",
      "icon": Icons.battery_charging_full,
      "onColor": Colors.green,
      "offColor": Colors.grey,
      "energy": 30,
      "behavior": "quick"
    },
    {
      "name": "الكمبيوتر",
      "icon": Icons.laptop,
      "onColor": Colors.indigo,
      "offColor": Colors.grey,
      "energy": 90,
      "behavior": "sticky"
    },
    {
      "name": "الفرن",
      "icon": Icons.kitchen,
      "onColor": Colors.orange,
      "offColor": Colors.grey,
      "energy": 150,
      "behavior": "normal"
    },
    {
      "name": "الغسالة",
      "icon": Icons.local_laundry_service,
      "onColor": Colors.cyan,
      "offColor": Colors.grey,
      "energy": 100,
      "behavior": "normal"
    },
  ];

  final List<PowerUp> _powerUpTypes = [
    PowerUp(
      name: "مضاعفة النقاط",
      icon: Icons.star,
      color: Colors.yellow,
      duration: 10,
      type: "doublePoints",
    ),
    PowerUp(
      name: "تجميد الوقت",
      icon: Icons.timer_off,
      color: Colors.blue,
      duration: 8,
      type: "timeFreeze",
    ),
    PowerUp(
      name: "الطاقة الزائدة",
      icon: Icons.bolt,
      color: Colors.orange,
      duration: 6,
      type: "powerSurge",
    ),
    PowerUp(
      name: "الإطفاء التلقائي",
      icon: Icons.auto_awesome,
      color: Colors.green,
      duration: 7,
      type: "autoClick",
    ),
  ];

  @override
  void initState() {
    super.initState();

    _tapAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
      lowerBound: 0.9,
      upperBound: 1.0,
    );

    _pulseAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showDifficultySelector();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _eventTimer?.cancel();
    _powerUpTimer?.cancel();
    _comboTimer?.cancel();
    _tapAnim.dispose();
    _pulseAnim.dispose();

    for (var entry in _overlayEntries) {
      entry.remove();
    }
    super.dispose();
  }

  //──────────────────────────────────────────
  // DIFFICULTY SELECTOR (FIXED: now scrollable)
  //──────────────────────────────────────────

  Future<void> _showDifficultySelector() async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF0F1A2A),
                  const Color(0xFF1A2B3C),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(32),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: constraints.maxHeight * 0.9,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 60,
                          height: 6,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          "🚀 ابدأ التحدي",
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "اختر مستوى صعوبة يناسب مهارتك",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.8),
                          ),
                        ),
                        const SizedBox(height: 30),

                        _difficultyCard(
                          "سهل",
                          "مبتدئ",
                          "ابدأ رحلتك في توفير الطاقة",
                          "easy",
                          Colors.green,
                          Icons.rocket_launch,
                          "🎯 4 أجهزة\n⏱️ 45 ثانية\n✨ +50 نقطة",
                        ),
                        const SizedBox(height: 16),

                        _difficultyCard(
                          "متوسط",
                          "محترف",
                          "تحدي متوازن للمحترفين",
                          "medium",
                          Colors.orange,
                          Icons.energy_savings_leaf,
                          "🎯 6 أجهزة\n⏱️ 60 ثانية\n✨ +100 نقطة\n⚡ أجهزة ذكية",
                        ),
                        const SizedBox(height: 16),

                        _difficultyCard(
                          "صعب",
                          "بطل",
                          "اختبار مهاراتك القصوى",
                          "hard",
                          Colors.red,
                          Icons.electric_bolt,
                          "🎯 8 أجهزة\n⏱️ 50 ثانية\n✨ +150 نقطة\n⚡ أجهزة ذكية\n🔥 تحديات خاصة",
                        ),

                        const SizedBox(height: 30),
                        OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withOpacity(0.3),
                            ),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 32, vertical: 12),
                          ),
                          child: const Text("إلغاء"),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _difficultyCard(
      String title,
      String subtitle,
      String description,
      String diff,
      Color color,
      IconData icon,
      String features,
      ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.pop(context);
          _applyDifficulty(diff);
        },
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withOpacity(0.2),
                color.withOpacity(0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color.withOpacity(0.3), width: 2),
          ),
          child: Row(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withOpacity(0.7)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(icon, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            subtitle,
                            style: TextStyle(
                              color: color,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      features,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios,
                  size: 20, color: color.withOpacity(0.8)),
            ],
          ),
        ),
      ),
    );
  }
  //──────────────────────────────────────────
  // APPLY DIFFICULTY
  //──────────────────────────────────────────

  void _applyDifficulty(String diff) {
    final config = difficultyConfig[diff]!;
    final int count = config["count"];
    final int time = config["time"];

    List<Map<String, dynamic>> shuffled = List.from(devicePool);
    shuffled.shuffle();

    setState(() {
      _difficulty = diff;
      _timeLimit = time;
      _secondsLeft = time;
      _score = 0;
      _combo = 0;
      _maxCombo = 0;
      _multiplier = 1;
      _powerUpsCollected = 0;
      _activePowerUps.clear();
      _isDoublePoints = false;
      _isTimeFreeze = false;
      _won = false;
      _resultShown = false;
      _pointsAwarded = false;

      _devices = List.generate(
        count,
            (i) => Device(
          name: shuffled[i]["name"],
          icon: shuffled[i]["icon"],
          onColor: shuffled[i]["onColor"],
          offColor: shuffled[i]["offColor"],
          energy: shuffled[i]["energy"],
          behavior: shuffled[i]["behavior"],
          isOn: true,
        ),
      );

      _targetOff = _devices.length;
    });

    _startGame();
  }

  //──────────────────────────────────────────
  // GAME LOOP
  //──────────────────────────────────────────

  void _startGame() {
    _timer?.cancel();
    _eventTimer?.cancel();
    _powerUpTimer?.cancel();
    _comboTimer?.cancel();

    _running = true;

    // Main timer
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;

      if (_secondsLeft > 0 && !_isTimeFreeze) {
        setState(() => _secondsLeft--);
      }

      if (_secondsLeft <= 0) {
        _endGame();
      }

      // Random device turning back on (5% chance)
      if (_running && _targetOff > 0) {
        for (var device in _devices) {
          if (!device.isOn && _random.nextDouble() < 0.05) {
            setState(() {
              device.isOn = true;
              _targetOff++;
              _showFloatingText("⚠️ ${device.name} عاد للعمل!", Colors.orange);
            });
          }
        }
      }
    });

    // Random events
    _eventTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running) return;

      _nextEventIn--;
      if (_nextEventIn <= 0) {
        _triggerRandomEvent();
        _nextEventIn = _random.nextInt(6) + 5;
      }
    });

    // Power-up spawns
    _powerUpTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running) return;

      _nextPowerUpIn--;
      if (_nextPowerUpIn <= 0 && _activePowerUps.length < 3) {
        _spawnPowerUp();
        _nextPowerUpIn = _random.nextInt(8) + 7;
      }
    });

    // Power-up duration updates
    Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running) return;

      setState(() {
        _activePowerUps.removeWhere((p) {
          p.duration--;
          return p.duration <= 0;
        });

        _isDoublePoints =
            _activePowerUps.any((p) => p.type == "doublePoints");
        _isTimeFreeze = _activePowerUps.any((p) => p.type == "timeFreeze");
      });
    });

    _nextEventIn = 3;
    _nextPowerUpIn = 5;
  }

  void _triggerRandomEvent() {
    final event = _random.nextInt(3);

    switch (event) {
      case 0:
        int turnedOn = 0;
        for (var device in _devices) {
          if (!device.isOn &&
              turnedOn < 2 &&
              _random.nextBool()) {
            setState(() {
              device.isOn = true;
              _targetOff++;
              turnedOn++;
            });
          }
        }
        if (turnedOn > 0) {
          _showFloatingText("⚡ طاقة زائدة!", Colors.amber);
        }
        break;

      case 1:
        setState(() => _secondsLeft += 5);
        _showFloatingText("⏰ +5 ثوانٍ!", Colors.green);
        break;

      case 2:
        setState(() => _score += 100);
        _showFloatingText("✨ +100 نقطة!", Colors.yellow);
        break;
    }
  }

  void _spawnPowerUp() {
    final base = _powerUpTypes[_random.nextInt(_powerUpTypes.length)];

    final generated = PowerUp(
      name: base.name,
      icon: base.icon,
      color: base.color,
      duration: base.duration,
      type: base.type,
      position: Offset(
        _random.nextDouble() * 300 + 50,
        _random.nextDouble() * 400 + 100,
      ),
    );

    setState(() => _activePowerUps.add(generated));

    // Auto-remove if not collected
    Future.delayed(const Duration(seconds: 7), () {
      if (mounted && _activePowerUps.contains(generated)) {
        setState(() => _activePowerUps.remove(generated));
      }
    });
  }

  void _collectPowerUp(PowerUp p) {
    if (!_running) return;

    setState(() {
      _powerUpsCollected++;
      _activePowerUps.remove(p);
      _score += 250;

      if (p.type == "doublePoints" || p.type == "timeFreeze") {
        _activePowerUps.add(p);
      } else if (p.type == "powerSurge") {
        final onDevices =
        _devices.where((d) => d.isOn).toList();
        if (onDevices.isNotEmpty) {
          final device = onDevices[_random.nextInt(onDevices.length)];
          _toggleDevice(device, isAuto: true);
        }
      } else if (p.type == "autoClick") {
        final onDevices =
        _devices.where((d) => d.isOn).toList();
        for (int i = 0; i < min(2, onDevices.length); i++) {
          final device = onDevices[_random.nextInt(onDevices.length)];
          _toggleDevice(device, isAuto: true);
        }
      }
    });

    _showFloatingText("✨ ${p.name}", p.color);
  }

  void _toggleDevice(Device device, {bool isAuto = false}) {
    if (!_running) return;

    _tapAnim.forward(from: 0.9);

    setState(() {
      if (device.isOn) {
        device.isOn = false;
        _targetOff--;

        int points = device.energy;

        _combo++;
        _maxCombo = max(_maxCombo, _combo);

        if (_combo >= 3) {
          points += (_combo ~/ 3) * 50;
        }

        points *= _multiplier;

        if (_isDoublePoints) points *= 2;

        if (device.behavior == "sticky") points += 30;
        if (device.behavior == "quick") points += 20;

        _score += points;

        _showFloatingPoints(points, device.onColor);

        _comboTimer?.cancel();
        _comboTimer = Timer(const Duration(seconds: 3), () {
          if (mounted) setState(() => _combo = 0);
        });
      } else {
        _score = max(0, _score - 50);
        _combo = 0;
        _showFloatingText("❌ خطأ!", Colors.red);
      }

      if (_targetOff == 0) {
        _endGame();
      }
    });
  }

  void _showFloatingPoints(int points, Color color) {
    final overlay = Overlay.of(context);

    final entry = OverlayEntry(
      builder: (_) => Positioned(
        top: MediaQuery.of(context).size.height / 2 - 50,
        left: MediaQuery.of(context).size.width / 2 - 30,
        child: Material(
          color: Colors.transparent,
          child: AnimatedOpacity(
            opacity: 1,
            duration: const Duration(milliseconds: 300),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 800),
              transform: Matrix4.translationValues(0, -50, 0),
              child: Text(
                "+$points",
                style: TextStyle(
                  color: color,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  shadows: const [
                    Shadow(
                      color: Colors.black,
                      blurRadius: 4,
                      offset: Offset(2, 2),
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    _overlayEntries.add(entry);

    Future.delayed(const Duration(milliseconds: 800), () {
      entry.remove();
      _overlayEntries.remove(entry);
    });
  }

  void _showFloatingText(String text, Color color) {
    final overlay = Overlay.of(context);

    final entry = OverlayEntry(
      builder: (_) => Positioned(
        top: 100,
        left: MediaQuery.of(context).size.width / 2 - 100,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.7),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withOpacity(0.5)),
            ),
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    _overlayEntries.add(entry);

    Future.delayed(const Duration(seconds: 2), () {
      entry.remove();
      _overlayEntries.remove(entry);
    });
  }

  //──────────────────────────────────────────
  // END GAME
  //──────────────────────────────────────────

  void _endGame() {
    if (_resultShown) return;

    _running = false;
    _timer?.cancel();
    _eventTimer?.cancel();
    _powerUpTimer?.cancel();
    _comboTimer?.cancel();

    _won = _targetOff == 0;
    _resultShown = true;

    int finalScore = _score;
    if (_won) {
      finalScore += _secondsLeft * 10;
      finalScore += _maxCombo * 50;
      finalScore += _powerUpsCollected * 100;
      if (_devices.every((d) => !d.isOn)) {
        finalScore += 500;
      }
    }

    _score = finalScore;

    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierColor: Colors.black.withOpacity(0.8),
        barrierDismissible: false,
        builder: (_) => _premiumResultDialog(),
      );
      if (_won) _awardPoints();
    });
  }

  Future<void> _awardPoints() async {
    if (_pointsAwarded) return;

    _pointsAwarded = true;
    final auth = Provider.of<AuthService>(context, listen: false);

    final base = kPointsByDifficulty[_difficulty] ?? 50;
    final bonus = (_score ~/ 1000);
    final total = base + bonus;

    final updated = await auth.addPointsForCurrentUser(total);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.green.withOpacity(0.9),
        content: Row(
          children: [
            const Icon(Icons.emoji_events, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                updated != null
                    ? "🎉 +$total نقطة (الإجمالي ${updated.points})"
                    : "🎉 +$total نقطة",
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  //──────────────────────────────────────────
  // RESULT DIALOG (scroll-safe)
  //──────────────────────────────────────────

  Widget _premiumResultDialog() {
    final success = _won;
    final Color primary =
    success ? const Color(0xFF4CAF50) : const Color(0xFFFF9800);
    final IconData icon =
    success ? Icons.celebration : Icons.timer_off;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF1A237E).withOpacity(0.95),
                  const Color(0xFF0F1A2A).withOpacity(0.95),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                  MediaQuery.of(context).size.height * 0.78,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 60),
                    Text(
                      success ? "🎉 فوز مذهل!" : "⏰ انتهى الوقت",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      success
                          ? "لقد وفرت الكثير من الطاقة!"
                          : "حاول مرة أخرى لتتحسن",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 24),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          _statRow("النقاط", "$_score",
                              Icons.star, Colors.amber),
                          const SizedBox(height: 12),
                          _statRow("التركيبة القصوى", "$_maxCombo",
                              Icons.polyline, Colors.purple),
                          const SizedBox(height: 12),
                          _statRow("المضاعفات", "$_multiplier",
                              Icons.bolt, Colors.orange),
                          const SizedBox(height: 12),
                          _statRow("الطاقات", "$_powerUpsCollected",
                              Icons.energy_savings_leaf, Colors.green),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              _showDifficultySelector();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text("إعادة"),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              Navigator.pop(context);
                            },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: Colors.white.withOpacity(0.3),
                              ),
                              padding: const EdgeInsets.symmetric(
                                  vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text("الرئيسية",
                                style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            top: -40,
            left: 0,
            right: 0,
            child: CircleAvatar(
              radius: 50,
              backgroundColor: Colors.transparent,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [primary, primary.withOpacity(0.7)],
                  ),
                ),
                child: Icon(icon, size: 48, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow(
      String title, String value, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(title,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 16)),
        ),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18)),
      ],
    );
  }

  //──────────────────────────────────────────
  // DEVICE CARD (small icons)
  //──────────────────────────────────────────

  Widget _deviceCard(Device d) {
    return GestureDetector(
      onTap: () => _toggleDevice(d),
      child: ScaleTransition(
        scale: _tapAnim,
        child: AnimatedBuilder(
          animation: _pulseAnim,
          builder: (_, __) {
            final pulse = 1 + (_pulseAnim.value * (d.isOn ? 0.05 : 0));

            return Transform.scale(
              scale: pulse,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: d.isOn
                        ? [
                      d.onColor.withOpacity(0.18),
                      d.onColor.withOpacity(0.05)
                    ]
                        : [
                      Colors.white.withOpacity(0.03),
                      Colors.white.withOpacity(0.01)
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: d.isOn
                        ? d.onColor.withOpacity(0.4)
                        : Colors.greenAccent.withOpacity(0.3),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: d.isOn
                          ? d.onColor.withOpacity(0.2)
                          : Colors.black26,
                      blurRadius: d.isOn ? 20 : 10,
                    ),
                  ],
                ),

                // 🔥 OVERFLOW FIX: FittedBox wraps entire contents
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Energy usage
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.bolt,
                              color: d.isOn ? Colors.amber : Colors.grey,
                              size: 12),
                          const SizedBox(width: 4),
                          Text(
                            "${d.energy}W",
                            style: TextStyle(
                              color: d.isOn ? Colors.amber : Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Glowing icon
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          if (d.isOn)
                            Container(
                              width: 55,
                              height: 55,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    d.onColor.withOpacity(0.3),
                                    Colors.transparent
                                  ],
                                ),
                              ),
                            ),

                          Icon(
                            d.icon,
                            size: 36,
                            color: d.isOn ? d.onColor : Colors.grey,
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Device name
                      Text(
                        d.name,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 8),

                      // Status badge
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: d.isOn
                              ? d.onColor.withOpacity(0.15)
                              : Colors.greenAccent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              d.isOn
                                  ? Icons.power_settings_new
                                  : Icons.power_off,
                              size: 14,
                              color:
                              d.isOn ? d.onColor : Colors.greenAccent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              d.isOn ? "يعمل" : "مطفأ",
                              style: TextStyle(
                                color: d.isOn
                                    ? d.onColor
                                    : Colors.greenAccent,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Hint label
                      Text(
                        d.isOn ? "انقر لإطفائه" : "مطفأ بنجاح",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 11,
                        ),
                      ),

                      // Combo badge
                      if (_combo >= 3 && d.isOn)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.amber),
                            color: Colors.amber.withOpacity(0.2),
                          ),
                          child: Text(
                            "x$_combo",
                            style: const TextStyle(
                              color: Colors.amber,
                              fontSize: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A1420),
        body: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF1A237E).withOpacity(0.1),
                      const Color(0xFF0A1420),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  // APP BAR
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.08),
                          Colors.white.withOpacity(0.02)
                        ],
                      ),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new,
                              color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                _difficulty != null
                                    ? "🎮 مستوى ${_difficulty!}"
                                    : "توفير الطاقة",
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold),
                              ),
                              if (_difficulty != null)
                                Text(
                                  "الأجهزة: ${_targetOff}/${_devices.length}",
                                  style: TextStyle(
                                    color:
                                    Colors.white.withOpacity(0.7),
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            _running
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_filled,
                            color: Colors.white,
                            size: 28,
                          ),
                          onPressed: () {
                            if (_difficulty == null) {
                              _showDifficultySelector();
                            } else {
                              setState(() => _running = !_running);
                            }
                          },
                        ),
                      ],
                    ),
                  ),

                  // HINT BOX
                  if (_showHint)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.lightbulb_outline,
                                color: Colors.amber, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "اضغط على الأجهزة لإطفائها بأسرع وقت! تجنب تشغيلها مجدداً، واجمع الطاقات للحصول على قدرات خاصة.",
                                style: TextStyle(
                                    color:
                                    Colors.white.withOpacity(0.8),
                                    fontSize: 12),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close,
                                  size: 18, color: Colors.white70),
                              onPressed: () =>
                                  setState(() => _showHint = false),
                            )
                          ],
                        ),
                      ),
                    ),

                  // STATS BAR
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        // TIMER
                        Column(
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: 50,
                                  height: 50,
                                  child: CircularProgressIndicator(
                                    value: _secondsLeft / _timeLimit,
                                    color: _getTimeColor(),
                                    backgroundColor:
                                    Colors.white.withOpacity(0.1),
                                    strokeWidth: 4,
                                  ),
                                ),
                                Text("$_secondsLeft",
                                    style: TextStyle(
                                        color: _getTimeColor(),
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text("ثانية",
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.6),
                                    fontSize: 10)),
                          ],
                        ),

                        // SCORE
                        Column(
                          children: [
                            Text("$_score",
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold)),
                            Text("النقاط",
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.6),
                                    fontSize: 12)),
                          ],
                        ),

                        // POWER UPS
                        Column(
                          children: [
                            Stack(
                              children: [
                                const Icon(Icons.energy_savings_leaf,
                                    color: Colors.greenAccent,
                                    size: 30),
                                if (_powerUpsCollected > 0)
                                  Positioned(
                                    right: 0,
                                    child: Container(
                                      padding:
                                      const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                          color: Colors.green,
                                          shape: BoxShape.circle),
                                      child: Text(
                                        "$_powerUpsCollected",
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10),
                                      ),
                                    ),
                                  )
                              ],
                            ),
                            Text("طاقات",
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.6),
                                    fontSize: 10)),
                          ],
                        ),

                        // ACTIVE POWERUP
                        Column(
                          children: [
                            Icon(Icons.bolt,
                                color: _activePowerUps.isNotEmpty
                                    ? Colors.amber
                                    : Colors.grey,
                                size: 30),
                            Text("مفعول",
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.6),
                                    fontSize: 10)),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // COMBO BAR
                  if (_combo >= 2 || _multiplier > 1)
                    Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: Colors.amber.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_combo >= 2)
                            Row(
                              children: [
                                const Icon(Icons.polyline,
                                    color: Colors.amber, size: 16),
                                const SizedBox(width: 4),
                                Text("تركيبة: $_combo",
                                    style: const TextStyle(
                                        color: Colors.amber,
                                        fontSize: 12)),
                              ],
                            ),
                          if (_multiplier > 1)
                            Row(
                              children: [
                                const SizedBox(width: 12),
                                const Icon(Icons.bolt,
                                    color: Colors.orange, size: 16),
                                const SizedBox(width: 4),
                                Text("مضاعف: x$_multiplier",
                                    style: const TextStyle(
                                        color: Colors.orange,
                                        fontSize: 12)),
                              ],
                            ),
                        ],
                      ),
                    ),

                  // MAIN GRID
                  Expanded(
                    child: Stack(
                      children: [
                        _devices.isEmpty
                            ? Center(
                          child: Column(
                            mainAxisAlignment:
                            MainAxisAlignment.center,
                            children: [
                              const Icon(
                                  Icons.energy_savings_leaf,
                                  size: 80,
                                  color: Colors.white),
                              const SizedBox(height: 20),
                              const Text("انقر لبدء اللعبة",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18)),
                              const SizedBox(height: 10),
                              ElevatedButton(
                                onPressed:
                                _showDifficultySelector,
                                style:
                                ElevatedButton.styleFrom(
                                  backgroundColor:
                                  Colors.blueAccent,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text(
                                    "اختر مستوى الصعوبة"),
                              )
                            ],
                          ),
                        )
                            : GridView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _devices.length,
                          gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.85,
                          ),
                          itemBuilder: (_, i) =>
                              _deviceCard(_devices[i]),
                        ),

                        // Floating power-ups
                        ..._activePowerUps
                            .where((p) => p.position != null)
                            .map((p) {
                          return Positioned(
                            left: p.position!.dx,
                            top: p.position!.dy,
                            child: GestureDetector(
                              onTap: () => _collectPowerUp(p),
                              child: AnimatedBuilder(
                                animation: _pulseAnim,
                                builder: (_, __) => Transform.scale(
                                  scale: 1 + (_pulseAnim.value * 0.2),
                                  child: Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: p.color.withOpacity(0.2),
                                      border: Border.all(
                                          color: p.color, width: 2),
                                    ),
                                    child: Icon(p.icon,
                                        color: p.color, size: 30),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getTimeColor() {
    if (_secondsLeft > 30) return Colors.greenAccent;
    if (_secondsLeft > 15) return Colors.orangeAccent;
    return Colors.redAccent;
  }
}

//──────────────────────────────────────────
// MODELS
//──────────────────────────────────────────

class Device {
  final String name;
  final IconData icon;
  final Color onColor;
  final Color offColor;
  final int energy;
  final String behavior;
  bool isOn;

  Device({
    required this.name,
    required this.icon,
    required this.onColor,
    required this.offColor,
    required this.energy,
    required this.behavior,
    this.isOn = true,
  });
}

class PowerUp {
  final String name;
  final IconData icon;
  final Color color;
  int duration;
  final String type;
  final Offset? position;

  PowerUp({
    required this.name,
    required this.icon,
    required this.color,
    required this.duration,
    required this.type,
    this.position,
  });
}
