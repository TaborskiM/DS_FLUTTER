// lib/games/recycle_game.dart
import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ds_flutter/data/services/auth_service.dart';
import 'package:ds_flutter/constants/points.dart';

/// Rewritten & improved RecycleGamePage
/// - Provider-based AuthService usage
/// - Difficulty map
/// - Animations (scale / shake)
/// - Single-point awarding
/// - Polished result dialog
class RecycleGamePage extends StatefulWidget {
  const RecycleGamePage({Key? key}) : super(key: key);

  @override
  State<RecycleGamePage> createState() => _RecycleGamePageState();
}

class _RecycleGamePageState extends State<RecycleGamePage> with TickerProviderStateMixin {
  String? _difficulty;
  int _gridSize = 8;
  int _timeLimit = 60;
  int _secondsLeft = 60;
  Timer? _timer;
  bool _running = false;

  List<_RecycleItem> _items = [];

  final List<String> _bins = ['بلاستيك', 'معادن', 'ورق', 'زجاج', 'عضوي'];

  final Map<String, String> _binAsset = {
    'بلاستيك': 'assets/icons/plastic.png',
    'معادن': 'assets/icons/metal.png',
    'ورق': 'assets/icons/paper.png',
    'زجاج': 'assets/icons/glass.png',
    'عضوي': 'assets/icons/organic.png',
  };

  int _score = 0;
  int _collected = 0;
  int _missed = 0;
  int _target = 8;

  bool _showResult = false;
  bool _won = false;

  final Random _rnd = Random();

  // Guards - avoid double awarding / double dialog
  bool _pointsAwarded = false;
  bool _resultShown = false;

  // Anim controllers for feedback
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnim;

