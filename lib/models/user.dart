/// Modelo de Dados do Usuário.
/// Agora contém métodos 'toMap' e 'fromMap' para serialização no Firestore.
class User {
  final String id; // UID do Firebase Auth
  final String name;
  final String email;

  User({
    required this.id,
    required this.name,
    required this.email,
  });

  /// Converte um objeto User em um Map (JSON) para salvar no Firestore.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
    };
  }

  /// Converte um Map (JSON) do Firestore em um objeto User.
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
    );
  }
}