class SalesData {
  final double total;
  final int count;
  final DateTime? date;

  SalesData({
    required this.total,
    required this.count,
    this.date, required,
  });

  factory SalesData.fromJson(Map<String, dynamic> json) {
    return SalesData(
      total: (json['total'] ?? 0).toDouble(),
      count: json['count'] ?? 0,
      date: json['month'] != null ? DateTime.parse(json['month']) : null,
    );
  }
}