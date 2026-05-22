import 'package:flutter/material.dart';

import '../models/historico_teste_item.dart';
import '../models/sirene_model.dart';
import '../services/database_service.dart';
import '../theme/app_colors.dart';
import '../theme/industrial_theme.dart';
import '../utils/scale_utils.dart';

/// Detalhes dos testes de uma OP específica.
class OpDetailsScreen extends StatefulWidget {
  const OpDetailsScreen({super.key, required this.numeroOp});

  final String numeroOp;

  @override
  State<OpDetailsScreen> createState() => _OpDetailsScreenState();
}

class _OpDetailsScreenState extends State<OpDetailsScreen> {
  final DatabaseService _db = DatabaseService.instance;

  List<HistoricoTesteItem> _testes = [];
  Map<String, String> _nomesModelos = {};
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
      final List<Object> resultados = await Future.wait([
        _db.listarTestesDaOp(widget.numeroOp),
        _db.listarModelos(),
      ]);
      if (!mounted) return;
      final List<SireneModel> modelos = resultados[1] as List<SireneModel>;
      setState(() {
        _testes = resultados[0] as List<HistoricoTesteItem>;
        _nomesModelos = {
          for (final SireneModel m in modelos) m.idModelo: m.nome,
        };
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

  String _formatarDataHora(DateTime data) {
    String dois(int n) => n.toString().padLeft(2, '0');
    return '${dois(data.day)}/${dois(data.month)}/${data.year} '
        '${dois(data.hour)}:${dois(data.minute)}:${dois(data.second)}';
  }

  String _nomeModelo(String id) => _nomesModelos[id] ?? id;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: IndustrialTheme.darkShell(),
      child: Scaffold(
        appBar: AppBar(
          title: Text('OP ${widget.numeroOp}'),
        ),
        body: _buildCorpo(),
      ),
    );
  }

  Widget _buildCorpo() {
    if (_carregando) {
      return const Center(
        child: CircularProgressIndicator(color: kDipontoAmber),
      );
    }
    if (_erro != null) {
      return Center(child: Text('Erro: $_erro'));
    }
    if (_testes.isEmpty) {
      return const Center(
        child: Text(
          'Nenhum teste nesta OP.',
          style: TextStyle(color: IndustrialTheme.textoSecundario),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _testes.length,
      itemBuilder: (BuildContext context, int index) {
        final HistoricoTesteItem t = _testes[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: Icon(
              t.aprovado ? Icons.check_circle : Icons.cancel,
              color: t.aprovado ? Colors.greenAccent : Colors.redAccent,
              size: 36,
            ),
            title: Text(
              t.rotuloStatus,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: t.aprovado ? Colors.greenAccent : Colors.redAccent,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_formatarDataHora(t.dataHora)),
                Text('Operador: ${t.operador}'),
                Text('Modelo: ${_nomeModelo(t.idModelo)}'),
                Text(
                  'Potência: ${ScaleUtils.formatarWatts(t.potenciaLida)}',
                ),
                if (t.tempoTesteSegundos != null)
                  Text(
                    'Tempo de teste: ${t.tempoTesteSegundos}s',
                    style: const TextStyle(
                      color: kDipontoAmber,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            isThreeLine: true,
          ),
        );
      },
    );
  }
}
