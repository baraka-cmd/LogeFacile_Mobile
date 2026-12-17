String formatVisitDateTime(DateTime? value) {
  if (value == null) return 'Date à confirmer';
  final date = value.toLocal();
  const weekdays = [
    'lundi',
    'mardi',
    'mercredi',
    'jeudi',
    'vendredi',
    'samedi',
    'dimanche',
  ];
  const months = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];
  final weekday = weekdays[date.weekday - 1];
  final month = months[date.month - 1];
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$weekday ${date.day} $month à $hour:$minute';
}

String formatVisitShortDate(DateTime? value) {
  if (value == null) return 'Date à confirmer';
  final date = value.toLocal();
  const months = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '${date.day} ${months[date.month - 1]} · $hour:$minute';
}

String formatVisitMoney(double? amount, String currency) {
  if (amount == null) return '';
  return '${amount.toStringAsFixed(amount.truncateToDouble() == amount ? 0 : 2)} $currency';
}
