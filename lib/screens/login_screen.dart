import 'package:flutter/material.dart';

import '../models/operador_model.dart';
import '../services/database_service.dart';
import '../theme/app_colors.dart';
import 'main_screen.dart';

/// Porta de entrada da bancada – operadores em tempo real (Firestore).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color _fundoEscuro = Color(0xFF0F172A);
  static const String _senhaGestor = '9999';

  final DatabaseService _db = DatabaseService.instance;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  OperadorModel? _operadorSelecionado;

  void _iniciarTurno() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final OperadorModel? operador = _operadorSelecionado;
    if (operador == null) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => MainScreen(
          nomeOperador: operador.nome,
          isAdmin: false,
        ),
      ),
    );
  }

  Future<void> _abrirAcessoGestor() async {
    final TextEditingController senhaController = TextEditingController();

    try {
      final String? senha = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext ctx) {
          return AlertDialog(
            title: const Text('Acesso Restrito'),
            content: TextField(
              controller: senhaController,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Senha de Acesso',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) =>
                  Navigator.of(ctx).pop(senhaController.text),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.of(ctx).pop(senhaController.text),
                child: const Text('Entrar'),
              ),
            ],
          );
        },
      );

      if (!mounted || senha == null) return;

      if (senha == _senhaGestor) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => const MainScreen(
              nomeOperador: 'Gestor QA',
              isAdmin: true,
            ),
          ),
        );
      } else {
        _mostrarErro('Senha incorreta.');
      }
    } finally {
      senhaController.dispose();
    }
  }

  void _mostrarErro(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: Colors.red.shade800,
      ),
    );
  }

  Widget _dropdownOperadores(List<OperadorModel> operadores) {
    final OperadorModel valorAtual =
        _operadorSelecionado != null &&
                operadores.any((OperadorModel o) => o.id == _operadorSelecionado!.id)
            ? _operadorSelecionado!
            : operadores.first;

    return DropdownButtonFormField<OperadorModel>(
      value: valorAtual,
      dropdownColor: const Color(0xFF1E293B),
      style: const TextStyle(color: Colors.white, fontSize: 16),
      decoration: _campoDecoracao(
        label: 'Operador',
        icon: Icons.person_outline,
      ),
      items: operadores
          .map(
            (OperadorModel op) => DropdownMenuItem<OperadorModel>(
              value: op,
              child: Text(op.nome),
            ),
          )
          .toList(),
      onChanged: (OperadorModel? value) {
        setState(() => _operadorSelecionado = value);
      },
      validator: (OperadorModel? value) {
        if (value == null) return 'Selecione um operador';
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundoEscuro,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/images/logo.png',
                          width: 200,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'QA Diponto',
                          style: TextStyle(
                            color: kDipontoAmber.withValues(alpha: 0.9),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 40),
                        StreamBuilder<List<OperadorModel>>(
                          stream: _db.streamOperadores(),
                          builder: (
                            BuildContext context,
                            AsyncSnapshot<List<OperadorModel>> snap,
                          ) {
                            if (snap.connectionState ==
                                    ConnectionState.waiting &&
                                !snap.hasData) {
                              return const Padding(
                                padding: EdgeInsets.all(24),
                                child: CircularProgressIndicator(
                                  color: kDipontoAmber,
                                ),
                              );
                            }
                            if (snap.hasError) {
                              return Text(
                                'Erro ao carregar operadores: ${snap.error}',
                                style: const TextStyle(color: Colors.redAccent),
                                textAlign: TextAlign.center,
                              );
                            }
                            final List<OperadorModel> operadores =
                                snap.data ?? [];
                            if (operadores.isEmpty) {
                              return const Text(
                                'Nenhum operador cadastrado.\n'
                                'Peça ao gestor para cadastrar na Área do Gestor.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white70),
                              );
                            }
                            return Column(
                              children: [
                                _dropdownOperadores(operadores),
                                const SizedBox(height: 36),
                                SizedBox(
                                  width: double.infinity,
                                  height: 52,
                                  child: FilledButton(
                                    onPressed: _iniciarTurno,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: kDipontoAmber,
                                      foregroundColor: kDipontoNavy,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text(
                                      'INICIAR TURNO',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: TextButton(
                onPressed: _abrirAcessoGestor,
                child: Text(
                  'Acesso Restrito (Gestor)',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _campoDecoracao({
    required String label,
    required IconData icon,
  }) {
    const Color borda = Color(0xFF334155);
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey.shade400),
      prefixIcon: Icon(icon, color: kDipontoAmber),
      filled: true,
      fillColor: const Color(0xFF1E293B),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: borda),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kDipontoAmber, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.red.shade400),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.red.shade400, width: 2),
      ),
    );
  }
}
