import 'package:bill_splitter_app/screens/home_screen.dart';
import 'package:bill_splitter_app/screens/login_screen.dart';
import 'package:bill_splitter_app/services/auth_service.dart';
import 'package:bill_splitter_app/services/data_service.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Importa o tipo 'User' do Firebase

/// O AuthGate agora escuta o 'Stream' de autenticação do Firebase.
/// Ele reconstrói automaticamente quando o usuário faz login ou logout.
class AuthGate extends StatelessWidget {
  final AuthService authService;
  final DataService dataService;

  const AuthGate({
    super.key,
    required this.authService,
    required this.dataService,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      // 1. Escuta o 'authStateChanges' do AuthService
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        // 2. Se o snapshot ainda está carregando, mostra um spinner.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // 3. Se o snapshot tem dados (usuário não é nulo), o usuário está logado.
        if (snapshot.hasData) {
          // Vai para a HomeScreen
          return HomeScreen(
            authService: authService,
            dataService: dataService,
          );
        }

        // 4. Se não tem dados (usuário é nulo), o usuário não está logado.
        // Vai para a LoginScreen
        return LoginScreen(
          authService: authService,
        );
      },
    );
  }
}