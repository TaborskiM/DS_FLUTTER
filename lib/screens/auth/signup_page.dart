import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ds_flutter/routes.dart';
import 'package:ds_flutter/data/services/auth_service.dart';
import 'package:ds_flutter/data/models/user_model.dart';

class SignupPageFuturistic extends StatefulWidget {
  const SignupPageFuturistic({Key? key}) : super(key: key);

  @override
  State<SignupPageFuturistic> createState() => _SignupPageFuturisticState();
}

class _SignupPageFuturisticState extends State<SignupPageFuturistic>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _obscure1 = true;
  bool _obscure2 = true;

  late final AnimationController _anim;
  late final Animation<double> _cardScale;
  late final Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _cardScale = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(parent: _anim, curve: Curves.easeOutBack),
    );

    _fadeIn = CurvedAnimation(parent: _anim, curve: Curves.easeIn);

    Future.delayed(const Duration(milliseconds: 180), () => _anim.forward());
  }

  @override
  void dispose() {
    _anim.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSignup() async {
    final auth = Provider.of<AuthService>(context, listen: false);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    // generate username
    final username = email.contains('@')
        ? email.split('@').first
        : name.replaceAll(' ', '').toLowerCase();

    final hashed = AuthService.hashPassword(password);

    final user = UserModel(
      username: username.toLowerCase(),
      name: name.isEmpty ? username : name,
      email: email.toLowerCase(),
      passwordHash: hashed,
      points: 0,
    );

    final success = await auth.registerUser(user);

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'اسم المستخدم موجود مسبقاً')),
      );
      return;
    }

    // Success
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم إنشاء الحساب بنجاح — أهلاً ${user.name}')),
    );

    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;

    Navigator.pushReplacementNamed(context, AppRoutes.home);
  }

  // -------------------------------------------------------------
  // UI BUILD
  // -------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);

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
                      'فتح حساب جديد',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  const SizedBox(height: 40),
                  Center(
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF00E5FF), Color(0xFFB388FF)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00E5FF).withOpacity(0.15),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          )
                        ],
                        border: Border.all(color: Colors.white12),
                      ),
                      child: ClipOval(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Image.asset(
                            'assets/logo/logo.jpg',
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                            const Center(child: Text("🔆", style: TextStyle(fontSize: 36))),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'أنشئ حسابك الجديد 🌱',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.95),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'املأ المعلومات التالية للانضمام إلى مغامري أرضي',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withOpacity(0.65)),
                  ),
                  const SizedBox(height: 22),
                  ScaleTransition(
                    scale: _cardScale,
                    child: FadeTransition(
                      opacity: _fadeIn,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: _glassCard(auth),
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

  Widget _glassCard(AuthService auth) {
    final isLoading = auth.isLoading;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                _neonField(
                  controller: _nameCtrl,
                  prefix: Icons.person_outline,
                  hint: "الاسم الكامل",
                  validator: (v) => (v == null || v.isEmpty) ? "الرجاء إدخال الاسم" : null,
                ),
                const SizedBox(height: 14),
                _neonField(
                  controller: _emailCtrl,
                  prefix: Icons.email_outlined,
                  hint: "البريد الإلكتروني",
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) =>
                  (v == null || !v.contains("@")) ? "البريد غير صالح" : null,
                ),
                const SizedBox(height: 14),
                _neonField(
                  controller: _passwordCtrl,
                  prefix: Icons.lock_outline,
                  hint: "كلمة المرور",
                  isPassword: true,
                  obscure: _obscure1,
                  suffix: IconButton(
                    icon: Icon(
                      _obscure1
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: const Color(0xFFB388FF),
                    ),
                    onPressed: () => setState(() => _obscure1 = !_obscure1),
                  ),
                  validator: (v) =>
                  (v == null || v.length < 6) ? "الحد الأدنى 6 أحرف" : null,
                ),
                const SizedBox(height: 14),
                _neonField(
                  controller: _confirmCtrl,
                  prefix: Icons.lock_outline,
                  hint: "تأكيد كلمة المرور",
                  isPassword: true,
                  obscure: _obscure2,
                  suffix: IconButton(
                    icon: Icon(
                      _obscure2
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: const Color(0xFFB388FF),
                    ),
                    onPressed: () => setState(() => _obscure2 = !_obscure2),
                  ),
                  validator: (v) =>
                  (v != _passwordCtrl.text) ? "كلمة المرور غير متطابقة" : null,
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: isLoading ? null : _handleSignup,
                    icon: isLoading
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.person_add_alt_1, size: 22),
                    label: Text(isLoading ? 'جاري الإنشاء...' : "إنشاء الحساب"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E5FF),
                      foregroundColor: Colors.black87,
                      elevation: 14,
                      shadowColor: const Color(0xFF00E5FF).withOpacity(0.28),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "لديك حساب بالفعل؟",
                      style: TextStyle(color: Colors.white.withOpacity(0.65)),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.login);
                      },
                      child: const Text(
                        "تسجيل دخول",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _neonField({
    required TextEditingController controller,
    required IconData prefix,
    required String hint,
    bool isPassword = false,
    bool obscure = false,
    Widget? suffix,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword ? obscure : false,
        validator: validator,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.45)),
          prefixIcon: Icon(prefix, color: const Color(0xFFB388FF)),
          suffixIcon: suffix,
        ),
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
        onPressed: () => Navigator.pop(context),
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
          right: -50,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF00E5FF).withOpacity(0.08),
                  Colors.transparent
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -60,
          left: -50,
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFFB388FF).withOpacity(0.07),
                  Colors.transparent
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
