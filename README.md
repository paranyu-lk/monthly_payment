# monthly_payment

แอปวางแผนภาระจ่ายรายเดือน ภาษาไทย/เงินบาท สำหรับ Android และ iOS เก็บข้อมูลในเครื่องและใช้ออฟไลน์ตามขอบเขต MVP

## Product requirements

ข้อกำหนดผลิตภัณฑ์และเกณฑ์ตรวจรับ: [PRD แอปวางแผนภาระจ่ายรายเดือน](docs/PRD.md)

## Implementation and testing

- [แผน implementation และรอบ commit](docs/IMPLEMENTATION_PLAN.md)
- [ตาราง FR/AC และ test ที่ต้องรองรับ](docs/TEST_MATRIX.md)
- [ข้อตกลงการพัฒนาและ quality gates](AGENTS.md)

ทุก feature ส่งพร้อม test ในรอบเดียวกัน โดยผู้ใช้เป็นคน stage, commit และ push เอง ดูสถานะและหลักฐานการตรวจใน test matrix ก่อนเริ่มรอบถัดไป

## Development

ใช้ Flutter **3.47.5 / Dart 3.13.4** ตาม `.fvmrc` ใช้ FVM หรือเพิ่ม Flutter SDK รุ่นนี้ใน PATH แล้วรันจาก root โปรเจกต์:

```sh
flutter pub get --enforce-lockfile
flutter run
```

รอบ 1 มีหน้าเริ่มต้นภาษาไทยพร้อมเดือนปัจจุบันและยอดศูนย์ทั้งห้าช่อง ยังไม่เปิดฟอร์มเพิ่มข้อมูลหรือเชื่อมฐานข้อมูล ดูสถานะ feature จริงใน test matrix

## Verification

คำสั่งหลักที่ใช้ร่วมกับ CI ตรวจ SDK version, format, analyzer, unit/widget tests ทั้งหมด และ coverage:

```sh
dart run tool/verify.dart
```

แก้ format ด้วย `dart format lib test tool integration_test` ก่อนรัน verification หากไม่ใช้ Flutter SDK ใน PATH ตัว verifier จะหา Flutter ข้าง Dart SDK ที่ใช้รัน หรือกำหนด executable ผ่าน `FLUTTER_BIN` ได้

Coverage ต้อง ≥95% สำหรับ domain/application และ ≥85% สำหรับ handwritten production code ใน `lib/` ทั้งหมด ยกเว้นไฟล์ `.g.dart` ที่มี generator header จริงเท่านั้น ไฟล์ที่ไม่มี coverage record หรือไม่มี DA lines ทำให้ gate ตกทันที ไม่ตัดไฟล์ที่ยังไม่ทดสอบออกจากรายงาน ผลอยู่ที่ `coverage/lcov.info` ซึ่งไม่ commit

Build และ integration tests บนอุปกรณ์ที่เปิดแล้ว ใช้ device ID จาก `flutter devices`:

```sh
dart run tool/verify.dart mobile android DEVICE_ID
dart run tool/verify.dart mobile ios SIMULATOR_UDID
```

โหมด mobile เป็น gate เพิ่มเติมหลังคำสั่งหลัก โดย build debug และรันทุก test ใน `integration_test/` ต้องใช้ Android SDK/JDK สำหรับ Android และ macOS/Xcode/iOS Simulator สำหรับ iOS คำสั่ง iOS นี้ตรวจ simulator แบบไม่ลงนาม ไม่ใช่ release/device build

GitHub Actions รัน quality gate ทุก push/PR แล้วจึง build/test บน Android emulator และ iPhone simulator ใช้ Flutter version จาก `.fvmrc` และ lockfile เดียวกับ local ผลบน emulator/simulator ไม่แทนการตรวจ Android จริงตาม PRD

## Core data contracts

- `Money`: signed 64-bit integer satang; input เป็นเลขไม่ติดลบทศนิยมไม่เกินสองตำแหน่ง ไม่มี comma/exponent; trim ช่องว่างรอบค่าและรับศูนย์อย่างชัดเจน ผลต่างอาจติดลบ และ arithmetic overflow ถูกปฏิเสธแทนการวนค่า
- `YearMonth`: ปี ค.ศ.1–9999 เก็บเป็น `YYYY-MM`; การเลื่อนเดือนตรวจขอบเขตและวันประจำ 29–31 clamp ตามเดือนปลายทาง
- `LocalDate`: วันที่ปฏิทินจริง เก็บเป็น `YYYY-MM-DD` โดยไม่แปลง timezone; `SystemClock` อ่านวันนี้ตาม timezone ท้องถิ่นผ่าน dependency ที่ override ใน test ได้
