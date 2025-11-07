import 'package:bill_splitter_app/models/user.dart' as app_user;
import 'package:bill_splitter_app/services/auth_service.dart';
import 'package:bill_splitter_app/services/data_service.dart';
import 'package:bill_splitter_app/services/theme_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Importa o Provider para aceder ao ThemeService

/// A tela de Perfil permite ao usuário gerir os seus dados.
/// É um StatefulWidget para gerir os formulários e estados de carregamento.
class ProfileScreen extends StatefulWidget {
  final AuthService authService;
  final DataService dataService;

  const ProfileScreen({
    super.key,
    required this.authService,
    required this.dataService,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Chaves para validar os formulários
  final _nameFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  // Controladores para os campos de texto
  late TextEditingController _nameController;
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();

  // Variável para armazenar os dados do usuário atual
  app_user.User? _currentUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  /// Carrega os dados do usuário (nome, email) do Firestore.
  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    final email = widget.authService.currentUser?.email;
    if (email != null) {
      _currentUser = await widget.dataService.getUserByEmail(email);
      _nameController = TextEditingController(text: _currentUser?.name);
    }
    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  /// Exibe uma SnackBar (notificação) na parte inferior da tela.
  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  /// Salva o novo nome do usuário.
  Future<void> _updateName() async {
    if (_nameFormKey.currentState?.validate() ?? false) {
      final newName = _nameController.text.trim();
      final userId = _currentUser?.id;
      if (userId == null) return;

      setState(() => _isLoading = true);
      // Chama os serviços para atualizar o nome no Firestore
      await widget.dataService.updateUserName(userId, newName);
      // Atualiza o nome em todas as dívidas onde o usuário participa
      await widget.dataService.updateUserNameInAllDebts(userId, newName);
      
      _showSnackBar('Nome atualizado com sucesso!');
      await _loadUserData(); // Recarrega os dados
    }
  }

  /// Altera a senha do usuário.
  Future<void> _updatePassword() async {
    if (_passwordFormKey.currentState?.validate() ?? false) {
      final oldPassword = _oldPasswordController.text;
      final newPassword = _newPasswordController.text;

      setState(() => _isLoading = true);
      
      // Chama o serviço de autenticação para alterar a senha
      final error = await widget.authService.updatePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
      
      setState(() => _isLoading = false);
      
      if (error == null) {
        _showSnackBar('Senha alterada com sucesso!');
        _oldPasswordController.clear();
        _newPasswordController.clear();
      } else {
        _showSnackBar(error, isError: true);
      }
    }
  }

  /// Exclui a conta do usuário.
  Future<void> _deleteAccount() async {
    // Pede a senha antiga para confirmar a exclusão
    final password = await _showPasswordConfirmationDialog();
    if (password == null || password.isEmpty) return; // Usuário cancelou

    setState(() => _isLoading = true);
    
    // Chama o serviço para excluir a conta
    final error = await widget.authService.deleteAccount(password: password);
    
    setState(() => _isLoading = false);

    if (error == null) {
      _showSnackBar('Conta excluída com sucesso.');
      // O AuthGate irá detetar o logout e navegar para a tela de Login.
    } else {
      _showSnackBar(error, isError: true);
    }
  }

  /// Mostra um diálogo pedindo a senha do usuário para confirmar uma ação sensível.
  Future<String?> _showPasswordConfirmationDialog() {
    final passwordController = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmação de Segurança'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Para sua segurança, por favor, digite sua senha atual:'),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Senha Atual'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, passwordController.text);
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    // Acede ao ThemeService usando o Provider
    final themeService = Provider.of<ThemeService>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meu Perfil'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- Secção: Alterar Nome ---
                  _buildSectionTitle(context, 'Informações Pessoais'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Form(
                        key: _nameFormKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(labelText: 'Nome'),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'O nome não pode ficar vazio.';
                                }
                                if (RegExp(r'[0-9]').hasMatch(value)) {
                                  return 'O nome não pode conter números.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 8),
                            // Exibe o email (não editável)
                            TextFormField(
                              initialValue: _currentUser?.email ?? '',
                              decoration: const InputDecoration(labelText: 'E-mail'),
                              readOnly: true,
                              enabled: false,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _updateName,
                              child: const Text('Salvar Nome'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // --- Secção: Alterar Senha ---
                  _buildSectionTitle(context, 'Segurança'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Form(
                        key: _passwordFormKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _oldPasswordController,
                              decoration: const InputDecoration(labelText: 'Senha Atual'),
                              obscureText: true,
                              validator: (v) => (v?.isEmpty ?? true) ? 'Campo obrigatório' : null,
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _newPasswordController,
                              decoration: const InputDecoration(labelText: 'Nova Senha'),
                              obscureText: true,
                              validator: (v) {
                                if (v?.isEmpty ?? true) return 'Campo obrigatório';
                                if (v!.length < 6) return 'Mínimo 6 caracteres';
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _updatePassword,
                              child: const Text('Alterar Senha'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // --- Secção: Tema ---
                  _buildSectionTitle(context, 'Aparência'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Escolha o tema do aplicativo:', style: Theme.of(context).textTheme.titleMedium),
                          RadioListTile<ThemeMode>(
                            title: const Text('Claro'),
                            value: ThemeMode.light,
                            groupValue: themeService.themeMode,
                            onChanged: (mode) => themeService.setTheme(mode!),
                          ),
                          RadioListTile<ThemeMode>(
                            title: const Text('Escuro'),
                            value: ThemeMode.dark,
                            groupValue: themeService.themeMode,
                            onChanged: (mode) => themeService.setTheme(mode!),
                          ),
                          RadioListTile<ThemeMode>(
                            title: const Text('Padrão do Sistema'),
                            value: ThemeMode.system,
                            groupValue: themeService.themeMode,
                            onChanged: (mode) => themeService.setTheme(mode!),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // --- Secção: Excluir Conta ---
                  _buildSectionTitle(context, 'Excluir Conta'),
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Excluir sua conta',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onErrorContainer),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Esta ação é permanente e não pode ser desfeita. Todas as suas dívidas e dados serão perdidos.',
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.onErrorContainer),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _deleteAccount,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).colorScheme.error,
                              foregroundColor: Theme.of(context).colorScheme.onError,
                            ),
                            child: const Text('Excluir Minha Conta'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// Widget helper para criar os títulos das secções
  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24.0, bottom: 8.0, left: 4.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}