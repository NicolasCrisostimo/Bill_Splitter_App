import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bill_splitter_app/models/debt.dart';
import 'package:bill_splitter_app/models/user.dart' as app_user;

/// Serviço de dados que agora inclui métodos para
/// atualizar o nome do usuário em todos os locais.
class DataService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- Funções de Usuário ---

  Future<app_user.User?> getUserByEmail(String email) async {
    try {
      final querySnapshot = await _db
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) return null;
      return app_user.User.fromMap(querySnapshot.docs.first.data());
    } catch (e) {
      return null;
    }
  }
  
  /// **NOVO MÉTODO:** Atualiza o nome do usuário no seu documento principal.
  Future<void> updateUserName(String userId, String newName) async {
    try {
      await _db.collection('users').doc(userId).update({'name': newName});
    } catch(e) {
      // Tratar erro
    }
  }

  // --- Funções de Dívida (Debt) ---

  Future<void> createDebt(app_user.User currentUser, app_user.User friend) async {
    // ... (código existente sem alterações) ...
    try {
      List<String> participantsIds = [currentUser.id, friend.id]..sort();
      String debtId = participantsIds.join('_');

      Debt newDebt = Debt(
        id: debtId,
        userId1: currentUser.id,
        userName1: currentUser.name,
        userId2: friend.id,
        userName2: friend.name,
        participants: participantsIds,
        summaryMessage: 'Vocês estão quites!',
        summaryAmount: 0.0,
      );

      await _db.collection('debts').doc(debtId).set(newDebt.toMap());
    } catch (e) {
      // Erro
    }
  }

  Stream<List<Debt>> getDebtsForUser(String userId) {
    // ... (código existente sem alterações) ...
     return _db
        .collection('debts')
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Debt.fromMap(doc.data())).toList();
    });
  }

  Future<Debt?> getDebtById(String debtId) async {
    // ... (código existente sem alterações) ...
     try {
      final doc = await _db.collection('debts').doc(debtId).get();
      if (doc.exists) {
        return Debt.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> deleteDebt(String debtId) async {
    // ... (código existente sem alterações) ...
    try {
      final expensesQuery = await _db.collection('debts').doc(debtId).collection('expenses').get();
      WriteBatch batch = _db.batch();
      for (var doc in expensesQuery.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      await _db.collection('debts').doc(debtId).delete();
    } catch (e) {
      // Erro
    }
  }

  /// 2.0 Atualiza o nome do usuário em todas as dívidas em que ele participa.
  Future<void> updateUserNameInAllDebts(String userId, String newName) async {
    try {
      // 1. Encontra todas as dívidas onde o usuário é o 'userId1'
      final query1 = await _db.collection('debts').where('userId1', isEqualTo: userId).get();
      WriteBatch batch = _db.batch();
      for (var doc in query1.docs) {
        // Atualiza o campo 'userName1' e também o resumo
        batch.update(doc.reference, {
          'userName1': newName,
          // Recalcula a mensagem de resumo (isto pode ser otimizado)
          'summaryMessage': doc.data()['summaryMessage'].toString().replaceAll(
                doc.data()['userName1'], newName
              )
        });
      }

      // 2. Encontra todas as dívidas onde o usuário é o 'userId2'
      final query2 = await _db.collection('debts').where('userId2', isEqualTo: userId).get();
      for (var doc in query2.docs) {
        // Atualiza o campo 'userName2' e também o resumo
        batch.update(doc.reference, {
          'userName2': newName,
          'summaryMessage': doc.data()['summaryMessage'].toString().replaceAll(
                doc.data()['userName2'], newName
              )
        });
      }

      // 3. Executa todas as atualizações de uma vez
      await batch.commit();
    } catch (e) {
      // Tratar erro
    }
  }


  //Funções de Despesa

  Future<void> addExpenseToDebt(String debtId, Expense expense) async {
     try {
      await _db
          .collection('debts')
          .doc(debtId)
          .collection('expenses')
          .doc(expense.id)
          .set(expense.toMap());
      
      await _updateDebtSummary(debtId);

    } catch (e) {
      // Erro
    }
  }

  Stream<List<Expense>> getExpenses(String debtId) {
     return _db
        .collection('debts')
        .doc(debtId)
        .collection('expenses')
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Expense.fromMap(doc.data())).toList();
    });
  }

  Future<void> deleteExpense(String debtId, String expenseId) async {
     try {
      await _db
          .collection('debts')
          .doc(debtId)
          .collection('expenses')
          .doc(expenseId)
          .delete();
      
      await _updateDebtSummary(debtId);

    } catch (e) {
      // Erro
    }
  }

  // --- Funções de Categoria ---

  Future<void> addCategory(String category) async {
    // ... (código existente sem alterações) ...
    await _db.collection('categories').doc(category.toLowerCase()).set({'name': category});
  }

  Stream<List<String>> getCategories() {
    // ... (código existente sem alterações) ...
     return _db.collection('categories').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => doc.data()['name'] as String).toList();
    });
  }

  // --- FUNÇÃO HELPER ---

  Future<void> _updateDebtSummary(String debtId) async {
    // ... (código existente sem alterações) ...
    try {
      final debtDoc = await _db.collection('debts').doc(debtId).get();
      if (!debtDoc.exists) return; 
      
      final debt = Debt.fromMap(debtDoc.data()!);

      final expensesQuery = await _db.collection('debts').doc(debtId).collection('expenses').get();
      final expenses = expensesQuery.docs.map((doc) => Expense.fromMap(doc.data())).toList();

      double totalUser1 = 0;
      double totalUser2 = 0;

      for (var expense in expenses) {
        if (expense.paidById == debt.userId1) {
          totalUser1 += expense.amount;
        } else if (expense.paidById == debt.userId2) {
          totalUser2 += expense.amount;
        }
      }

      double difference = (totalUser1 - totalUser2).abs();
      double amountToPay = difference / 2;
      String whoOwesMessage;

      if (totalUser1 > totalUser2) {
        whoOwesMessage = '${debt.userName2} deve R\$ ${amountToPay.toStringAsFixed(2)} para ${debt.userName1}';
      } else if (totalUser2 > totalUser1) {
        whoOwesMessage = '${debt.userName1} deve R\$ ${amountToPay.toStringAsFixed(2)} para ${debt.userName2}';
      } else {
        whoOwesMessage = 'Vocês estão quites!';
      }

      await _db.collection('debts').doc(debtId).update({
        'summaryMessage': whoOwesMessage,
        'summaryAmount': amountToPay,
      });

    } catch(e) {
      // Erro
    }
  }
}