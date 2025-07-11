class Company {
  String? id;
  String? name;
  String? address;
  String? ninea;

  Company({this.id, this.name, this.address, this.ninea});

  factory Company.fromJson(Map<String, dynamic> json) {
    return Company(
      id: json['id'],
      name: json['name'],
      address: json['address'],
      ninea: json['ninea'],
    );
  }
}
