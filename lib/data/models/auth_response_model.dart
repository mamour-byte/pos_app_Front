import '../../domain/entities/user.dart';

class UserModel {
  final String userId;
  final String name;
  final String email;
  final String role;
  final String companyId;
  final String? branchId;
  final String? phoneNumber;
  final String? avatar;

  const UserModel({
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
    required this.companyId,
    this.branchId,
    this.phoneNumber,
    this.avatar,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    userId: (json['userId'] ?? json['id'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
    email: (json['email'] ?? '').toString(),
    role: (json['role'] ?? '').toString(),
    companyId: (json['companyId'] ?? json['company_id'] ?? '').toString(),
    branchId: json['branchId']?.toString() ?? json['branch_id']?.toString(),
    phoneNumber:
        json['phoneNumber']?.toString() ?? json['phone_number']?.toString(),
    avatar: json['avatar']?.toString(),
  );

  User toEntity() => User(
    id: userId,
    name: name,
    email: email,
    role: _parseRole(role),
    companyId: companyId,
    branchId: branchId,
    phoneNumber: phoneNumber,
    avatar: avatar,
  );

  static UserRole _parseRole(String role) {
    switch (role) {
      case 'admin':
        return UserRole.admin;
      case 'manager':
        return UserRole.manager;
      default:
        return UserRole.cashier;
    }
  }
}

class AuthResponseModel {
  final String accessToken;
  final String refreshToken;
  final UserModel user;

  const AuthResponseModel({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    final userData = json['user'] != null
        ? json['user'] as Map<String, dynamic>
        : json;
    return AuthResponseModel(
      accessToken:
          (json['accessToken'] ?? json['access_token'] ?? json['token'] ?? '')
              .toString(),
      refreshToken: (json['refreshToken'] ?? json['refresh_token'] ?? '')
          .toString(),
      user: UserModel.fromJson(userData),
    );
  }
}
