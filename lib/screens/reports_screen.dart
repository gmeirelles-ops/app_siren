import 'package:flutter/material.dart';

import '../models/op_resumo_model.dart';
import '../services/database_service.dart';
import '../theme/app_colors.dart';
import '../theme/industrial_theme.dart';
import 'op_details_screen.dart';

/// Lista de OPs únicas no histórico (gestão à vista).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final DatabaseService _db = DatabaseService.instance;

  List<OpResumo> _ops = [];
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final List<OpResumo> lista = await _db.listarOpsAgrupadas();
      if (!mounted) return;
      setState(() {
        _ops = lista;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.toString();
        _carregando = false;
      });
    }
  }

  String _formatarData(DateTime data) {
    String dois(int n) => n.toString().padLeft(2, '0');
    return '${dois(data.day)}/${dois(data.month)}/${data.year}';
  }

  void _abrirOp(OpResumo op) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OpDetailsScreen(numeroOp: op.numeroOp),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando) {
      return const Center(
        child: CircularProgressIndicator(color: kDipontoAmber),
      );
    }
    if (_erro != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Erro: $_erro', style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 16),
            FilledButton(onPressed: _carregar, child: const Text('Tentar novamente')),
          ],
        ),
      );
    }

    if (_ops.isEmpty) {
      return const Center(
        child: Text(
          'Nenhuma OP registrada no histórico.',
          style: TextStyle(color: IndustrialTheme.textoSecundario),
        ),
      );
    }

    return RefreshIndicator(
      color: kDipontoAmber,
      onRefresh: _carregar,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _ops.length,
        itemBuilder: (BuildContext context, int index) {
          final OpResumo op = _ops[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: kDipontoAmber.withValues(alpha: 0.2),
                child: const Icon(Icons.assignment, color: kDipontoAmber),
              ),
              title: Text(
                'OP ${op.numeroOp}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              subtitle: Text(
                '${op.totalTestes} teste${op.totalTestes == 1 ? '' : 's'} · '
                'Última: ${_formatarData(op.dataMaisRecente)}',
                style: const TextStyle(color: IndustrialTheme.textoSecundario),
              ),
              trailing: const Icon(Icons.chevron_right, color: kDipontoAmber),
              onTap: () => _abrirOp(op),
            ),
          );
        },
      ),
    );
  }
}
