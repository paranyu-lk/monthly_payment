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

รอบ 3 เปิดจัดการหมวดหมู่ได้จากปุ่มรูปหมวดหมู่ในหน้าสรุป เพิ่มหมวดใหญ่ แล้วใช้เมนูของหมวดเพื่อเพิ่มหมวดย่อย แก้ชื่อ หรือลบหมวดที่ไม่ถูกอ้างอิง ข้อมูลบันทึกใน SQLite จริง หน้าสรุปการเงินและฟอร์มรายรับ/ภาระจะเชื่อมในรอบของแต่ละ feature ดูสถานะจริงใน test matrix

## Verification

คำสั่งหลักที่ใช้ร่วมกับ CI ตรวจ SDK version, format, analyzer, schema/snapshot consistency, unit/widget/repository tests ทั้งหมด และ coverage:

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

## Database development

[Schema](lib/core/data/schema.drift) รุ่น 1 มีหมวด ต้นแบบ/รุ่นที่มีผล รายการภาระและรายรับรายเดือน เก็บ payment actual/date ในรายการภาระเดียวกัน [Repository interfaces](lib/core/domain/financial_records.dart) ไม่อ้างอิง Drift; [providers](lib/core/data/database_providers.dart) ใช้ฐานข้อมูลร่วมและปิด connection เมื่อ scope ถูก dispose

ฐานข้อมูลจริงชื่อ `monthly_payment.sqlite` อยู่ใน application support directory ของเครื่อง ไม่อยู่ใน Git Tests ใช้ in-memory SQLite หรือ directory ชั่วคราวแยกกัน Native integration ใช้ test directory แยกจากข้อมูลแอป

สร้างโค้ดหลังแก้ schema:

```sh
dart run build_runner build
```

เมื่อเปลี่ยน schema ที่เคยส่งมอบแล้ว ให้เพิ่ม `schemaVersion`, เขียน migration ที่รักษาข้อมูลเดิม และสร้าง snapshot รุ่นใหม่ด้วย:

```sh
dart run drift_dev make-migrations
dart run drift_dev schema generate --data-classes --companions drift_schemas/app test/drift/generated
dart format lib test tool integration_test
dart run tool/verify.dart
```

Commit source schema, generated Dart, snapshots และ test helpers ไปพร้อมกัน ห้ามแก้ generated files ด้วยมือหรือเขียนทับ snapshot รุ่นเก่าที่ส่งมอบแล้ว `tool/check_schema.dart` export schema/helpers ไป temp เพื่อเปรียบเทียบโดยไม่แก้ไฟล์เหล่านี้ ส่วน schema tests ตรวจ runtime database ที่สร้างจาก generated Dart ให้ตรง snapshot ด้วย

รุ่น 1 เป็นฐานข้อมูลรุ่นแรก จึงตรวจ fresh schema, เปิด snapshot เดิม และปิด/เปิดไฟล์ซ้ำ; ยังไม่มี migration ข้ามรุ่นให้กล่าวว่าผ่าน หากพบ schema ที่ไม่รองรับ แอปปฏิเสธการเปิดโดยไม่ recreate หรือล้างข้อมูล

Repository `save` ใช้ id ว่างสำหรับ insert; id ที่ระบุต้องมีอยู่แล้วและเป็นการแทน snapshot ทั้งรายการ รวมการล้าง optional fields ที่ส่งเป็น null ไม่ใช่ partial patch Monthly queries คืน cancellation rows ด้วยเพื่อให้ engine แยก tombstones ออกจากภาระก่อนคำนวณ Scoped edits, generation, payment confirmation และการกรองสรุปเป็นงานรอบถัดไป

## Categories

- [Category service](lib/features/categories/application/category_service.dart) ตรวจชื่อและ parent ก่อนเขียนด้วย unit of work การเปลี่ยนชื่อคง ID และความเป็นเจ้าของหมวดเดิมไว้
- การลบหมวดตรวจ children, template versions และ expense snapshots ใน transaction แล้วคืน `CategoryInUse` เมื่อมีอ้างอิง FK ของ SQLite ยังคงป้องกันการลบผ่าน SQL โดยตรงด้วย ไม่มีการลบข้อมูลการเงินตามหมวด
- แบบฟอร์มเก็บ input เมื่อบันทึกล้มเหลว ป้องกัน submit ซ้ำระหว่างรอ และตรวจข้อความล่าสุดก่อนอนุญาตให้ย้อนกลับจากการแก้ที่ยังไม่บันทึก
- มี progress ระหว่าง save/delete และแสดงผลของคำสั่งล่าสุดแทนข้อความเก่าในคิว เพื่อให้เหตุผลที่บันทึกหรือลบไม่ได้แสดงทันที
- [CategoryPicker](lib/features/categories/presentation/category_picker.dart) เป็น controlled form fields รับ `CategorySelection` และ `onChanged` หมวดใหญ่บังคับ หมวดย่อยไม่บังคับ เปลี่ยนหมวดใหญ่แล้วล้างหมวดย่อยเดิม และตรวจ stale/ข้าม parent selections ได้ ตัว component จะเชื่อมในฟอร์มภาระรอบ 7
- Category stream มี loading/error/retry states และแสดงชื่อที่อัปเดตจากฐานข้อมูล ไม่สร้างหมวดตัวอย่างอัตโนมัติ ชื่อซ้ำได้ตามขอบเขต PRD และไม่มีการย้ายหมวดย่อยไปหมวดใหญ่อื่นใน MVP
