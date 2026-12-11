import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../state/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Welcome / log-in screen (FIRST PAGE). Accounts are local profiles: the
/// email names the profile and progress stays on this device.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;
  bool _obscure = true;
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void initState() {
    super.initState();
    final s = AppScope.read(context);
    _email.text = s.email;
    _name.text = s.name;
  }

  @override
  void dispose() {
    _intro.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    AppScope.read(context).signIn(
      name: _name.text.trim(),
      email: _email.text.trim().toLowerCase(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cocoa,
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _SilkPainter())),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                child: AnimatedBuilder(
                  animation: _intro,
                  builder: (context, child) {
                    final t = Curves.easeOutCubic.transform(_intro.value);
                    return Opacity(
                      opacity: t,
                      child: Transform.translate(
                        offset: Offset(0, 30 * (1 - t)),
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    children: [
                      _FloatingLogo(controller: _intro),
                      const SizedBox(height: 18),
                      const Text(
                        'Welcome to OrienQuest',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.goldLight,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'An Educational Journey into Oriental Studies',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.goldLight.withValues(alpha: 0.8),
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 28),
                      _glassForm(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassForm() {
    const label = TextStyle(
      color: AppColors.goldLight,
      fontWeight: FontWeight.w600,
      fontSize: 15,
    );
    InputDecoration deco(String hint, IconData icon, {Widget? suffix}) =>
        InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, color: AppColors.goldLight),
          suffixIcon: suffix,
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.10),
          hintStyle: TextStyle(color: AppColors.goldLight.withValues(alpha: 0.6)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
          ),
          errorStyle: const TextStyle(color: Color(0xFFFFC2A8)),
        );
    const fieldText = TextStyle(color: AppColors.goldLight, fontSize: 16);

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: Colors.white.withValues(alpha: 0.12),
        border: Border.all(color: AppColors.goldLight.withValues(alpha: 0.35)),
        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 30)],
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _signUp ? 'Sign Up' : 'Log In',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.goldLight,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              child: _signUp
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Name', style: label),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _name,
                            style: fieldText,
                            textCapitalization: TextCapitalization.words,
                            decoration: deco('Your name', Icons.person_outline),
                            validator: (v) => _signUp && (v ?? '').trim().isEmpty
                                ? 'Please enter your name'
                                : null,
                          ),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            const Text('Email', style: label),
            const SizedBox(height: 6),
            TextFormField(
              key: const ValueKey('email'),
              controller: _email,
              style: fieldText,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: deco('scholar@orienquest.com', Icons.mail_outline),
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty) return 'Please enter your email';
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
                  return 'That email doesn’t look right';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            const Text('Password', style: label),
            const SizedBox(height: 6),
            TextFormField(
              key: const ValueKey('password'),
              controller: _password,
              style: fieldText,
              obscureText: _obscure,
              decoration: deco(
                '••••••••',
                Icons.lock_outline,
                suffix: IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  icon: Icon(
                    _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    color: AppColors.goldLight,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) => (v ?? '').length < 6
                  ? 'Use at least 6 characters'
                  : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Your OrienQuest profile lives on this device, so any password works for it.',
                    ),
                  ),
                ),
                child: const Text(
                  'Forgot Password?',
                  style: TextStyle(color: AppColors.gold, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 6),
            TactileButton(
              key: const ValueKey('submit'),
              label: _signUp ? 'Create Account' : 'Log In',
              onPressed: _submit,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.25))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'or',
                    style: TextStyle(color: AppColors.goldLight.withValues(alpha: 0.7)),
                  ),
                ),
                Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.25))),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _signUp ? 'Already have an account? ' : 'Don’t have an account? ',
                  style: TextStyle(
                    color: AppColors.goldLight.withValues(alpha: 0.85),
                    fontSize: 15,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _signUp = !_signUp),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  child: Text(
                    _signUp ? 'Log In' : 'Sign Up',
                    style: const TextStyle(
                      color: AppColors.goldLight,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.goldLight,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingLogo extends StatelessWidget {
  const _FloatingLogo({required this.controller});
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.elasticOut,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        width: 128,
        height: 150,
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withValues(alpha: 0.35),
              blurRadius: 40,
              spreadRadius: 4,
            ),
          ],
          shape: BoxShape.circle,
        ),
        child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
      ),
    );
  }
}

/// Flowing silk ribbons along the bottom of the welcome screen.
class _SilkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    for (var i = 0; i < 7; i++) {
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 + i * 0.4
        ..color = AppColors.goldLight.withValues(alpha: 0.05 + i * 0.02);
      final y0 = h * (0.78 + i * 0.015);
      final path = Path()..moveTo(-20, y0);
      path.cubicTo(
        w * 0.3,
        y0 + 90 - i * 8,
        w * 0.55,
        h * 0.98 - i * 14,
        w + 20,
        y0 - 150 + i * 12 + math.sin(i.toDouble()) * 10,
      );
      canvas.drawPath(path, p);
    }
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [AppColors.gold.withValues(alpha: 0.15), Colors.transparent],
      ).createShader(Rect.fromCircle(center: Offset(w / 2, h * 0.18), radius: w * 0.7));
    canvas.drawRect(Offset.zero & size, glow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
