import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ds_flutter/data/services/auth_service.dart';
import 'package:ds_flutter/constants/points.dart';

class ClimateQuizGame extends StatefulWidget {
  const ClimateQuizGame({super.key});

  @override
  State<ClimateQuizGame> createState() => _ClimateQuizGameState();
}

class _ClimateQuizGameState extends State<ClimateQuizGame>
    with TickerProviderStateMixin {
  String? _difficulty;

  late List<QuizQuestion> _questions;
  int _currentIndex = 0;
  int _score = 0;

  int _timeLeft = 10;
  Timer? _timer;

  bool _answered = false;
  int _selected = -1;

  bool _finished = false;
  bool _pointsAwarded = false;

  late AnimationController _timerBar;

  @override
  void initState() {
    super.initState();
    _timerBar = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showDifficultySelector();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timerBar.dispose();
    super.dispose();
  }

  // -------------------------
  // Difficulty selection
  // -------------------------
  Future<void> _showDifficultySelector() async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 6,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const Text(
                      "اختبار البيئة 🌍",
                      style:
                      TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),

                    _difficultyTile("سهل", "6 أسئلة", "easy", Colors.green),
                    const SizedBox(height: 10),

                    _difficultyTile("متوسط", "8 أسئلة", "medium", Colors.orange),
                    const SizedBox(height: 10),

                    _difficultyTile("صعب", "10 أسئلة", "hard", Colors.red),
                    const SizedBox(height: 12),

                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("إلغاء"),
                    )
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _difficultyTile(String title, String subtitle, String key, Color color) {
    return InkWell(
      onTap: () {
        Navigator.pop(context);
        _startGame(key);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color,
              child: const Icon(Icons.quiz, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style:
                      TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
                  Text(subtitle),
                ],
              ),
            ),
            Icon(Icons.arrow_back_ios_new, color: color)
          ],
        ),
      ),
    );
  }

  // -------------------------
  // Start game
  // -------------------------
  void _startGame(String diff) {
    _difficulty = diff;

    final questionCount = diff == 'easy'
        ? 6
        : diff == 'medium'
        ? 8
        : 10;

    _timeLeft = diff == 'easy'
        ? 12
        : diff == 'medium'
        ? 10
        : 8;

    _questions = QuizBank.allQuestions.toList()..shuffle();
    _questions = _questions.take(questionCount).toList();

    _currentIndex = 0;
    _score = 0;
    _finished = false;
    _answered = false;
    _selected = -1;

    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timerBar.stop();
    _timerBar.reset();
    _timerBar.duration = Duration(seconds: _timeLeft);
    _timerBar.forward();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_finished && mounted) {
        if (_timeLeft > 0) {
          setState(() => _timeLeft--);
        } else {
          _handleAutoSkip();
        }
      }
    });
  }

  void _handleAutoSkip() {
    _answered = true;
    _selected = -1;
    setState(() {});
    Future.delayed(const Duration(milliseconds: 800), _nextQuestion);
  }

  // -------------------------
  // Interaction
  // -------------------------
  void _selectAnswer(int index) {
    if (_answered) return;

    _answered = true;
    _selected = index;

    if (index == _questions[_currentIndex].correctIndex) {
      _score += 20;
    }

    setState(() {});

    Future.delayed(const Duration(milliseconds: 800), _nextQuestion);
  }

  void _nextQuestion() {
    if (_currentIndex + 1 >= _questions.length) {
      _endGame();
      return;
    }

    _currentIndex++;
    _answered = false;
    _selected = -1;

    _timeLeft = _difficulty == 'easy'
        ? 12
        : _difficulty == 'medium'
        ? 10
        : 8;

    _startTimer();
  }

  // -------------------------
  // End game + Points
  // -------------------------
  void _endGame() {
    _finished = true;
    _timer?.cancel();

    Future.delayed(const Duration(milliseconds: 100), _awardPointsAndShowDialog);
  }

  Future<void> _awardPointsAndShowDialog() async {
    if (!_pointsAwarded) {
      _pointsAwarded = true;

      final auth = Provider.of<AuthService>(context, listen: false);
      final pts = kPointsByDifficulty[_difficulty] ?? 50;
      await auth.addPointsForCurrentUser(pts);

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("حصلت +$pts نقاط!")));
      }
    }

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _resultDialog(),
    );
  }

  // -------------------------
  // Result Dialog
  // -------------------------
  Widget _resultDialog() {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF071827).withOpacity(0.95),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.05)),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const SizedBox(height: 38),
                    Text("النتيجة: $_score",
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 10),
                    Text(
                      "أجبت ${(_score / 20).round()} من أصل ${_questions.length}",
                      style: TextStyle(color: Colors.white.withOpacity(0.8)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              _showDifficultySelector();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00E5FF),
                              foregroundColor: Colors.black,
                            ),
                            child: const Text("إعادة الاختبار"),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                              onPressed: () {
                                Navigator.pop(
                                    context); // Close the result dialog
                                Navigator.pop(context, true);
                              },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: Colors.white.withOpacity(0.08),
                              ),
                            ),
                            child: const Text(
                              "العودة للخريطة",
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ]),
                ),
              ),
            ),
            Positioned(
              top: -34,
              child: CircleAvatar(
                radius: 34,
                backgroundColor: Colors.greenAccent,
                child: const Icon(Icons.emoji_events, size: 34, color: Colors.black),
              ),
            )
          ],
        ),
      ),
    );
  }

  // -------------------------
  // Main Build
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
          centerTitle: true,
          title: const Text("اختبار البيئة", style: TextStyle(color: Colors.white)),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: _difficulty == null
            ? const Center(child: Text("اختر مستوى للبدء", style: TextStyle(color: Colors.white)))
            : _finished
            ? const SizedBox.shrink()
            : Column(
          children: [
            const SizedBox(height: 12),
            _timerBarWidget(),
            Expanded(child: _questionCard()),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Timer bar
  Widget _timerBarWidget() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: LinearProgressIndicator(
          value: _timerBar.value,
          backgroundColor: Colors.white.withOpacity(0.12),
          valueColor: const AlwaysStoppedAnimation(Color(0xFF00E5FF)),
        ),
      ),
    );
  }

  // Question card
  Widget _questionCard() {
    final q = _questions[_currentIndex];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.03),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.05)),
            ),
            child: Column(
              children: [
                Text(q.question,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold)),
                const SizedBox(height: 22),

                // Answers
                ...List.generate(
                  q.answers.length,
                      (i) => _answerButton(q.answers[i], i, q.correctIndex),
                ),

                const SizedBox(height: 16),

                if (_answered)
                  Text(q.fact,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white.withOpacity(0.7))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Single answer
  Widget _answerButton(String text, int index, int correctIndex) {
    final isSelected = _selected == index;
    final isCorrect = index == correctIndex;

    Color bg = Colors.white.withOpacity(0.06);
    Color border = Colors.white.withOpacity(0.10);

    if (_answered) {
      if (isCorrect) {
        bg = Colors.green.withOpacity(0.30);
        border = Colors.greenAccent;
      } else if (isSelected) {
        bg = Colors.red.withOpacity(0.30);
        border = Colors.redAccent;
      }
    }

    return GestureDetector(
      onTap: () => _selectAnswer(index),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}

// -------------------------
// Question model
// -------------------------
class QuizQuestion {
  final String question;
  final List<String> answers;
  final int correctIndex;
  final String fact;

  QuizQuestion({
    required this.question,
    required this.answers,
    required this.correctIndex,
    required this.fact,
  });
}

// -------------------------
// All questions pool
// -------------------------
class QuizBank {
  static List<QuizQuestion> allQuestions = [
    QuizQuestion(
      question: "ما هو أكثر غاز يسبب الاحتباس الحراري؟",
      answers: ["ثاني أكسيد الكربون", "الأكسجين", "النيتروجين", "الهيدروجين"],
      correctIndex: 0,
      fact: "CO₂ هو الغاز الأكثر مساهمة في الاحتباس الحراري.",
    ),
    QuizQuestion(
      question: "ما هو مصدر الطاقة المتجددة؟",
      answers: ["الفحم", "النفط", "الشمس", "الغاز"],
      correctIndex: 2,
      fact: "الطاقة الشمسية مصدر نظيف ومتجدد.",
    ),
    QuizQuestion(
      question: "أين تذهب معظم النفايات البلاستيكية؟",
      answers: ["إلى المحيطات", "إلى القمر", "إلى الغابات", "إلى المنازل"],
      correctIndex: 0,
      fact: "80% من البلاستيك ينتهي في البحار.",
    ),
    QuizQuestion(
      question: "ما الحيوان الأكثر تأثرًا بالبلاستيك؟",
      answers: ["الأسود", "الزراف", "السلاحف البحرية", "القطط"],
      correctIndex: 2,
      fact: "السلاحف تبتلع الأكياس البلاستيكية معتقدة أنها قناديل بحر.",
    ),
    QuizQuestion(
      question: "ما هي الطريقة الأفضل لتوفير الطاقة؟",
      answers: ["ترك الأنوار تعمل", "إطفاء الأجهزة غير الضرورية", "فتح النوافذ دائمًا", "استخدام الفحم"],
      correctIndex: 1,
      fact: "إطفاء الأجهزة يوفر طاقة ويقلل الانبعاثات.",
    ),
    QuizQuestion(
      question: "أي من التالي يعد طاقة نظيفة؟",
      answers: ["الوقود الأحفوري", "الرياح", "الديزل", "البنزين"],
      correctIndex: 1,
      fact: "طاقة الرياح مصدر متجدد وغير ملوّث.",
    ),

    QuizQuestion(
      question: "ما هي أكبر مشكلة بيئية يسببها قطع الأشجار؟",
      answers: ["زيادة التلوث", "تآكل التربة", "فقدان الموائل", "زيادة المطر"],
      correctIndex: 2,
      fact: "قطع الأشجار يدمر موائل الحيوانات ويقلل التنوع الحيوي.",
    ),

    QuizQuestion(
      question: "ما هو أكثر عنصر يمكن إعادة تدويره بسهولة؟",
      answers: ["الزجاج", "الألمنيوم", "الخشب", "الفحم"],
      correctIndex: 1,
      fact: "علب الألمنيوم تُعاد تدويرها بنسبة كبيرة وبكفاءة عالية.",
    ),

    QuizQuestion(
      question: "أي من التالي ليس طاقة متجددة؟",
      answers: ["الرياح", "الطاقة المائية", "الطاقة الشمسية", "الفحم"],
      correctIndex: 3,
      fact: "الفحم مصدر طاقة غير متجدد ويساهم في التلوث.",
    ),

    QuizQuestion(
      question: "ما هو أكبر مصدر لتلوث الهواء في المدن؟",
      answers: ["السيارات", "المصانع", "الأشجار", "الأنهار"],
      correctIndex: 0,
      fact: "عوادم السيارات مسؤولة عن نسبة كبيرة من تلوث الهواء.",
    ),

    QuizQuestion(
      question: "أين تتجمع النفايات البلاستيكية في البحار؟",
      answers: ["قرب الشاطئ", "في أعماق البحر فقط", "في دوامات محيطية كبيرة", "لا تبقى في البحر"],
      correctIndex: 2,
      fact: "دوامة المحيط الهادئ الشمالية تحتوي ملايين الأطنان من البلاستيك.",
    ),

    QuizQuestion(
      question: "ما الحيوان الذي يعتمد بشكل كبير على الجليد البحري؟",
      answers: ["الأسد", "الدب القطبي", "الفيل", "القرش"],
      correctIndex: 1,
      fact: "الدببة القطبية تحتاج الجليد للصيد والانتقال.",
    ),

    QuizQuestion(
      question: "أي من هذه الممارسات يوفر الماء؟",
      answers: ["ترك الصنبور مفتوحًا", "الاستحمام لفترات طويلة", "إصلاح التسريبات", "ري الحديقة نهارًا"],
      correctIndex: 2,
      fact: "التسريبات تضيع كميات هائلة من المياه سنويًا.",
    ),

    QuizQuestion(
      question: "ما هو الغاز الناتج عن حرق النفايات؟",
      answers: ["CO₂", "O₂", "N₂", "He"],
      correctIndex: 0,
      fact: "حرق النفايات يزيد من انبعاثات ثاني أكسيد الكربون.",
    ),

    QuizQuestion(
      question: "أين يجب رمي البطاريات؟",
      answers: ["مع النفايات العادية", "في البحر", "في حاويات خاصة", "في الحديقة"],
      correctIndex: 2,
      fact: "البطاريات تحتوي مواد سامة يجب التخلص منها بشكل خاص.",
    ),

    QuizQuestion(
      question: "ما الذي يساعد على تقليل تلوث التربة؟",
      answers: ["استخدام المبيدات بكثرة", "إعادة التدوير", "حرق القمامة", "التخلص من بقايا الطعام في الطبيعة"],
      correctIndex: 1,
      fact: "إعادة التدوير يقلل كمية النفايات المدفونة في التربة.",
    ),

    QuizQuestion(
      question: "أكثر مادة تستغرق وقتًا لتتحلل؟",
      answers: ["الورق", "قشرة الموز", "البلاستيك", "الخبز"],
      correctIndex: 2,
      fact: "البلاستيك قد يستغرق مئات السنين ليتحلل.",
    ),

    QuizQuestion(
      question: "ما هو المصدر الأساسي لتلوث البحار؟",
      answers: ["الأمطار", "الصرف الصحي", "الأسماك", "الثلوج"],
      correctIndex: 1,
      fact: "الصرف الصحي غير المعالج من أكبر ملوثات البحار.",
    ),

    QuizQuestion(
      question: "أي من التالي يقلل من انبعاثات غازات الدفيئة؟",
      answers: ["استخدام الطاقة الشمسية", "زيادة السفر بالطائرات", "حرق الوقود", "قطع الأشجار"],
      correctIndex: 0,
      fact: "الطاقة الشمسية تقلل الاعتماد على الوقود الأحفوري.",
    ),

    QuizQuestion(
      question: "أكثر دولة تعيد التدوير في العالم؟",
      answers: ["الولايات المتحدة", "ألمانيا", "الصين", "الهند"],
      correctIndex: 1,
      fact: "ألمانيا من الدول الرائدة عالميًا في إعادة التدوير.",
    ),

    QuizQuestion(
      question: "ما هو أكبر تهديد للشعاب المرجانية؟",
      answers: ["الأمواج", "التلوث وارتفاع الحرارة", "الأسماك الصغيرة", "الضوء"],
      correctIndex: 1,
      fact: "ارتفاع حرارة المحيط يؤدي إلى ابيضاض الشعاب.",
    ),

    QuizQuestion(
      question: "أي من هذه الأطعمة له بصمة كربونية أكبر؟",
      answers: ["الخضار", "الدجاج", "الفواكه", "اللحم البقري"],
      correctIndex: 3,
      fact: "إنتاج اللحم البقري يستهلك ماء وطاقة أكثر بكثير.",
    ),

    QuizQuestion(
      question: "ما هو أفضل بديل للأكياس البلاستيكية؟",
      answers: ["أكياس قماشية", "أكياس مضاعفة", "رمي الأكياس", "استخدام أكياس جديدة دائمًا"],
      correctIndex: 0,
      fact: "الأكياس القماشية قابلة لإعادة الاستخدام وصديقة للبيئة.",
    ),

    QuizQuestion(
      question: "لماذا يعد النبات مهمًا للهواء؟",
      answers: ["يزيد ثاني أكسيد الكربون", "يقلل الأكسجين", "ينقي الهواء", "يزيد التلوث"],
      correctIndex: 2,
      fact: "النباتات تمتص CO₂ وتطلق الأكسجين.",
    ),

    QuizQuestion(
      question: "ما هو السبب الأكبر لانقراض الحيوانات؟",
      answers: ["الحر", "الرياح", "فقدان الموائل", "الأمطار"],
      correctIndex: 2,
      fact: "فقدان الموائل من أخطر أسباب انقراض الأنواع.",
    ),

    QuizQuestion(
      question: "أي من هذه الإجراءات يحافظ على المياه؟",
      answers: ["ترك الحنفية مفتوحة", "استخدام دش قصير", "ملء المسبح يوميًا", "عدم إصلاح التسريب"],
      correctIndex: 1,
      fact: "الدش القصير يقلل من استهلاك المياه بشكل كبير.",
    ),

    QuizQuestion(
      question: "ما هو السبب الرئيسي لثقب الأوزون؟",
      answers: ["المطر", "مكيفات الهواء القديمة", "الغيوم", "الحرارة"],
      correctIndex: 1,
      fact: "غازات CFCs من المكيفات القديمة تدمر الأوزون.",
    ),

    QuizQuestion(
      question: "السماد الطبيعي يساعد على:",
      answers: ["زيادة التلوث", "تحسين التربة", "قتل النباتات", "تقليل الأكسجين"],
      correctIndex: 1,
      fact: "السماد الطبيعي يحسن جودة التربة ويساعد النباتات.",
    ),

    QuizQuestion(
      question: "ما هي أفضل وسيلة للتنقل البيئي؟",
      answers: ["السيارة", "الدراجة", "شاحنة", "دراجة نارية"],
      correctIndex: 1,
      fact: "الدراجات لا تصدر أي انبعاثات.",
    ),

    QuizQuestion(
      question: "ما هي نتيجة ارتفاع حرارة الأرض؟",
      answers: ["زيادة الجليد", "ارتفاع مستوى البحر", "نقص الأمطار", "زيادة الثلوج"],
      correctIndex: 1,
      fact: "ذوبان الجليد يؤدي لارتفاع مستوى البحار.",
    ),

    QuizQuestion(
      question: "ما السبب الأكبر لتلوث التربة؟",
      answers: ["الأوراق", "المعادن", "المبيدات الحشرية", "الأحجار"],
      correctIndex: 2,
      fact: "الاستخدام المفرط للمبيدات يلوث التربة بشدة.",
    ),

    QuizQuestion(
      question: "كيف يمكن تقليل استهلاك الكهرباء؟",
      answers: ["فتح الثلاجة كثيرًا", "استخدام مصابيح LED", "تشغيل المكيف طوال اليوم", "ترك الهاتف يشحن طوال الليل"],
      correctIndex: 1,
      fact: "مصابيح LED تستهلك طاقة أقل بكثير.",
    ),

    QuizQuestion(
      question: "ما هو أبسط تصرف صديق للبيئة؟",
      answers: ["رمي النفايات في أي مكان", "حمل زجاجة ماء قابلة لإعادة الاستخدام", "استخدام كيس بلاستيكي دائمًا", "شراء أغراض بكثرة"],
      correctIndex: 1,
      fact: "الزجاجات القابلة لإعادة الاستخدام تقلل النفايات.",
    ),

    QuizQuestion(
      question: "كيف نحافظ على الحياة البحرية؟",
      answers: ["رمي القمامة في البحر", "تجنب البلاستيك", "صيد أسماك صغيرة", "إلقاء الطعام في البحر"],
      correctIndex: 1,
      fact: "البلاستيك هو أكبر خطر على الحياة البحرية.",
    ),

    QuizQuestion(
      question: "ما الشيء الذي يساعد في تقليل تلوث الهواء؟",
      answers: ["القطارات", "الاشتعال المفتوح", "زراعة الأشجار", "حرق الورق"],
      correctIndex: 2,
      fact: "الأشجار تمتص الغازات الضارة وتنقي الهواء.",
    ),

    QuizQuestion(
      question: "ما هو أكثر مصدر للطاقة يستخدمه البشر اليوم؟",
      answers: ["الفحم", "الغاز", "الشمس", "الرياح"],
      correctIndex: 0,
      fact: "الفحم لا يزال مستخدمًا بشكل كبير رغم ضرره.",
    ),
  ];
}
