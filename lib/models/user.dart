import 'company.dart';

class User {
  String? id;
  String? name;
  String? email;
  String? image;
  String? phone;
  String? token;
  String? role;
  String? companyId;
  String? branchId;
  Company? company;
  List<String> permissions;

  User({
    this.id,
    this.name,
    this.email,
    this.image,
    this.phone,
    this.token,
    this.role,
    this.companyId,
    this.branchId,
    this.company,
    this.permissions = const [],
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['user']['id'],
      name: json['user']['name'],
      email: json['user']['email'],
      image: json['user']['image'],
      phone: json['user']['phone'],
      token: json['access_token'] ?? json['token'],
      role: json['user']['role'],
      companyId: json['user']['companyId'],
      branchId: json['user']['branchId'],
      company: json['user']['company'] != null
          ? Company.fromJson(json['user']['company'])
          : null,
      permissions: [],
    );
  }

  factory User.fromJsonWithoutToken(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      image: json['image'],
      phone: json['phone'],
      role: json['role'],
      companyId: json['companyId'],
      branchId: json['branchId'],
      company: json['company'] != null
          ? Company.fromJson(json['company'])
          : null,
      permissions: [],
    );
  }

  User copyWith({
    String? id,
    String? name,
    String? email,
    String? image,
    String? phone,
    String? token,
    String? role,
    String? companyId,
    String? branchId,
    Company? company,
    List<String>? permissions,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      image: image ?? this.image,
      phone: phone ?? this.phone,
      token: token ?? this.token,
      role: role ?? this.role,
      companyId: companyId ?? this.companyId,
      branchId: branchId ?? this.branchId,
      company: company ?? this.company,
      permissions: permissions ?? this.permissions,
    );
  }

  bool hasPermission(String permission) {
    // Les admins ont toutes les permissions
    if (role == 'admin') return true;
    return permissions.contains(permission);
  }

  bool hasAnyPermission(List<String> requiredPermissions) {
    if (role == 'admin') return true;
    return requiredPermissions.any(
      (permission) => permissions.contains(permission),
    );
  }

  bool hasAllPermissions(List<String> requiredPermissions) {
    if (role == 'admin') return true;
    return requiredPermissions.every(
      (permission) => permissions.contains(permission),
    );
  }
}
