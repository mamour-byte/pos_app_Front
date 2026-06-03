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
  final String? phoneNumber;
  final String? avatar;

  const User({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.companyId,
    this.branchId,
    this.phoneNumber,
    this.avatar,
  });

  bool get isAdmin => role == UserRole.admin;
  bool get isManager => role == UserRole.manager;
  bool get isCashier => role == UserRole.cashier;

  User copyWith({
    String? id,
    String? email,
    String? name,
    UserRole? role,
    String? companyId,
    String? branchId,
    String? phoneNumber,
    String? avatar,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      companyId: companyId ?? this.companyId,
      branchId: branchId ?? this.branchId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      avatar: avatar ?? this.avatar,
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
