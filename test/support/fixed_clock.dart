import 'package:monthly_payment/core/domain/clock.dart';
import 'package:monthly_payment/core/domain/local_date.dart';

final class FixedClock implements Clock {
  FixedClock(this.date);

  final LocalDate date;

  @override
  LocalDate today() => date;
}
