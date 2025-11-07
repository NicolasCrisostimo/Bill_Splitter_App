import 'package:bill_splitter_app/auth_gate.dart';
import 'package:bill_splitter_app/services/auth_service.dart';
import 'package:bill_splitter_app/services/data_service.dart';
import 'package:bill_splitter_app/services/theme_service.dart'; 
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:provider/provider.dart'; 

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  await initializeDateFormatting('pt_BR', null);

  // Instancia o novo serviço de tema
  final themeService = ThemeService();

  final authService = AuthService();
  final dataService = DataService();

  runApp(
    // Usa um ChangeNotifierProvider para que o ThemeService
    ChangeNotifierProvider(
      create: (context) => themeService,
      child: MyApp(
        authService: authService,
        dataService: dataService,
        themeService: themeService, // Passa o serviço para o MyApp
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  final AuthService authService;
  final DataService dataService;
  // Recebe o serviço de tema
  final ThemeService themeService; 

  const MyApp({
    super.key,
    required this.authService,
    required this.dataService,
    required this.themeService,
  });

  @override
  Widget build(BuildContext context) {
    // 2.1 AnimatedBuilder
    return AnimatedBuilder(
      animation: themeService,
      builder: (context, child) {
        return MaterialApp(
          title: 'Divisor de Contas',
          
          // Define os temas claro e escuro
          theme: ThemeData(
            brightness: Brightness.light,
            colorSchemeSeed: const Color(0xFF673AB7), // Roxo como cor base
            useMaterial3: true,
            cardTheme: CardThemeData(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            ),
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            colorSchemeSeed: const Color(0xFF673AB7), // Roxo como cor base
            useMaterial3: true,
            cardTheme: CardThemeData(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            ),
          ),
          
          // Usa o tema do celular
          themeMode: themeService.themeMode, 
          
          home: AuthGate(authService: authService, dataService: dataService),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}