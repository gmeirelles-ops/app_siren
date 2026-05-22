import 'package:flutter/material.dart';

import '../services/database_service.dart';
import '../theme/app_colors.dart';
import '../theme/industrial_theme.dart';

/// Ranking de produtividade diária por operador.
class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  final DatabaseService _db = DatabaseService.instance;

  List<MapEntry<String, int>> _ranking = [];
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
      final Map<String, int> mapa = await _db.rankingProdutividadeDiaria();
      if (!mounted) return;
      setState(() {
        _ranking = mapa.entries.toList();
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
            FilledButton(onPressed: _carregar, child: const Text('Recarregar')),
          ],
        ),
      );
    }

    if (_ranking.isEmpty) {
      return const Center(
        child: Text(
          'Nenhum teste registrado hoje.',
          style: TextStyle(color: IndustrialTheme.textoSecundario),
        ),
      );
    }

    final MapEntry<String, int> lider = _ranking.first;

    return RefreshIndicator(
      color: kDipontoAmber,
      onRefresh: _carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _podio(lider),
          const SizedBox(height: 24),
          const Text(
            'Ranking completo',
            style: TextStyle(
              color: kDipontoAmber,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(_ranking.length, (int i) => _itemLista(i)),
        ],
      ),
    );
  }

  Widget _podio(MapEntry<String, int> lider) {
    return Card(
      color: kDipontoAmber.withValues(alpha: 0.12),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.emoji_events, size: 72, color: kDipontoAmber),
            const SizedBox(height: 12),
            const Text(
              'Líder do Dia',
              style: TextStyle(
                color: kDipontoAmber,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              lider.key,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${lider.value} testes realizados',
              style: const TextStyle(
                fontSize: 16,
                color: IndustrialTheme.textoSecundario,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemLista(int posicao) {
    final MapEntry<String, int> item = _ranking[posicao];
    final bool primeiro = posicao == 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: primeiro
          ? kDipontoAmber.withValues(alpha: 0.08)
          : IndustrialTheme.card,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              primeiro ? kDipontoAmber : IndustrialTheme.borda,
          foregroundColor: primeiro ? kDipontoNavy : Colors.white,
          child: primeiro
              ? const Icon(Icons.emoji_events, size: 22)
              : Text('${posicao + 1}'),
        ),
        title: Text(
          item.key,
          style: TextStyle(
            fontWeight: primeiro ? FontWeight.bold : FontWeight.w500,
            color: primeiro ? kDipontoAmber : Colors.white,
          ),
        ),
        trailing: Text(
          '${item.value}',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: primeiro ? kDipontoAmber : Colors.white70,
          ),
        ),
        subtitle: Text(
          '${item.value} teste${item.value == 1 ? '' : 's'}',
          style: const TextStyle(color: IndustrialTheme.textoSecundario),
        ),
      ),
    );
  }
}
