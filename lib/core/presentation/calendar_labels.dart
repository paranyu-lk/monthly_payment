import '../domain/year_month.dart';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String monthLabel(YearMonth month) =>
    '${_months[month.month - 1]} ${month.year}';
