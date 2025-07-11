import 'company.dart';

class User {
  String? id;
  String? name;
  String? email;
  String? image;
  String? token;
  Company? company;

  User({
    this.id,
    this.name,
    this.email,
    this.image,
    this.token,
    this.company,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['user']['id'],
      name: json['user']['name'],
      email: json['user']['email'],
      token: json['access_token'] ?? json['token'],
      company: json['user']['company'] != null
          ? Company.fromJson(json['user']['company'])
          : null,
    );
  }

  factory User.fromJsonWithoutToken(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      company: json['company'] != null ? Company.fromJson(json['company']) : null,
    );
  }

}
