import 'package:bill_splitter_app/models/debt.dart';
import 'package:bill_splitter_app/screens/debt_detail_screen.dart';
// Importa a nova tela de Perfil
import 'package:bill_splitter_app/screens/profile_screen.dart'; 
import 'package:bill_splitter_app/services/auth_service.dart';
import 'package:bill_splitter_app/services/data_service.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  // ... (código existente)
  final AuthService authService;
  final DataService dataService;

  const HomeScreen({
    super.key,
    required this.authService,
    required this.dataService,
  });
  
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Stream<List<Debt>>? _debtsStream;

  @override
  void initState() {
    super.initState();
    final userId = widget.authService.currentUser?.uid;
    if (userId != null) {
      _debtsStream = widget.dataService.getDebtsForUser(userId);
    }
  }

  Future<void> _showCreateDebtDialog() async {
    // ... (código existente sem alterações) ...
     final emailController = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Criar Nova Dívida'),
          content: TextField(
            controller: emailController,
            decoration: const InputDecoration(labelText: 'E-mail do amigo'),
            keyboardType: TextInputType.emailAddress,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final navigator = Navigator.of(dialogContext);
                final friendEmail = emailController.text.trim();
                final currentUser = widget.authService.currentUser;

                if (friendEmail.isEmpty || currentUser == null) return;
                
                if (friendEmail == currentUser.email) {
                  messenger.showSnackBar(const SnackBar(content: Text('Você não pode criar uma dívida com você mesmo.')));
                  return;
                }
                final friend = await widget.dataService.getUserByEmail(friendEmail);

                if (friend != null) {
                  final appCurrentUser = await widget.dataService.getUserByEmail(currentUser.email!);

                  if (appCurrentUser != null) {
                    await widget.dataService.createDebt(appCurrentUser, friend);
                    navigator.pop();
                  }
                } else {
                  messenger.showSnackBar(const SnackBar(content: Text('Usuário não encontrado com este e-mail.')));
                }
              },
              child: const Text('Criar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Minhas Dívidas'),
        actions: [
          // **NOVO BOTÃO:** Ícone de perfil que leva à tela ProfileScreen
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Meu Perfil',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProfileScreen(
                    authService: widget.authService,
                    dataService: widget.dataService,
                  ),
                ),
              );
            },
          ),
          // Botão de Logout
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: () {
              widget.authService.logout();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Debt>>(
              stream: _debtsStream, 
              builder: (context, snapshot) {
                // ... (estados de carregamento, erro e vazio - sem alterações) ...
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const Center(child: Text('Erro ao carregar as dívidas.'));
                }
                final debts = snapshot.data ?? [];
                if (debts.isEmpty) {
                  return const Center(
                    child: Text(
                      'Você ainda não tem dívidas.\nClique no "+" para começar.',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                // Constrói a lista de dívidas
                return ListView.builder(
                  padding: const EdgeInsets.all(8.0),
                  itemCount: debts.length,
                  itemBuilder: (context, index) {
                    final debt = debts[index];
                    final currentUser = widget.authService.currentUser;
                    
                    final friendName = currentUser!.uid == debt.userId1 ? debt.userName2 : debt.userName1;
                    final friendInitial = friendName.isNotEmpty ? friendName[0].toUpperCase() : '?';
                    final summaryColor = debt.summaryAmount == 0 
                                          ? Colors.green 
                                          : Colors.grey[700];

                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(friendInitial),
                        ),
                        title: Text(friendName),
                        
                        // O resumo (implementado na última etapa) continua igual
                        subtitle: Text(
                          debt.summaryMessage,
                          style: TextStyle(
                            color: summaryColor,
                            fontWeight: debt.summaryAmount == 0 ? FontWeight.bold : FontWeight.normal
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DebtDetailScreen(
                                debtId: debt.id,
                                dataService: widget.dataService,
                                authService: widget.authService,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateDebtDialog,
        tooltip: 'Nova Dívida',
        child: const Icon(Icons.add),
      ),
    );
  }
}