import 'package:bill_splitter_app/services/auth_service.dart';
import 'package:flutter/material.dart';

/// A Tela de Cadastro não muda quase nada na sua estrutura.
/// A lógica de validação do formulário permanece a mesma.
/// A única mudança é no método _register, que agora chama
/// o novo AuthService baseado no Firebase.
class RegisterScreen extends StatefulWidget {
  final AuthService authService;

  const RegisterScreen({super.key, required this.authService});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Chave global para identificar e validar o formulário
  final _formKey = GlobalKey<FormState>();

  // Controladores para os campos de texto
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Variáveis de estado
  String? _errorMessage;
  bool _isLoading = false;

  @override
  void dispose() {
    // Limpa os controladores quando a tela é descartada
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Tenta registrar o usuário.
  Future<void> _register() async {
    // 1. Valida o formulário usando a _formKey
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      // 2. Chama o método de registro do AuthService (agora com Firebase)
      final error = await widget.authService.register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // 3. Atualiza o estado com o resultado
      setState(() {
        _isLoading = false;
        _errorMessage = error;
      });

      // Se o registro for bem-sucedido (sem erro),
      // o AuthGate irá detectar a mudança e navegar para a HomeScreen automaticamente.
      // Não precisamos mais do Navigator.pop(context).
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Criar Conta'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey, // Associa a chave ao formulário
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- Campo Nome ---
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Nome'),
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor, digite seu nome.';
                    }
                    // Validação para não permitir números no nome
                    if (RegExp(r'[0-9]').hasMatch(value)) {
                      return 'O nome não pode conter números.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // --- Campo E-mail ---
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'E-mail'),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor, digite seu e-mail.';
                    }
                    // Expressão regular para validar o formato do e-mail
                    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
                    if (!emailRegex.hasMatch(value.trim())) {
                      return 'Digite um e-mail válido.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // --- Campo Senha ---
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(labelText: 'Senha'),
                  obscureText: true, // Esconde o texto da senha
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor, digite sua senha.';
                    }
                    if (value.length < 6) {
                      return 'A senha deve ter no mínimo 6 caracteres.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // --- Botão de Registrar ---
                if (_isLoading)
                  const Center(child: CircularProgressIndicator())
                else
                  ElevatedButton(
                    onPressed: _register,
                    child: const Text('Cadastrar'),
                  ),

                // --- Exibição de Mensagem de Erro ---
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}