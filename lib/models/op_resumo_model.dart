/// Resumo de uma Ordem de Produção no histórico.
class OpResumo {
  const OpResumo({
    required this.numeroOp,
    required this.totalTestes,
    required this.dataMaisRecente,
  });

  final String numeroOp;
  final int totalTestes;
  final DateTime dataMaisRecente;
}
