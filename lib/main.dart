import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'config/firebase_config.dart';
import 'firebase_options.dart';
import 'screens/admin_panel_screen.dart';
import 'screens/live_test_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';
import 'screens/setup_screen.dart';
import 'screens/splash_screen.dart';
import 'services/database_service.dart';
import 'services/sync_service.dart';
import 'theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Garante URL do Realtime Database em todas as plataformas (evita "Cannot parse Firebase url").
  FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: FirebaseConfig.databaseUrl,
  );
  DatabaseService.instance.inicializarRealtimeDatabase();

  await Hive.initFlutter();
  await Hive.openBox<dynamic>(DatabaseService.boxHistoricoPendentes);

  await SyncService.instance.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: kDipontoAmareloGeometrico,
      primary: kDipontoAmareloGeometrico,
      onPrimary: kDipontoGrafite,
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: FirebaseConfig.appTitle,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        primaryColor: kDipontoAmareloGeometrico,
        scaffoldBackgroundColor: kDipontoGrafite,
        appBarTheme: const AppBarTheme(
          backgroundColor: kDipontoAmareloGeometrico,
          foregroundColor: kDipontoGrafite,
          iconTheme: IconThemeData(color: kDipontoGrafite),
          titleTextStyle: TextStyle(
            color: kDipontoGrafite,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
          elevation: 0,
          centerTitle: true,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1E293B),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF334155)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: kDipontoAmareloGeometrico, width: 2),
          ),
        ),
        dropdownMenuTheme: DropdownMenuThemeData(
          menuStyle: MenuStyle(
            backgroundColor: WidgetStateProperty.all(const Color(0xFF1E293B)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: kDipontoAmareloGeometrico,
            foregroundColor: kDipontoGrafite,
          ),
        ),
      ),
      home: const SplashScreen(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/admin': (_) => const AdminPanelScreen(),
        '/main': (_) => const MainScreen(nomeOperador: '', isAdmin: false),
        '/setup': (_) => const SetupScreen(nomeOperador: ''),
      },
      onGenerateRoute: (RouteSettings settings) {
        if (settings.name == '/live-test') {
          final LiveTestArgs args = settings.arguments! as LiveTestArgs;
          return MaterialPageRoute<void>(
            builder: (_) => LiveTestScreen(
              nomeOperador: args.nomeOperador,
              modelo: args.modelo,
              numeroOp: args.numeroOp,
              metaOp: args.metaOp,
              isSandbox: args.isSandbox,
            ),
            settings: settings,
          );
        }
        return null;
      },
    );
  }
}
