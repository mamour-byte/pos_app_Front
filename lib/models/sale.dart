class Sale {
  final String id;
  final DateTime date;
  final double total;

  Sale({required this.id, required this.date, required this.total});

  factory Sale.fromJson(Map<String, dynamic> json) {
    return Sale(
      id: json['id'],
      date: DateTime.parse(json['createdAt']),
      total: (json['total'] as num).toDouble(),
    );
  }
}
