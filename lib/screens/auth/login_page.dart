import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:ds_flutter/routes.dart';
import 'package:ds_flutter/data/services/auth_service.dart';
import 'package:ds_flutter/data/models/user_model.dart';

class LoginPageFuturistic extends StatefulWidget {
  const LoginPageFuturistic({Key? key}) : super(key: key);

  @override
  State<LoginPageFuturistic> createState() => _LoginPageFuturisticState();
}

class _LoginPageFuturisticState extends State<LoginPageFuturistic>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _isLoading = false;

  late final AnimationController _anim;
  late final Animation<double> _cardScale;
  late final Animation<double> _fadeIn;

  final AuthService _auth = AuthService();

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _cardScale = Tween<double>(begin: 0.98, end: 1.0).animate(
      CurvedAnimation(parent: _anim, curve: Curves.easeOutBack),
    );
    _fadeIn = CurvedAnimation(parent: _anim, curve: Curves.easeIn);

    Future.delayed(const Duration(milliseconds: 140), () => _anim.forward());
  }

  @override
  void dispose() {
    _anim.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_isLoading) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء استكمال الحقول بشكل صحيح')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final usernameOrEmail = _usernameCtrl.text.trim();
    final password = _passwordCtrl.text;

    try {
      final UserModel? user = await _auth.login(usernameOrEmail, password);
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('بيانات غير صحيحة — حاول مجدداً')),
        );
        setState(() => _isLoading = false);
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('أهلاً ${user.name}')),
      );

      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ أثناء تسجيل الدخول: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onForgotPassword() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استعادة كلمة المرور'),
        content: const Text(
            'هذا التطبيق يخزن الحسابات محليًا على جهازك فقط. لا يوجد نظام لاستعادة كلمة المرور عبر البريد.'
                '\n\nإذا نسيت كلمة المرور، يمكنك إنشاء حساب جديد أو مسح التطبيق وإعادة التسجيل.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('حسناً')),
        ],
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
              Positioned(
                left: 12,
                top: 12,
                child: Row(
                  children: [
                    _circleIconButton(Icons.arrow_back_ios_new),
                    const SizedBox(width: 12),
                    Text(
                      'تسجيل الدخول',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  const SizedBox(height: 26),
                  Center(
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF00E5FF), Color(0xFFB388FF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00E5FF).withOpacity(0.16),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                        border: Border.all(color: Colors.white12, width: 1),
                      ),
                      child: ClipOval(
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Image.asset(
                            'assets/logo.png',
                            fit: BoxFit.contain,
                            errorBuilder: (c, e, s) => const Center(
                              child: Text('🔆', style: TextStyle(fontSize: 40)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'أهلاً بك مجددًا 👋',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.95),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'سجّل دخولك وابدأ مغامرة إنقاذ الكوكب',
                    style: TextStyle(color: Colors.white.withOpacity(0.65)),
                  ),
                  const SizedBox(height: 22),
                  ScaleTransition(
                    scale: _cardScale,
                    child: FadeTransition(
                      opacity: _fadeIn,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: ClipRRect(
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
                                    blurRadius: 24,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: _buildFormArea(),
                            ),
                          ),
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

  Widget _buildFormArea() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          _neonField(
            controller: _usernameCtrl,
            hint: 'اسم المستخدم أو البريد الإلكتروني',
            prefix: Icons.person_outline,
            validator: (s) => (s == null || s.trim().isEmpty) ? 'الرجاء إدخال اسم المستخدم أو البريد' : null,
          ),
          const SizedBox(height: 14),
          _neonField(
            controller: _passwordCtrl,
            hint: 'كلمة المرور',
            prefix: Icons.lock_outline,
            isPassword: true,
            obscure: _obscure,
            suffix: IconButton(
              splashRadius: 20,
              icon: Icon(
                _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: const Color(0xFFB388FF),
              ),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
            validator: (s) => (s == null || s.length < 4) ? 'كلمة المرور أقصر من اللازم' : null,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _onForgotPassword,
              child: Text(
                'نسيت كلمة المرور؟',
                style: TextStyle(color: Colors.white.withOpacity(0.7)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _handleLogin,
              icon: _isLoading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.login_rounded, size: 22),
              label: const Text('دخول'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E5FF),
                foregroundColor: Colors.black87,
                elevation: 14,
                shadowColor: const Color(0xFF00E5FF).withOpacity(0.28),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Divider(color: Colors.white.withOpacity(0.06), thickness: 1),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.0),
                child: Text('أو', style: TextStyle(color: Colors.white70)),
              ),
              Expanded(
                child: Divider(color: Colors.white.withOpacity(0.06), thickness: 1),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('ليس لديك حساب؟', style: TextStyle(color: Colors.white.withOpacity(0.7))),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.signup),
                child: const Text('سجّل الآن', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _neonField({
    required TextEditingController controller,
    required String hint,
    required IconData prefix,
    bool isPassword = false,
    bool obscure = false,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E5FF).withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword ? obscure : false,
        style: TextStyle(color: Colors.white.withOpacity(0.95)),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.45)),
          prefixIcon: Icon(prefix, color: const Color(0xFFB388FF)),
          suffixIcon: suffix,
        ),
        validator: validator,
      ),
    );
  }

  Widget _circleIconButton(IconData icon) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: IconButton(
        onPressed: () => Navigator.of(context).maybePop(),
        icon: Icon(icon, color: Colors.white.withOpacity(0.9)),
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
              ),
            ),
          ),
        ),
        Positioned(
          top: -60,
          right: -40,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [const Color(0xFF00E5FF).withOpacity(0.08), Colors.transparent]),
            ),
          ),
        ),
        Positioned(
          left: -40,
          bottom: -40,
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [const Color(0xFFB388FF).withOpacity(0.06), Colors.transparent]),
            ),
          ),
        ),
      ],
    );
  }
}
