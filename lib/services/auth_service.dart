import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bill_splitter_app/models/user.dart' as app_user;

/// Serviço de autenticação que agora inclui métodos para
/// atualizar senha e excluir a conta.
class AuthService {
  // Instâncias dos serviços do Firebase
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Retorna o usuário atual do Firebase.
  User? get currentUser => _auth.currentUser;

  /// Retorna um Stream que notifica mudanças no estado de autenticação (login/logout).
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Tenta fazer login com e-mail e senha.
  Future<String?> login({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      // Retorna null se o login for bem-sucedido.
      return null;
    } on FirebaseAuthException catch (e) {
      // Retorna uma mensagem de erro amigável.
      return _mapAuthError(e.code);
    }
  }

  /// Tenta registrar um novo usuário.
  Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      // 1. Cria o usuário no Firebase Authentication.
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // 2. Cria um objeto User com os detalhes adicionais (nome).
      app_user.User newUser = app_user.User(
        id: userCredential.user!.uid, // Pega o ID único do Firebase Auth
        name: name,
        email: email,
      );

      // 3. Salva esse objeto User na coleção 'users' do Firestore.
      await _db.collection('users').doc(newUser.id).set(newUser.toMap());

      return null;
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e.code);
    }
  }

  /// Faz logout do usuário.
  Future<void> logout() async {
    await _auth.signOut();
  }

  /// Retorna um `AuthCredential` se for bem-sucedido, ou uma `String` de erro.
  Future<dynamic> _reauthenticate(String password) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) {
        return 'Nenhum usuário logado.';
      }
      // Cria a credencial de e-mail/senha.
      AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      // Tenta reautenticar o usuário.
      await user.reauthenticateWithCredential(credential);
      return credential;
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e.code);
    }
  }

  /// 2.0 Atualiza a senha do usuário.
  Future<String?> updatePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    // 1 Reautentica o usuário com a senha antiga.
    final authResult = await _reauthenticate(oldPassword);
    
    // Se a reautenticação falhar, mensagem de erro.
    if (authResult is String) {
      return authResult;
    }

    // 2. Se a reautenticação for bem-sucedida, atualiza a senha.
    try {
      await _auth.currentUser?.updatePassword(newPassword);
      return null; // Sucesso
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e.code); // Erro ao atualizar
    }
  }

  /// 2.1 Exclui a conta do usuário #Problema com exclusão de usuario com dividas#.
  Future<String?> deleteAccount({required String password}) async {
    // 1. Reautentica o usuário com a senha.
    final authResult = await _reauthenticate(password);
    
    if (authResult is String) {
      return authResult;
    }
    
    // 2. Se a reautenticação for bem-sucedida, exclui a conta.
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return "Usuário não encontrado.";
      
      // Exclui a conta do Firebase Authentication.
      await _auth.currentUser?.delete();
      
      // Exclui os dados do usuário do Firestore.
      await _db.collection('users').doc(userId).delete();
      
      // ####Entender sobre o Cloud Functions pra excluir as dividas dos usuarios quando excluir conta.#####

      return null; // Sucesso
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e.code);
    }
  }

  /// Tradução dos erros.
  String _mapAuthError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'O formato do e-mail é inválido.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-mail ou senha incorretos.';
      case 'email-already-in-use':
        return 'Este e-mail já está em uso.';
      case 'weak-password':
        return 'A senha é muito fraca.';
      case 'requires-recent-login':
        return 'Esta operação é sensível e requer login recente. Por favor, faça login novamente.';
      default:
        return 'Ocorreu um erro. Tente novamente.';
    }
  }
}