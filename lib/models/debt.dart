import 'package:cloud_firestore/cloud_firestore.dart';

/// Modelo de Despesa.
/// Também inclui 'toMap' e 'fromMap' para o Firestore.
class Expense {
  final String id;
  final String description;
  final double amount;
  final String paidById;
  final DateTime date;
  final String category;

  Expense({
    required this.id,
    required this.description,
    required this.amount,
    required this.paidById,
    required this.date,
    required this.category,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'description': description,
      'amount': amount,
      'paidById': paidById,
      // Salva a data como um Timestamp do Firestore.
      'date': Timestamp.fromDate(date),
      'category': category,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] ?? '',
      description: map['description'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      paidById: map['paidById'] ?? '',
      // Lê a data como um Timestamp do Firestore e converte para DateTime.
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      category: map['category'] ?? '',
    );
  }
}

/// Modelo de Dívida.
/// Contém a lógica de cálculo (que não muda).
class Debt {
  final String id;
  final String userId1;
  final String userName1;
  final String userId2;
  final String userName2;
  // A lista de despesas agora é opcional, pois será carregada de uma sub-coleção.
  List<Expense> expenses;

  // Lista de participantes para facilitar a consulta no Firestore.
  final List<String> participants;

  // --- NOVOS CAMPOS PARA O RESUMO ---
  // Armazena a mensagem de resumo (ex: "Fulano deve X para Ciclano")
  final String summaryMessage;
  // Armazena o valor do resumo para estilização (0.0 se estiverem quites)
  final double summaryAmount;

  Debt({
    required this.id,
    required this.userId1,
    required this.userName1,
    required this.userId2,
    required this.userName2,
    required this.participants,
    this.expenses = const [], // Inicia como lista vazia
    // Inicia os campos de resumo com valores padrão.
    this.summaryMessage = 'Vocês estão quites!',
    this.summaryAmount = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId1': userId1,
      'userName1': userName1,
      'userId2': userId2,
      'userName2': userName2,
      'participants': participants,
      // Salva os campos de resumo no Firestore
      'summaryMessage': summaryMessage,
      'summaryAmount': summaryAmount,
    };
    // Nota: As despesas não são salvas aqui,
    // elas são salvas em uma sub-coleção separada.
  }

  factory Debt.fromMap(Map<String, dynamic> map) {
    return Debt(
      id: map['id'] ?? '',
      userId1: map['userId1'] ?? '',
      userName1: map['userName1'] ?? '',
      userId2: map['userId2'] ?? '',
      userName2: map['userName2'] ?? '',
      // Converte a lista de participantes do Firestore
      participants: List<String>.from(map['participants'] ?? []),
      // Carrega os campos de resumo do Firestore
      summaryMessage: map['summaryMessage'] ?? 'Vocês estão quites!',
      summaryAmount: (map['summaryAmount'] as num?)?.toDouble() ?? 0.0,
    );
  }

  /// Lógica de cálculo.
  Map<String, dynamic> calculateTotals() {
    double totalUser1 = 0;
    double totalUser2 = 0;

    for (var expense in expenses) {
      if (expense.paidById == userId1) {
        totalUser1 += expense.amount;
      } else if (expense.paidById == userId2) {
        totalUser2 += expense.amount;
      }
    }

    double difference = (totalUser1 - totalUser2).abs();
    double amountToPay = difference / 2;
    String whoOwesMessage;

    if (totalUser1 > totalUser2) {
      whoOwesMessage = '$userName2 deve R\$ ${amountToPay.toStringAsFixed(2)} para $userName1';
    } else if (totalUser2 > totalUser1) {
      whoOwesMessage = '$userName1 deve R\$ ${amountToPay.toStringAsFixed(2)} para $userName2';
    } else {
      whoOwesMessage = 'Vocês estão quites!';
    }

    return {
      'totalUser1': totalUser1,
      'totalUser2': totalUser2,
      'amountToPay': amountToPay,
      'whoOwesMessage': whoOwesMessage,
    };
  }
}