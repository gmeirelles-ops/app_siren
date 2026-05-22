/// Configuração central do projeto Firebase — Sistema Sirenes QA.
abstract final class FirebaseConfig {
  static const String projectId = 'sistema-sirenes-qa';
  static const String appTitle = 'Sistema Sirenes QA';

  /// Realtime Database (ESP32 / teste_atual).
  static const String databaseUrl =
      'https://sistema-sirenes-qa-default-rtdb.firebaseio.com';
}
