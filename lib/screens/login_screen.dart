import 'package:bill_splitter_app/screens/register_screen.dart';
import 'package:bill_splitter_app/services/auth_service.dart';
import 'package:flutter/material.dart';

/// LoginScreen é a tela onde o usuário insere suas credenciais para entrar no app.
/// É um StatefulWidget porque precisa gerenciar o estado da mensagem de erro.
class LoginScreen extends StatefulWidget {
  final AuthService authService;

  const LoginScreen({super.key, required this.authService});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Controladores para obter o texto dos campos de e-mail и senha.
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Variável de estado para armazenar e exibir mensagens de erro.
  String? _errorMessage;

  /// Função chamada quando o botão "Entrar" é pressionado.
  void _login() async {
    // Tenta fazer o login usando o AuthService.
    final result = await widget.authService.login(
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
    );

    // Se o resultado não for nulo, significa que houve um erro.
    if (result != null) {
      // Atualiza o estado para exibir a mensagem de erro na tela.
      setState(() {
        _errorMessage = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Login', style: Theme.of(context).textTheme.headlineLarge),
              const SizedBox(height: 32),
              // Campo de texto para o e-mail.
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'E-mail'),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              // Campo de texto para a senha.
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Senha'),
                obscureText: true, // Esconde o texto da senha.
              ),
              const SizedBox(height: 24),
              // Botão de login.
              ElevatedButton(
                onPressed: _login,
                child: const Text('Entrar'),
              ),
              // Exibe a mensagem de erro, se houver uma.
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              const SizedBox(height: 16),
              // Botão para navegar para a tela de cadastro.
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RegisterScreen(authService: widget.authService),
                    ),
                  );
                },
                child: const Text('Não tem uma conta? Cadastre-se'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}