List<Map<String, dynamic>> createAdminDashboardChartData({
  required List<Map<String, dynamic>> sales,
  required List<Map<String, dynamic>> revenueByMonth,
  required bool isYearly,
}) {
  final source = isYearly
      ? _monthlySalesData(sales.isEmpty ? revenueByMonth : sales)
      : sales;
  final labelInterval = source.length <= 7 ? 1 : (source.length + 6) ~/ 7;

  return source.asMap().entries.map((entry) {
    final item = entry.value;
    final date = item['date']?.toString() ?? item['day']?.toString() ?? '';
    final shouldShowLabel =
        isYearly ||
        entry.key % labelInterval == 0 ||
        entry.key == source.length - 1;
    return <String, dynamic>{
      'label': shouldShowLabel
          ? isYearly
                ? item['label']?.toString() ?? ''
                : date.length >= 10
                ? date.substring(5, 10)
                : date
          : '',
      'value': _salesValue(item),
    };
  }).toList();
}

List<Map<String, dynamic>> _monthlySalesData(
  List<Map<String, dynamic>> sales,
) {
  final totals = List<double>.filled(12, 0);
  for (final item in sales) {
    int? month;
    for (final dateValue in [item['date'], item['day'], item['month']]) {
      month = DateTime.tryParse(dateValue?.toString() ?? '')?.month;
      month ??= _monthNumber(dateValue);
      if (month != null) break;
    }
    if (month != null) totals[month - 1] += _salesValue(item);
  }

  const monthLabels = [
    'Jan',
    'Fév',
    'Mar',
    'Avr',
    'Mai',
    'Juin',
    'Juil',
    'Août',
    'Sep',
    'Oct',
    'Nov',
    'Déc',
  ];
  return List.generate(12, (index) {
    return {'label': monthLabels[index], 'value': totals[index]};
  });
}

int? _monthNumber(dynamic value) {
  if (value is num) {
    final month = value.toInt();
    return month >= 1 && month <= 12 ? month : null;
  }
  if (value is! String) return null;

  final normalized = value.trim().toLowerCase();
  final numericMonth = int.tryParse(normalized);
  if (numericMonth != null) {
    return numericMonth >= 1 && numericMonth <= 12 ? numericMonth : null;
  }

  const monthNames = [
    ['janvier', 'january', 'jan'],
    ['février', 'fevrier', 'february', 'feb'],
    ['mars', 'march', 'mar'],
    ['avril', 'april', 'apr'],
    ['mai', 'may'],
    ['juin', 'june', 'jun'],
    ['juillet', 'july', 'jul'],
    ['août', 'aout', 'august', 'aug'],
    ['septembre', 'september', 'sep'],
    ['octobre', 'october', 'oct'],
    ['novembre', 'november', 'nov'],
    ['décembre', 'decembre', 'december', 'dec'],
  ];
  for (var index = 0; index < monthNames.length; index++) {
    if (monthNames[index].contains(normalized)) return index + 1;
  }
  return null;
}

num _salesValue(Map<String, dynamic> item) {
  final value =
      item['revenue'] ??
      item['amount'] ??
      item['total_revenue'] ??
      item['total'] ??
      item['value'];
  if (value is num) return value;
  if (value is String) return num.tryParse(value.trim()) ?? 0;
  return 0;
}
