import 'package:bill_splitter_app/models/debt.dart';
import 'package:bill_splitter_app/models/user.dart' as app_user;
import 'package:bill_splitter_app/screens/analytics_screen.dart';
import 'package:bill_splitter_app/services/auth_service.dart';
import 'package:bill_splitter_app/services/data_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DebtDetailScreen extends StatefulWidget {
  // ... (código existente)
  final String debtId;
  final DataService dataService;
  final AuthService authService;

  const DebtDetailScreen({
    super.key,
    required this.debtId,
    required this.dataService,
    required this.authService,
  });

  @override
  State<DebtDetailScreen> createState() => _DebtDetailScreenState();
}

class _DebtDetailScreenState extends State<DebtDetailScreen> {
  // ... (código existente)
  late Future<Debt?> _debtFuture;
  late Stream<List<Expense>> _expensesStream;
  app_user.User? _currentUserModel;
  Debt? _currentDebt; 

  @override
  void initState() {
    // ... (código existente)
    super.initState();
    _debtFuture = widget.dataService.getDebtById(widget.debtId);
    _expensesStream = widget.dataService.getExpenses(widget.debtId);
    _loadCurrentUserModel();
  }

  Future<void> _loadCurrentUserModel() async {
    // ... (código existente)
     final email = widget.authService.currentUser?.email;
    if (email != null) {
      _currentUserModel = await widget.dataService.getUserByEmail(email);
    }
  }

