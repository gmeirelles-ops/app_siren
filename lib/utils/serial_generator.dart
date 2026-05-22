/// Geração de número de série industrial (padrão Diponto).
///
/// Formato: [codigoProduto 3 dígitos] + [ano 2 dígitos] + [peça 4 dígitos].
/// Exemplo: `080` + `26` + `0036` → `080260036`.
abstract final class SerialGenerator {
  static String gerarSerial(String codigoProduto, int numeroPeca) {
    final String codigo = codigoProduto.padLeft(3, '0');
    final String codigoNormalizado = codigo.length > 3
        ? codigo.substring(codigo.length - 3)
        : codigo;
    final String ano =
        DateTime.now().year.toString().substring(2);
    final String peca = numeroPeca.toString().padLeft(4, '0');
    return '$codigoNormalizado$ano$peca';
  }
}
