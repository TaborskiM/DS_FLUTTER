import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:ds_flutter/data/services/auth_service.dart';
import 'package:ds_flutter/constants/points.dart';



class RecycleGamePage extends StatefulWidget {
  const RecycleGamePage({Key? key}) : super(key: key);

  @override
  State<RecycleGamePage> createState() => _RecycleGamePageState();
}

class _RecycleGamePageState extends State<RecycleGamePage> with TickerProviderStateMixin {
  String? _difficulty;
  int _gridSize = 4;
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
  int _target = 4;
  bool _showResult = false;
  bool _won = false;

  final Random _rnd = Random();

  @override
  void initState() {
    super.initState();
    _secondsLeft = _timeLimit;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showDifficultyBottomSheet();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _applyDifficulty(String diff) {
    setState(() {
      _difficulty = diff;
      if (diff == 'easy') {
        _gridSize = 8;
        _timeLimit = 60;
      } else if (diff == 'medium') {
        _gridSize = 12;
        _timeLimit = 70;
      } else {
        _gridSize = 16;
        _timeLimit = 50;
      }
      _target = _gridSize;
      _resetGame();
      _startGame();
    });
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
    _items = _generateItems(_gridSize);
    _precacheItemAssets();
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
    _running = true;
    _startTimer();
    setState(() {});
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        if (_secondsLeft > 0) {
          _secondsLeft--;
        } else {
          _endGame();
        }
      });
    });
  }

  List<_RecycleItem> _generateItems(int n) {
    final types = _bins;
    final List<_RecycleItem> list = [];
    for (int i = 0; i < n; i++) {
      final type = types[_rnd.nextInt(types.length)];
      final asset = _binAsset[type] ?? '';
      list.add(_RecycleItem(
        id: i,
        label: type,
        assetPath: asset,
      ));
    }
    list.shuffle();
    return list;
  }

  void _onCorrectDrop(int id) {
    final idx = _items.indexWhere((it) => it.id == id && !it.collected);
    if (idx == -1) return;

    setState(() {
      _items[idx] = _items[idx].copyWith(collected: true);
      _collected++;
      _score += 50;
    });

    Future.delayed(const Duration(milliseconds: 240), () {
      if (!mounted) return;
      setState(() {
        _items.removeWhere((it) => it.id == id && it.collected);
        if (_collected >= _target) _endGame();
      });
    });
  }

  void _onWrongDrop(int id) {
    final idx = _items.indexWhere((it) => it.id == id && !it.collected);
    if (idx == -1) return;
    setState(() {
      _items.removeAt(idx);
      _missed++;
    });
    if (_items.isEmpty || _collected + _missed >= _target) {
      _endGame();
    }
  }

  void _endGame() {
    _timer?.cancel();
    _running = false;
    _won = _collected >= _target;
    _showResult = true;
    setState(() {});
    if (_won) {
      _awardPointsIfNeeded();
    }
  }
  Future<void> _awardPointsIfNeeded() async {
    if (!_won) return;
    if (_difficulty == null) return;

    final awarded = kPointsByDifficulty[_difficulty!] ?? 50;
    final updated = await AuthService().addPointsForCurrentUser(awarded);

    if (!mounted) return;
    if (updated != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حصلت +$awarded نقاط — المجموع الآن ${updated.points}')),
      );
    }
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
          title: Text('مهمة إعادة التدوير — ${_readableDifficulty()}', style: const TextStyle(color: Colors.white)),
          centerTitle: true,
          actions: [
            IconButton(
              onPressed: () {
                if (_difficulty == null) {
                  _showDifficultyBottomSheet();
                } else {
                  setState(() {
                    if (_running) {
                      _timer?.cancel();
                    } else {
                      _startTimer();
                    }
                    _running = !_running;
                  });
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
                              return _DraggableIcon(
                                key: ValueKey('icon_${it.id}_${it.collected}'),
                                item: it,
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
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

          if (_showResult)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.6),
                child: Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 26),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: const Color(0xFF071827), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(0.06))),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(_won ? 'مبروك! 🎉' : 'انتهى الوقت', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Text(_won ? 'نجحت! صنّفت $_collected عناصر.' : 'صنّفت $_collected عناصر فقط. حاول مرّةً أخرى!', style: TextStyle(color: Colors.white.withOpacity(0.9)), textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        ElevatedButton(onPressed: () {
                          _applyDifficulty(_difficulty ?? 'easy');
                          setState(() { _showResult = false; });
                        }, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E5FF), foregroundColor: Colors.black87), child: const Text('إعادة المحاولة')),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          onPressed: () async {
                            await _awardPointsIfNeeded();
                            Navigator.pop(context, true);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(color: Colors.white.withOpacity(0.12)),
                          ),
                          child: const Text('العودة إلى الخريطة'),
                        ),

                      ]),
                    ]),
                  ),
                ),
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
          child: Center(
            child: Text(
              binName,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: hasCandidate ? Colors.white : Colors.white.withOpacity(0.9),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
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

/// Simple circular draggable icon widget
class _DraggableIcon extends StatelessWidget {
  final _RecycleItem item;
  const _DraggableIcon({Key? key, required this.item}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (item.collected) return const SizedBox.shrink();

    return Draggable<_RecycleItem>(
      data: item,
      feedback: _buildCircle(context, scale: 1.2, showLabel: true),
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
        if (showLabel)
          const SizedBox(height: 6),
        if (showLabel)
          Text(item.label, style: TextStyle(color: Colors.white.withOpacity(0.9))),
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
