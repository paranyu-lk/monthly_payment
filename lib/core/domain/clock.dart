import 'local_date.dart';

abstract interface class Clock {
  LocalDate today();
}

final class SystemClock implements Clock {
  const SystemClock({this.now = DateTime.now});

  final DateTime Function() now;

  @override
  LocalDate today() => LocalDate.fromDateTime(now().toLocal());
}
