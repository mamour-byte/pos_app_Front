class Company {
  String? id;
  String? name;
  String? address;
  String? phone;
  String? ninea;

  Company({this.id, this.name, this.address,this.phone, this.ninea});

  factory Company.fromJson(Map<String, dynamic> json) {
    return Company(
      id: json['id'],
      name: json['name'],
      address: json['address'],
      phone: json['phone'],
      ninea: json['ninea'],
    );
  }
}