  Future<void> _showDeleteDebtConfirmationDialog() async {
    // ... (código existente)
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Excluir Dívida'),
          content: const Text('Tem certeza de que deseja excluir permanentemente esta dívida e todas as suas despesas?'),
          actions: [
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () => Navigator.pop(dialogContext),
            ),
            TextButton(
              child: const Text('Excluir', style: TextStyle(color: Colors.red)),
              onPressed: () async {
                await widget.dataService.deleteDebt(widget.debtId);
                
                navigator.pop(); // Fecha o diálogo
                if (navigator.canPop()) {
                   navigator.pop(); // Fecha a tela de detalhes
                }
                
                messenger.showSnackBar(const SnackBar(content: Text('Dívida excluída com sucesso.')));
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAddExpenseDialog() async {
    // ... (código existente)
    if (_currentDebt == null) return; 

    final descriptionController = TextEditingController();
    final amountController = TextEditingController();
    final categoryController = TextEditingController();
    String? paidById = widget.authService.currentUser?.uid;

    final categoriesStream = widget.dataService.getCategories();
    final messenger = ScaffoldMessenger.of(context);
    final dialogContext = context;

    await showDialog(
      context: dialogContext,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Adicionar Despesa'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: descriptionController, decoration: const InputDecoration(labelText: 'Descrição')),
                    TextField(controller: amountController, decoration: const InputDecoration(labelText: 'Valor'), keyboardType: TextInputType.number),
                    StreamBuilder<List<String>>(
                      stream: categoriesStream,
                      builder: (context, snapshot) {
                        final availableCategories = snapshot.data ?? [];
                        return Autocomplete<String>(
                          optionsBuilder: (textEditingValue) => textEditingValue.text == '' ? const Iterable.empty() : availableCategories.where((c) => c.toLowerCase().contains(textEditingValue.text.toLowerCase())),
                          onSelected: (selection) => categoryController.text = selection,
                          fieldViewBuilder: (context, controller, focusNode, onSubmit) {
                            return TextField(controller: controller, focusNode: focusNode, decoration: const InputDecoration(labelText: 'Categoria'), onChanged: (value) => categoryController.text = value);
                          },
                        );
                      }
                    ),
                    const SizedBox(height: 16),
                    const Text('Quem pagou?'),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Radio<String>(value: _currentDebt!.userId1, groupValue: paidById, onChanged: (v) => setDialogState(() => paidById = v)),
                        Text(_currentDebt!.userName1, overflow: TextOverflow.ellipsis),
                        Radio<String>(value: _currentDebt!.userId2, groupValue: paidById, onChanged: (v) => setDialogState(() => paidById = v)),
                        Text(_currentDebt!.userName2, overflow: TextOverflow.ellipsis),
                      ],
                    )
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
                ElevatedButton(
                  onPressed: () async {
                    final navigator = Navigator.of(dialogContext);

                    final amount = double.tryParse(amountController.text);
                    if (amount == null || amount <= 0 || descriptionController.text.trim().isEmpty || categoryController.text.trim().isEmpty || paidById == null) {
                       messenger.showSnackBar(const SnackBar(content: Text('Por favor, preencha todos os campos corretamente.'), backgroundColor: Colors.red));
                       return;
                    }
                    
                    String expenseId = FirebaseFirestore.instance.collection('tmp').doc().id;
                    
                    final newExpense = Expense(
                      id: expenseId,
                      description: descriptionController.text.trim(),
                      amount: amount,
                      // Aqui usamos paidById! porque já verificamos que não é nulo.
                      paidById: paidById!, 
                      date: DateTime.now(),
                      category: categoryController.text.trim(),
                    );
                    
                    await widget.dataService.addExpenseToDebt(_currentDebt!.id, newExpense);
                    await widget.dataService.addCategory(newExpense.category);

                    navigator.pop();
                  },
                  child: const Text('Salvar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Debt?>(
      future: _debtFuture, 
      builder: (context, snapshot) {
        // ... (estados de carregamento e erro - sem alterações) ...
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
          return Scaffold(appBar: AppBar(), body: const Center(child: Text('Erro ao carregar a dívida.')));
        }
        
        _currentDebt = snapshot.data!;
        final friendName = widget.authService.currentUser!.uid == _currentDebt!.userId1
            ? _currentDebt!.userName2
            : _currentDebt!.userName1;

        return Scaffold(
          appBar: AppBar(
            title: Text('Dívida com $friendName'),
            actions: [
              // ... (botões de análise e exclusão - sem alterações) ...
               IconButton(
                icon: const Icon(Icons.analytics_outlined),
                onPressed: () {
                  if (_currentDebt != null && _currentUserModel != null) {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => AnalyticsScreen(debt: _currentDebt!, currentUser: _currentUserModel!)));
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete_forever_outlined),
                onPressed: _showDeleteDebtConfirmationDialog
              ),
            ],
          ),
          body: Column(
            children: [
              StreamBuilder<List<Expense>>(
                stream: _expensesStream,
                builder: (context, expenseSnapshot) {
                  _currentDebt!.expenses = expenseSnapshot.data ?? [];
                  final totals = _currentDebt!.calculateTotals();
                  
                  return Card(
                    margin: const EdgeInsets.all(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Text(
                            totals['whoOwesMessage'],
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.primary),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          
                          // --- CORREÇÃO DO OVERFLOW DE TEXTO ---
                          // A 'Row' foi envolvida por um 'DefaultTextStyle' para
                          // que os 'Flexible' funcionem corretamente.
                          DefaultTextStyle(
                            style: Theme.of(context).textTheme.bodyMedium!,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Usamos 'Flexible' para que o texto possa quebrar a linha
                                // ou ser reduzido se não couber.
                                Flexible(
                                  child: Text('${_currentDebt!.userName1} gastou: R\$ ${totals['totalUser1'].toStringAsFixed(2)}'),
                                ),
                                const SizedBox(width: 16), // Espaçamento
                                Flexible(
                                  child: Text('${_currentDebt!.userName2} gastou: R\$ ${totals['totalUser2'].toStringAsFixed(2)}'),
                                ),
                              ],
                            ),
                          ),
                          // --- FIM DA CORREÇÃO ---
                        ],
                      ),
                    ),
                  );
                }
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text('Despesas', style: Theme.of(context).textTheme.titleMedium),
              ),

              Expanded(
                child: StreamBuilder<List<Expense>>(
                  stream: _expensesStream,
                  builder: (context, snapshot) {
                    // ... (estados de carregamento, erro e vazio - sem alterações) ...
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final expenses = snapshot.data ?? [];
                    if (expenses.isEmpty) {
                      return const Center(child: Text('Nenhuma despesa adicionada.'));
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: expenses.length,
                      itemBuilder: (context, index) {
                        // ... (código do Card de despesa - sem alterações) ...
                        final expense = expenses[index];
                        final paidByName = expense.paidById == _currentDebt!.userId1 ? _currentDebt!.userName1 : _currentDebt!.userName2;
                        
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: Dismissible(
                            key: Key(expense.id),
                            direction: DismissDirection.endToStart,
                            confirmDismiss: (direction) async {
                              return await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Confirmar Exclusão'),
                                  content: Text('Tem certeza de que deseja excluir a despesa "${expense.description}"?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      child: const Text('Excluir', style: TextStyle(color: Colors.red)),
                                    ),
                                  ],
                                ),
                              ) ?? false;
                            },
                            onDismissed: (direction) async {
                              final messenger = ScaffoldMessenger.of(context);
                              await widget.dataService.deleteExpense(_currentDebt!.id, expense.id);
                              
                              if (mounted) {
                                messenger.showSnackBar(SnackBar(content: Text('${expense.description} excluído.')));
                              }
                            },
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            child: ListTile(
                              title: Text(expense.description),
                              subtitle: Text('Pago por $paidByName em ${DateFormat('dd/MM/yy').format(expense.date)} - ${expense.category}'),
                              trailing: Text('R\$ ${expense.amount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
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
            onPressed: _showAddExpenseDialog,
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}