  // Difficulty config (centralized)
  final Map<String, Map<String, int>> difficultyConfig = {
    'easy': {'grid': 8, 'time': 60},
    'medium': {'grid': 12, 'time': 70},
    'hard': {'grid': 16, 'time': 50},
  };

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
    _shakeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showDifficultyBottomSheet();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _shakeController.dispose();
    super.dispose();
  }

  // -------------------------
  // Difficulty & start logic
  // -------------------------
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
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: SafeArea(
              top: false,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 72, height: 6, margin: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(6))),
                const SizedBox(height: 6),
                Text('مهمة إعادة التدوير', style: TextStyle(color: Colors.green.shade800, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('اختر مستوى الصعوبة:'),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(children: [
                    _difficultyTile(title: 'سهل', subtitle: '8 عناصر', accent: Colors.green.shade600, onTap: () {
                      Navigator.pop(ctx);
                      _applyDifficulty('easy');
                    }),
                    const SizedBox(height: 10),
                    _difficultyTile(title: 'متوسط', subtitle: '12 عناصر', accent: Colors.orange.shade700, onTap: () {
                      Navigator.pop(ctx);
                      _applyDifficulty('medium');
                    }),
                    const SizedBox(height: 10),
                    _difficultyTile(title: 'صعب', subtitle: '16 عناصر', accent: Colors.red.shade600, onTap: () {
                      Navigator.pop(ctx);
                      _applyDifficulty('hard');
                    }),
                  ]),
                ),
                const SizedBox(height: 12),
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
              ]),
            ),
          ),
        );
      },
    );
  }

  void _applyDifficulty(String diff) {
    final config = difficultyConfig[diff] ?? difficultyConfig['easy']!;
    setState(() {
      _difficulty = diff;
      _gridSize = config['grid']!;
      _timeLimit = config['time']!;
      _target = _gridSize;
      _secondsLeft = _timeLimit;
    });

    _resetGame();
    _startGame();
  }

  void _resetGame() {
    _timer?.cancel();
    _secondsLeft = _timeLimit;
    _running = false;
    _score = 0;
    _collected = 0;
    _missed = 0;
    _showResult = false;
    _won = false;
    _pointsAwarded = false;
    _resultShown = false;

    _items = _generateItems(_gridSize);
    _precacheItemAssets();
    setState(() {});
  }

  void _precacheItemAssets() {
    for (final it in _items) {
      if (it.assetPath.isNotEmpty) {
        final provider = AssetImage(it.assetPath);
        precacheImage(provider, context).catchError((_) {});
      }
    }
  }

  void _startGame() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (!_running) return;
      setState(() {
        if (_secondsLeft > 0) {
          _secondsLeft--;
        } else {
          _endGame();
        }
      });
    });

    setState(() {
      _running = true;
    });
  }

  void _toggleRunning() {
    setState(() {
      _running = !_running;
    });
  }

  // -------------------------
  // Items generation
  // -------------------------
  List<_RecycleItem> _generateItems(int n) {
    final types = _bins;
    final List<_RecycleItem> list = [];
    for (int i = 0; i < n; i++) {
      final type = types[_rnd.nextInt(types.length)];
      final asset = _binAsset[type] ?? '';
      list.add(_RecycleItem(id: i, label: type, assetPath: asset));
    }
    list.shuffle();
    return list;
  }

  // -------------------------
  // Drop handling
  // -------------------------
  void _onCorrectDrop(int id) {
    final idx = _items.indexWhere((it) => it.id == id && !it.collected);
    if (idx == -1) return;

    // animate collection: mark collected, update counters, then remove after short delay
    setState(() {
      _items[idx] = _items[idx].copyWith(collected: true);
      _collected++;
      _score += 50;
    });

    Future.delayed(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      setState(() {
        _items.removeWhere((it) => it.id == id && it.collected);
        if (_items.isEmpty || _collected >= _target) {
          _endGame();
        }
      });
    });
  }

  void _onWrongDrop(int id) {
    final idx = _items.indexWhere((it) => it.id == id && !it.collected);
    if (idx == -1) return;

    // small shake feedback
    _shakeController.forward(from: 0.0);
    setState(() {
      _items.removeAt(idx);
      _missed++;
    });

    Future.delayed(const Duration(milliseconds: 180), () {
      if (!mounted) return;
      if (_items.isEmpty || _collected + _missed >= _target) {
        _endGame();
      }
    });
  }

  // -------------------------
  // End & award
  // -------------------------
  void _endGame() {
    if (_showResult) return; // guard - don't end twice
    _timer?.cancel();
    setState(() {
      _running = false;
      _won = _collected >= _target;
      _showResult = true;
    });

    if (_won) {
      // award points (once)
      _awardPointsIfNeeded();
    }

    // show dialog after a tiny delay to allow UI to settle
    Future.delayed(const Duration(milliseconds: 180), () {
      if (!mounted || _resultShown) return;
      _resultShown = true;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => _resultDialog(),
      );
    });
  }

  Future<void> _awardPointsIfNeeded() async {
    if (!_won || _pointsAwarded) return;
    _pointsAwarded = true;

    final auth = Provider.of<AuthService>(context, listen: false);
    final awarded = kPointsByDifficulty[_difficulty ?? 'easy'] ?? 50;
    final updated = await auth.addPointsForCurrentUser(awarded);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated != null ? 'حصلت +$awarded نقاط — المجموع الآن ${updated.points}' : 'حصلت +$awarded نقاط',
        ),
      ),
    );
  }

  // -------------------------
  // UI helpers
  // -------------------------
  String _readableDifficulty() {
    if (_difficulty == null) return '';
    if (_difficulty == 'easy') return 'سهل';
    if (_difficulty == 'medium') return 'متوسط';
    return 'صعب';
  }

  Widget _difficultyTile({required String title, required String subtitle, required Color accent, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
        child: Row(children: [
          Container(width: 56, height: 56, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: Icon(Icons.recycling, color: accent)),
          const SizedBox(width: 12),
          Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 16, color: accent, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(color: Colors.grey.shade700)),
          ]),
          const Spacer(),
          Icon(Icons.arrow_forward_ios, color: accent, size: 18),
        ]),
      ),
    );
  }

  // -------------------------
  // Result dialog (polished)
  // -------------------------
  Widget _resultDialog() {
    final bool success = _won;
    final Color primary = success ? Colors.green.shade400 : Colors.orange.shade400;
    final IconData icon = success ? Icons.emoji_events : Icons.hourglass_empty;

    return Dialog(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      backgroundColor: Colors.transparent,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFF071827).withOpacity(0.95),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 40),
                    Text(
                      success ? 'مبروك! 🎉' : 'انتهى الوقت',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primary),
                    ),
                    const SizedBox(height: 12),
                    Text(success ? 'نجحت! صنّفت $_collected عناصر.' : 'صنّفت $_collected عناصر فقط. جرّب مرة أخرى!',
                        style: TextStyle(color: Colors.white.withOpacity(0.9)), textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(14)),
                      child: Column(
                        children: [
                          Text('النقاط: $_score', style: const TextStyle(color: Colors.white, fontSize: 16)),
                          const SizedBox(height: 6),
                          Text('المجمعة: $_collected', style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _applyDifficulty(_difficulty ?? 'easy');
                            // hide overlay state
                            setState(() {
                              _showResult = false;
                              _resultShown = false;
                            });
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E5FF), foregroundColor: Colors.black),
                          child: const Text('إعادة المحاولة'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            await _awardPointsIfNeeded();
                            Navigator.pop(context);
                            Navigator.pop(context, true);
                          },
                          style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.white.withOpacity(0.12))),
                          child: const Text('العودة إلى الخريطة', style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: -40,
            child: CircleAvatar(radius: 40, backgroundColor: primary, child: Icon(icon, size: 44, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // -------------------------
  // Build
  // -------------------------
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF061021),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text('مهمة إعادة التدوير — ${_readableDifficulty()}', style: const TextStyle(color: Colors.white)),
          centerTitle: true,
          actions: [
            IconButton(
              onPressed: () {
                if (_difficulty == null) {
                  _showDifficultyBottomSheet();
                } else {
                  _toggleRunning();
                }
              },
              icon: Icon(_running ? Icons.pause_circle_filled : Icons.play_circle_fill, color: Colors.white),
            )
          ],
          leading: IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white)),
        ),
        body: Stack(children: [
          Positioned.fill(child: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF061021), Color(0xFF071A2A)])))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(children: [
              // Top stats
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(12)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [const Icon(Icons.timer, color: Color(0xFF00E5FF)), const SizedBox(width: 8), Text('الوقت: $_secondsLeft s', style: TextStyle(color: Colors.white.withOpacity(0.9)))]),
                  Row(children: [const Icon(Icons.flag, color: Colors.amber), const SizedBox(width: 8), Text('الهدف: $_target', style: TextStyle(color: Colors.white.withOpacity(0.9)))]),
                  Row(children: [
                    const Icon(Icons.check, color: Colors.greenAccent),
                    const SizedBox(width: 8),
                    Text('المجمعة: $_collected', style: TextStyle(color: Colors.white.withOpacity(0.9))),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(8)),
                      child: Text('العناصر: ${_items.length}', style: TextStyle(color: Colors.white.withOpacity(0.85))),
                    ),
                  ]),
                ]),
              ),
              const SizedBox(height: 12),

              // Main area
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.01), borderRadius: BorderRadius.circular(12)),
                  child: _difficulty == null
                      ? Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.recycling, size: 56, color: Colors.white70),
                      const SizedBox(height: 8),
                      Text('اختر مستوى الصعوبة لبدء اللعب', style: TextStyle(color: Colors.white.withOpacity(0.9))),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _showDifficultyBottomSheet, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E5FF), foregroundColor: Colors.black87), child: const Text('اختر مستوى')),
                    ]),
                  )
                      : Column(children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: _items.isEmpty
                                ? [
                              Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.hourglass_empty, size: 48, color: Colors.white70),
                                      const SizedBox(height: 8),
                                      Text('لا توجد عناصر حالياً', style: TextStyle(color: Colors.white.withOpacity(0.8))),
                                      const SizedBox(height: 6),
                                      Text(
                                        'تأكد من إضافة صور الأيقونات في assets/icons/ ثم تشغيل flutter pub get',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
                                      )
                                    ],
                                  ))
                            ]
                                : _items.map((it) {
                              return AnimatedBuilder(
                                animation: _shakeController,
                                builder: (c, child) {
                                  // Shake effect when wrong drop happens (global, simple)
                                  final dx = (_shakeController.isAnimating ? sin(_shakeAnim.value * pi * 6) * 6.0 : 0.0);
                                  return Transform.translate(offset: Offset(dx, 0), child: child);
                                },
                                child: _DraggableIcon(
                                  key: ValueKey('icon_${it.id}_${it.collected}'),
                                  item: it,
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Bins row
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        LinearProgressIndicator(
                          value: _target > 0 ? _collected / _target : 0,
                          backgroundColor: Colors.white.withOpacity(0.06),
                          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00E5FF)),
                          minHeight: 8,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 10,
                          runSpacing: 10,
                          children: _bins.map((b) => _buildBinNameTarget(b)).toList(),
                        ),

                        const SizedBox(height: 6),
                        Text('اسحب الصورة إلى اسم الحاوية الصحيح', style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12)),
                      ]),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 8),

              // Footer controls
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                TextButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (c) => AlertDialog(
                        backgroundColor: const Color(0xFF071827),
                        title: const Text('لماذا نعيد التدوير؟', style: TextStyle(color: Colors.white)),
                        content: const Text('إعادة التدوير تحفظ الموارد، تقلّل النفايات وتساعد الكائنات الحية. صنّف الأشياء لإعطاءها حياة جديدة!'),
                        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('حسناً'))],
                      ),
                    );
                  },
                  icon: const Icon(Icons.lightbulb, color: Color(0xFF00E5FF)),
                  label: Text('نصيحة', style: TextStyle(color: Colors.white.withOpacity(0.9))),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    _applyDifficulty(_difficulty ?? 'easy');
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('إعادة'),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E5FF), foregroundColor: Colors.black87),
                ),
              ]),
            ]),
          ),

          // Inline result overlay (kept for backward compatibility but suppressed with dialog)
          if (_showResult)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.25),
                // we rely on the dialog shown in _endGame() for final actions
              ),
            ),
        ]),
      ),
    );
  }

  Widget _buildBinNameTarget(String binName) {
    return DragTarget<_RecycleItem>(
      onWillAccept: (data) => data != null,
      onAccept: (data) {
        if (data.label == binName) {
          _onCorrectDrop(data.id);
          _showDropFeedback(binName, correct: true);
        } else {
          _onWrongDrop(data.id);
          _showDropFeedback(binName, correct: false);
        }
      },
      builder: (context, candidateData, rejectedData) {
        final hasCandidate = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 92,
          height: 84,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: hasCandidate ? Colors.white.withOpacity(0.06) : Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.04)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_binAsset[binName]?.isNotEmpty ?? false)
                SizedBox(
                  width: 36,
                  height: 36,
                  child: Image.asset(
                    _binAsset[binName]!,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Icon(Icons.delete_outline, color: Colors.white70),
                  ),
                )
              else
                Icon(Icons.delete_outline, color: Colors.white70),
              const SizedBox(height: 6),
              Text(
                binName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: hasCandidate ? Colors.white : Colors.white.withOpacity(0.9),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDropFeedback(String bin, {required bool correct}) {
    final color = correct ? Colors.green : Colors.orange;
    final overlay = OverlayEntry(builder: (context) {
      final screen = MediaQuery.of(context).size;
      return Positioned(
        bottom: 120,
        left: screen.width / 2 - 80,
        child: Material(
          color: Colors.transparent,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 360),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(color: color.withOpacity(0.95), borderRadius: BorderRadius.circular(12)),
            child: Text(correct ? 'ممتاز!' : 'ليس هنا', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
      );
    });

    Overlay.of(context).insert(overlay);
    Future.delayed(const Duration(milliseconds: 600), () => overlay.remove());
  }
}

/// Simple circular draggable icon widget with graceful fallback
class _DraggableIcon extends StatelessWidget {
  final _RecycleItem item;
  const _DraggableIcon({Key? key, required this.item}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (item.collected) return const SizedBox.shrink();

    return Draggable<_RecycleItem>(
      data: item,
      feedback: Material(
        color: Colors.transparent,
        child: _buildCircle(context, scale: 1.2, showLabel: true),
      ),
      childWhenDragging: Opacity(opacity: 0.28, child: _buildCircle(context)),
      child: _buildCircle(context),
    );
  }

  Widget _buildCircle(BuildContext context, {double scale = 1.0, bool showLabel = false}) {
    final double size = 84 * scale;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.02),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.04)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 6))],
          ),
          child: ClipOval(
            child: item.assetPath.isNotEmpty
                ? Image.asset(
              item.assetPath,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) {
                return Center(child: Icon(Icons.broken_image, color: Colors.white70, size: 32));
              },
            )
                : Center(child: Icon(Icons.broken_image, color: Colors.white70, size: 32)),
          ),
        ),
        if (showLabel) const SizedBox(height: 6),
        if (showLabel) Text(item.label, style: const TextStyle(color: Colors.white)),
      ],
    );
  }
}

class _RecycleItem {
  final int id;
  final String label;
  final String assetPath;
  final bool collected;

  _RecycleItem({required this.id, required this.label, required this.assetPath, this.collected = false});

  _RecycleItem copyWith({bool? collected}) {
    return _RecycleItem(id: id, label: label, assetPath: assetPath, collected: collected ?? this.collected);
  }
}
