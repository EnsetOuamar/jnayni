import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'providers/daily_provider.dart';
import 'providers/workers_provider.dart';
import 'ui/screens/activation_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => WorkersProvider()..load()),
        ChangeNotifierProvider(create: (_) => DailyProvider()..load()),
      ],
      child: const SandouqApp(),
    ),
  );
}

class SandouqApp extends StatelessWidget {
  const SandouqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'إدارة العمال',
      debugShowCheckedModeBanner: false,
      // Arabic only -> the whole app is automatically right-to-left.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.green,
        // Big, easy-to-hit buttons.
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            textStyle:
                const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
      ),
      home: const ActivationGate(),
    );
  }
}
