/// Exact signed 64-bit satang. User input is non-negative; balances may be negative.
final class Money implements Comparable<Money> {
  const Money.fromSatang(this.satang);

  static const zero = Money.fromSatang(0);
  static final _minimum = -(BigInt.one << 63);
  static final _maximum = (BigInt.one << 63) - BigInt.one;
  static final _input = RegExp(r'^\d+(?:\.\d{1,2})?$');

  final int satang;

  /// Accepts ungrouped decimal text. Empty input is distinct from explicit zero.
  factory Money.parse(String text) {
    final value = text.trim();
    if (!_input.hasMatch(value)) {
      throw FormatException(
        'กรอกจำนวนเงินไม่ติดลบและทศนิยมไม่เกิน 2 ตำแหน่ง',
        text,
      );
    }
    final parts = value.split('.');
    final fraction = parts.length == 1 ? '00' : parts[1].padRight(2, '0');
    final satang =
        BigInt.parse(parts[0]) * BigInt.from(100) + BigInt.parse(fraction);
    if (satang > _maximum) {
      throw FormatException('จำนวนเงินเกินขอบเขตที่รองรับ', text);
    }
    return Money.fromSatang(satang.toInt());
  }

  static Money _checked(BigInt value) {
    if (value < _minimum || value > _maximum) {
      throw RangeError('จำนวนเงินเกินขอบเขตจำนวนเต็ม 64 บิต');
    }
    return Money.fromSatang(value.toInt());
  }

  Money operator +(Money other) =>
      _checked(BigInt.from(satang) + BigInt.from(other.satang));

  Money operator -(Money other) =>
      _checked(BigInt.from(satang) - BigInt.from(other.satang));

  String format() {
    final absolute = BigInt.from(satang).abs();
    final whole = (absolute ~/ BigInt.from(100)).toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    final fraction = (absolute % BigInt.from(100)).toString().padLeft(2, '0');
    return '${satang < 0 ? '−' : ''}$whole.$fraction';
  }

  @override
  int compareTo(Money other) => satang.compareTo(other.satang);

  @override
  bool operator ==(Object other) => other is Money && satang == other.satang;

  @override
  int get hashCode => satang.hashCode;

  @override
  String toString() => format();
}
