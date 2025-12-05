import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ds_flutter/data/services/auth_service.dart';
import 'package:ds_flutter/constants/points.dart';

class BeachGamePage extends StatefulWidget {
  const BeachGamePage({super.key});

  @override
  State<BeachGamePage> createState() => _BeachGamePageState();
}

class _BeachGamePageState extends State<BeachGamePage> with SingleTickerProviderStateMixin {
  int _score = 0;
  int _timeLeft = 60;
  int _plasticCollected = 0;
  int _plasticMissed = 0;
  int _totalPlastic = 4;
  int _targetToWin = 4;
  bool _isGameActive = false;
  bool _isGameCompleted = false;

  late List<FallingPlastic> _fallingPlastics;
  late AnimationController _ticker;
  final math.Random _rnd = math.Random();

  static const double _gameAreaTopOffset = 150.0;
  static const double _gameAreaHeight = 500.0;
  static const double _plasticSize = 50.0;

  int _spawnedCount = 0;
  int _spawnFrameCounter = 0;

  String _difficulty = 'easy';
  bool _pointsAwarded = false;

  @override
  void initState() {
    super.initState();
    _fallingPlastics = [];
    _ticker = AnimationController(vsync: this, duration: const Duration(milliseconds: 16));
    _ticker.addListener(_onTick);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showDifficultyBottomSheet();
    });
  }

  @override
  void dispose() {
    _ticker.removeListener(_onTick);
    _ticker.dispose();
    super.dispose();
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
            padding: const EdgeInsets.only(top: 12),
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
                  Text('الشاطئ النظيف', style: TextStyle(color: Colors.green.shade800, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('اختر مستوى الصعوبة:', style: TextStyle(color: Colors.grey.shade600)),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      children: [
                        _difficultyTile(
                          title: 'سهل',
                          subtitle: '4 عناصر - مبتدئ',
                          accent: Colors.green.shade600,
                          onTap: () {
                            Navigator.pop(ctx);
                            _applyDifficulty('easy');
                          },
                        ),
                        const SizedBox(height: 10),
                        _difficultyTile(
                          title: 'متوسط',
                          subtitle: '6 عناصر - تحدٍّ ممتع',
                          accent: Colors.orange.shade700,
                          onTap: () {
                            Navigator.pop(ctx);
                            _applyDifficulty('medium');
                          },
                        ),
                        const SizedBox(height: 10),
                        _difficultyTile(
                          title: 'صعب',
                          subtitle: '10 عناصر - للمحترفين',
                          accent: Colors.red.shade600,
                          onTap: () {
                            Navigator.pop(ctx);
                            _applyDifficulty('hard');
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text('إلغاء', style: TextStyle(color: Colors.grey.shade700))),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _difficultyTile({required String title, required String subtitle, required Color accent, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 86,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.shade200)),
        child: Row(
          children: [
            Container(width: 56, height: 56, margin: const EdgeInsets.only(left: 12, right: 6), decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white), child: const Icon(Icons.beach_access, color: Colors.teal)),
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

  void _applyDifficulty(String diff) {
    setState(() {
      _difficulty = diff;
      if (diff == 'easy') {
        _totalPlastic = 4;
        _timeLeft = 60;
      } else if (diff == 'medium') {
        _totalPlastic = 6;
        _timeLeft = 70;
      } else {
        _totalPlastic = 10;
        _timeLeft = 50;
      }
      _targetToWin = _totalPlastic;
      _resetGameState();
      _startGame();
    });
  }

  void _resetGameState() {
    _score = 0;
    _plasticCollected = 0;
    _plasticMissed = 0;
    _fallingPlastics.clear();
    _spawnedCount = 0;
    _spawnFrameCounter = 0;
    _isGameCompleted = false;
    _isGameActive = false;
    _pointsAwarded = false;
  }

  void _startGame() {
    setState(() {
      _isGameActive = true;
      _isGameCompleted = false;
      _score = 0;
      _plasticCollected = 0;
      _plasticMissed = 0;
      _spawnedCount = 0;
      _spawnFrameCounter = 0;
      _fallingPlastics.clear();
      _pointsAwarded = false;
    });
    _ticker.repeat();
    _startTimerCountdown();
  }

  void _onTick() {
    if (!_isGameActive) return;

    _spawnFrameCounter++;
    if (_spawnFrameCounter % 120 == 0 && _spawnedCount < _totalPlastic) {
      _spawnPlastic();
      _spawnedCount++;
    }

    _updatePlasticPositions();
  }

  void _spawnPlastic() {
    final screenWidth = MediaQuery.of(context).size.width;
    final x = _rnd.nextDouble() * (screenWidth - _plasticSize);
    final speed = 1.0 + _rnd.nextDouble() * 1.2; // px per tick
    final type = PlasticType.values[_rnd.nextInt(PlasticType.values.length)];
    final id = DateTime.now().microsecondsSinceEpoch + _rnd.nextInt(1000);

    setState(() {
      _fallingPlastics.add(FallingPlastic(id: id, x: x, y: 0, speed: speed, type: type, isCollected: false));
    });
  }

  void _updatePlasticPositions() {
    final bottom = _gameAreaHeight - _plasticSize;
    setState(() {
      for (int i = _fallingPlastics.length - 1; i >= 0; i--) {
        final p = _fallingPlastics[i];
        if (p.isCollected) {
          _fallingPlastics.removeAt(i);
          continue;
        }
        final newY = p.y + p.speed;
        if (newY >= bottom) {
          _fallingPlastics.removeAt(i);
          _plasticMissed++;
        } else {
          _fallingPlastics[i] = p.copyWith(y: newY);
        }
      }
    });
  }

  void _startTimerCountdown() {
    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isGameActive) {
        timer.cancel();
        return;
      }
      if (_timeLeft <= 0) {
        timer.cancel();
        _endGame();
        return;
      }
      setState(() {
        _timeLeft--;
      });
    });
  }

  void _endGame() {
    setState(() {
      _isGameActive = false;
      _isGameCompleted = _plasticCollected >= _targetToWin;
    });
    _ticker.stop();
    _showGameResult();
  }

  void _collectPlastic(FallingPlastic plastic) {
    if (!_isGameActive || plastic.isCollected) return;

    final idx = _fallingPlastics.indexWhere((p) => p.id == plastic.id);
    if (idx == -1) return;

    setState(() {
      _fallingPlastics[idx] = plastic.copyWith(isCollected: true);
      _plasticCollected++;
      _score += 50;
    });

    _showCollectionEffect(plastic.x, plastic.y + _gameAreaTopOffset);

    Future.delayed(const Duration(milliseconds: 220), () {
      if (mounted) {
        setState(() {
          _fallingPlastics.removeWhere((p) => p.id == plastic.id || p.isCollected);
        });
      }
    });

    if (_plasticCollected >= _targetToWin) {
      _endGame();
    }
  }

  void _showCollectionEffect(double left, double top) {
    final overlay = OverlayEntry(builder: (context) {
      return Positioned(
        left: left,
        top: top - 20,
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: _plasticSize,
            height: _plasticSize,
            decoration: BoxDecoration(color: Colors.green.withOpacity(0.85), shape: BoxShape.circle),
            child: const Icon(Icons.check, color: Colors.white, size: 28),
          ),
        ),
      );
    });

    Overlay.of(context).insert(overlay);
    Future.delayed(const Duration(milliseconds: 420), () {
      overlay.remove();
    });
  }

  Future<void> _awardPointsIfNeeded() async {
    if (!_isGameCompleted) return;
    if (_pointsAwarded) return;
    _pointsAwarded = true;

    final awarded = kPointsByDifficulty[_difficulty] ?? 50;
    final updated = await AuthService().addPointsForCurrentUser(awarded);
    if (!mounted) return;

    if (updated != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حصلت +$awarded نقاط — المجموع الآن ${updated.points}')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حصلت +$awarded نقاط')),
      );
    }
  }

  void _showGameResult() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _isGameCompleted ? '🎉 مبروك!' : '🔄 حاول مرة أخرى',
          textAlign: TextAlign.center,
          style: TextStyle(color: _isGameCompleted ? Colors.green : Colors.orange, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_isGameCompleted ? Icons.emoji_events : Icons.refresh, color: _isGameCompleted ? Colors.green : Colors.orange, size: 60),
            const SizedBox(height: 16),
            Text('النقاط: $_score', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('المجمعة: $_plasticCollected', style: const TextStyle(fontSize: 16)),
            Text('الفائتة: $_plasticMissed', style: const TextStyle(fontSize: 16, color: Colors.red)),
            const SizedBox(height: 12),
            Text(_isGameCompleted ? 'جمعت $_plasticCollected من أصل $_totalPlastic. شاطئ أنظف!' : 'جمعت $_plasticCollected من أصل $_totalPlastic. حاول مرة أخرى!', textAlign: TextAlign.center),
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () async {
                    if (_isGameCompleted) {
                      final difficulty = (_totalPlastic == 4) ? 'easy' : (_totalPlastic == 6 ? 'medium' : 'hard');
                      final awarded = kPointsByDifficulty[difficulty] ?? 50;
                      final updated = await AuthService().addPointsForCurrentUser(awarded);
                      if (updated != null && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('حصلت +$awarded نقاط — المجموع الآن ${updated.points}')),
                        );
                      }
                    }

                    Navigator.pop(context);
                    Navigator.pop(context, true);
                  },
                  style: TextButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                  child: const Text('العودة للخريطة'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _resetGameState();
                    _startGame();
                  },
                  style: TextButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                  child: const Text('إعادة المحاولة'),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF87CEEB),
      body: Stack(
        children: [
          _buildBeachBackground(),
          _buildGameArea(),
          ..._buildFallingPlasticsWidgets(),
          if (!_isGameActive) _buildStartOverlay(),
          if (_isGameActive) _buildHeader(),
          _buildInfoButton(),
        ],
      ),
    );
  }

  Widget _buildBeachBackground() {
    return Column(
      children: [
        Expanded(
          flex: 2,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF87CEEB), Color(0xFF98D8E8)]),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: 50,
                  right: 30,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.yellow,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Colors.yellow.withOpacity(0.5), blurRadius: 20, spreadRadius: 5)],
                    ),
                  ),
                ),
                const Positioned(top: 80, left: 50, child: _SimpleCloud()),
                const Positioned(top: 120, right: 80, child: _SimpleCloud()),
                const Positioned(top: 60, left: 150, child: _SimpleCloud()),
              ],
            ),
          ),
        ),
        Container(
          height: 100,
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF8E1), Color(0xFFFFF59D)]),
          ),
        ),
      ],
    );
  }

  Widget _buildGameArea() {
    return const Positioned(top: _gameAreaTopOffset, left: 0, right: 0, height: _gameAreaHeight, child: SizedBox());
  }


  List<Widget> _buildFallingPlasticsWidgets() {
    return _fallingPlastics.map((p) {
      if (p.isCollected) return const SizedBox();

      return Positioned(
        left: p.x,
        top: p.y + _gameAreaTopOffset,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _collectPlastic(p),
          child: Container(
            width: _plasticSize,
            height: _plasticSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _getPlasticColor(p.type),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 6, offset: const Offset(2, 2))],
            ),
            child: Icon(_getPlasticIcon(p.type), color: Colors.white, size: 24),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildStartOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.6),
      child: Center(
        child: Container(
          width: 320,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🌊 الشاطئ الملوث 🌊', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green)),
            const SizedBox(height: 12),
            const Text('انقر على النفايات البلاستيكية قبل أن تصل إلى البحر!', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _startGame, style: ElevatedButton.styleFrom(backgroundColor: Colors.green), child: const Text('ابدأ اللعبة')),
            const SizedBox(height: 8),
            TextButton(onPressed: () => _showDifficultyBottomSheet(), child: const Text('تغيير مستوى الصعوبة')),
          ]),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Positioned(
      top: 40,
      left: 20,
      right: 20,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.95), borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 8)]),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _headerItem(Icons.emoji_events, '$_score', 'النقاط'),
            _headerItem(Icons.timer, _formatTime(_timeLeft), 'الوقت'),
            _headerItem(Icons.check, '$_plasticCollected', 'المجمعة'),
            _headerItem(Icons.close, '$_plasticMissed', 'الفائتة'),
          ],
        ),
      ),
    );
  }

  Widget _headerItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.green),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  Widget _buildInfoButton() {
    return Positioned(
      top: 40,
      right: 20,
      child: FloatingActionButton(onPressed: _showEducationalInfo, backgroundColor: Colors.white, foregroundColor: Colors.green, mini: true, child: const Icon(Icons.info)),
    );
  }

  void _showEducationalInfo() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20))),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Center(child: Text('🌊 معلومات بيئية 🌊', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green))),
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _infoCard('مشكلة البلاستيك في البحار', 'يصل حوالي 8 ملايين طن من البلاستيك إلى المحيطات كل عام، مما يهدد الحياة البحرية والنظم البيئية.', Icons.warning, Colors.orange),
                  const SizedBox(height: 12),
                  _infoCard('تأثير البلاستيك على الكائنات البحرية', 'السلاحف والدلافين والطيور البحرية تموت بسبب تناول البلاستيك أو التشابك فيه.', Icons.pets, Colors.red),
                  const SizedBox(height: 12),
                  _infoCard('الحلول الممكنة', '• تقليل استخدام البلاستيك\n• إعادة التدوير\n• المشاركة في حملات التنظيف', Icons.eco, Colors.green),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, height: 50, child: ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: Colors.green), child: const Text('حسناً'))),
          ]),
        ),
      ),
    );
  }

  Widget _infoCard(String title, String text, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color)), const SizedBox(height: 6), Text(text)])),
        ]),
      ),
    );
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Color _getPlasticColor(PlasticType type) {
    switch (type) {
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

  IconData _getPlasticIcon(PlasticType type) {
    switch (type) {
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


class _SimpleCloud extends StatelessWidget {
  const _SimpleCloud({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return Container(width: 80, height: 40, decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(20)));
  }
}

class FallingPlastic {
  final int id;
  final double x;
  final double y;
  final double speed;
  final PlasticType type;
  final bool isCollected;

  const FallingPlastic({required this.id, required this.x, required this.y, required this.speed, required this.type, required this.isCollected});

  FallingPlastic copyWith({double? x, double? y, bool? isCollected}) {
    return FallingPlastic(id: id, x: x ?? this.x, y: y ?? this.y, speed: speed, type: type, isCollected: isCollected ?? this.isCollected);
  }
}

enum PlasticType { bottle, bag, straw, container, wrapper }
