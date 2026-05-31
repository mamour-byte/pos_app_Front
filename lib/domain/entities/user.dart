/// Entité User pure
/// Représente un utilisateur dans le domaine métier
enum UserRole { admin, manager, cashier }

class User {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String companyId;
  final String? branchId;

  const User({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.companyId,
    this.branchId,
  });

  bool get isAdmin   => role == UserRole.admin;
  bool get isManager => role == UserRole.manager;
  bool get isCashier => role == UserRole.cashier;

  User copyWith({
    String? id,
    String? email,
    String? name,
    UserRole? role,
    String? companyId,
    String? branchId,
  }) {
    return User(
      id:        id        ?? this.id,
      email:     email     ?? this.email,
      name:      name      ?? this.name,
      role:      role      ?? this.role,
      companyId: companyId ?? this.companyId,
      branchId:  branchId  ?? this.branchId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is User && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'User(id: $id, email: $email, role: ${role.name})';
}