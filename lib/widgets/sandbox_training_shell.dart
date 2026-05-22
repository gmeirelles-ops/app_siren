import 'package:flutter/material.dart';

/// Envolve a tela de teste em modo treinamento — aviso visual extremo.
class SandboxTrainingShell extends StatelessWidget {
  const SandboxTrainingShell({
    super.key,
    required this.child,
    required this.isSandbox,
  });

  final Widget child;
  final bool isSandbox;

  static const Color _cianoTreinamento = Color(0xFF22D3EE);
  static const Color _roxoTreinamento = Color(0xFF7C3AED);

  @override
  Widget build(BuildContext context) {
    if (!isSandbox) return child;

    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _ListrasIsolamentoPainter(),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Material(
            elevation: 8,
            color: Colors.red.shade900,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'MODO TREINAMENTO - RESULTADOS NÃO SERÃO SALVOS',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          letterSpacing: 0.4,
                          shadows: [
                            Shadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 56,
          right: 0,
          child: Banner(
            message: 'SANDBOX',
            location: BannerLocation.topEnd,
            color: _roxoTreinamento,
            textStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 11,
              letterSpacing: 1,
            ),
            child: const SizedBox(width: 64, height: 64),
          ),
        ),
      ],
    );
  }

  /// Cor do botão primário conforme o modo (ciano — distinto do âmbar de produção).
  static Color corAcaoPrimaria(bool isSandbox) =>
      isSandbox ? _cianoTreinamento : const Color(0xFFFFBF00);

  /// Roxo de destaque para badges e elementos secundários no sandbox.
  static Color corDestaqueSandbox() => _roxoTreinamento;

  static Color corTextoAcaoPrimaria(bool isSandbox) =>
      isSandbox ? const Color(0xFF0F172A) : const Color(0xFF0D1B2A);
}

class _ListrasIsolamentoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const double larguraListra = 14;
    final Paint amarelo = Paint()..color = const Color(0xFFFDB913);
    final Paint preto = Paint()..color = Colors.black.withValues(alpha: 0.55);

    for (double x = -size.height; x < size.width + size.height; x += larguraListra * 2) {
      final Path path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + larguraListra, 0)
        ..lineTo(x + larguraListra - size.height, size.height)
        ..lineTo(x - size.height, size.height)
        ..close();
      canvas.drawPath(path, amarelo);
      final Path path2 = Path()
        ..moveTo(x + larguraListra, 0)
        ..lineTo(x + larguraListra * 2, 0)
        ..lineTo(x + larguraListra * 2 - size.height, size.height)
        ..lineTo(x + larguraListra - size.height, size.height)
        ..close();
      canvas.drawPath(path2, preto);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
