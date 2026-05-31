import 'saleData.dart';
import 'user.dart';

class DashboardSummary {
  final User user;
  final SalesData today;
  final SalesData monthly;

  const DashboardSummary({
    required this.user,
    required this.today,
    required this.monthly,
  });

  double get dailyAverage {
    if (monthly.count <= 0) return 0;
    return monthly.total / monthly.count;
  }
}
