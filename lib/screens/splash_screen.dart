import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/diponto_ring_symbol.dart';
import 'login_screen.dart';

/// Splash Diponto — fundo amarelo geométrico, texto estático e anel girando.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _duracaoGiro = Duration(milliseconds: 2500);

  late final AnimationController _controller;
  late final Animation<double> _rotacao;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duracaoGiro);
    _rotacao = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );
    _controller.forward().then((_) => _transicaoParaLogin());
  }

  Future<void> _transicaoParaLogin() async {
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const LoginScreen(),
        transitionDuration: const Duration(milliseconds: 600),
        transitionsBuilder: (_, Animation<double> anim, _, Widget child) {
          return FadeTransition(opacity: anim, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kDipontoAmareloGeometrico,
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: _rotacao,
            builder: (BuildContext context, Widget? child) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _logoTexto(),
                  const SizedBox(width: 20),
                  DipontoRingSymbol(
                    size: 96,
                    rotationTurns: _rotacao.value,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _logoTexto() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'diponto',
          style: TextStyle(
            fontSize: 52,
            fontWeight: FontWeight.w300,
            color: Colors.white,
            height: 1,
            letterSpacing: -1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 4),
          child: Text(
            'Smart',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w400,
              color: Colors.white.withValues(alpha: 0.95),
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }
}
