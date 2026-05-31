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
        total: double.tryParse(json['total'].toString()) ?? 0.0,
        count: int.tryParse(json['count'].toString()) ?? 0,
        // date: json['month'] != null ? DateTime.parse(json['month']) : null,
      );
    }
}





