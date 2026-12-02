> Historical monthly-planner scope, archived from checkpoint `9039096` on 2 December 2026. Superseded by the [single-sheet PRD](../../PRD.md). Test results below describe the old scope only.

# แผน implementation

วันที่: 1 ธันวาคม 2026
ข้อกำหนด: [PRD](PRD.md)
การตรวจรับ: [Test matrix](TEST_MATRIX.md)

## เป้าหมายและสถานะเริ่มต้น

พัฒนา MVP ให้ครบ FR01–FR10 และผ่าน AC01–AC28 ทุก feature ส่งพร้อม test ในรอบเดียวกัน แบ่งส่งมอบทีละรอบ โดยผู้ใช้เป็นคน stage, commit และ push แล้วสั่งเริ่มรอบถัดไป

สถานะเริ่มต้นก่อนพัฒนาเป็น Flutter counter scaffold มี counter smoke test ยังไม่มีระบบธุรกิจหรือ persistence ใช้ Flutter 3.47.5 / Dart 3.13.4 ตาม SDK ที่โปรเจกต์อ้างอิง รอบ 1 pin รุ่นใน `.fvmrc` และใช้ verifier เดียวกันใน local/CI โดยไม่ฝัง absolute path ของ SDK ลงในเครื่องมือที่แชร์

ก่อนรอบ 0 มี README ที่ผู้ใช้แก้ไว้และ PRD ที่ยัง untracked ต้องรักษาเนื้อหาเดิมและรวมในชุดเอกสารที่ผู้ใช้ตรวจเพื่อ commit

## การปรับภาษาหลังรอบ 3 — 2 ธันวาคม 2026

ตามคำขอผู้ใช้ เปลี่ยน PRD และภาษาแอปหลักเป็นอังกฤษ โดยคง THB ทศนิยมสองตำแหน่ง เงินระดับสตางค์ และปี ค.ศ. ใช้ภาษาอังกฤษสำหรับปุ่ม validation, confirmations, accessibility labels และชื่อเดือน แม้อุปกรณ์ใช้ภาษาไทย ข้อมูลชื่อ/หมายเหตุ Unicode ที่ผู้ใช้กรอก รวมถึงภาษาไทย ต้องคงเดิม ไม่เปลี่ยน schema หรือข้อมูลการเงิน

ส่งเป็น commit แยกก่อนรอบ 4 พร้อม regression RG21, อัปเดต unit/widget/native tests, quality gate และ native integration ทั้งสองแพลตฟอร์ม ผู้ใช้ stage/commit/push เอง ขณะส่ง commit ปรับภาษา รอบ 4 ยังไม่เริ่ม หลักฐานรอบเก่าเป็นผลของโค้ดในรอบนั้น ไม่ใช่ผลยืนยันภาษาอังกฤษ

## สถาปัตยกรรมและ interfaces

- ใช้ Drift/SQLite สำหรับข้อมูลในเครื่อง และ Riverpod แบบไม่ใช้ code generation สำหรับ state/DI เลือก dependency รุ่น stable ที่รองรับ SDK นี้และ commit lockfile ใช้ Drift code generation พร้อมเก็บ generated files และ schema snapshots ใน Git
- จัด `lib/core/` สำหรับชนิดข้อมูลและฐานข้อมูลร่วม และ `lib/features/` สำหรับ categories, income, expenses, recurring, summary และ payments แยก domain, application, data และ presentation ตามความจำเป็น UI ไม่เรียก SQL โดยตรง
- `Money` เก็บจำนวนเต็มสตางค์ แปลงจากข้อความที่ตรวจแล้ว แสดงเงินบาทสองตำแหน่ง แยกศูนย์จากค่าที่ไม่ได้กรอก และไม่ใช้ floating point คำนวณเงิน
- `YearMonth` และ `LocalDate` เก็บค่าปฏิทินที่ไม่เลื่อนเมื่อเปลี่ยน timezone; `Clock` ให้วันที่ท้องถิ่นและแทนค่าใน tests ได้ หน้าจอใช้ชื่อเดือนภาษาอังกฤษและปี ค.ศ. ตามตัวอย่าง PRD
- Repository interfaces รองรับหมวด รายรับ ภาระ รายการประจำ และการจ่าย ส่วน application/use cases จัดการ validation, transactions, generation, scoped edits และ impact preview
- Riverpod อ่านสถานะจาก repositories และแสดง loading/error/success อัปเดตหน้าสรุปหลัง transaction สำเร็จ ทดสอบแต่ละ provider ด้วย container ใหม่

## ฐานข้อมูลและกฎธุรกิจ

### ข้อมูลและความคงทน

- เก็บหมวดสองระดับ ต้นแบบรายรับ/ภาระ รุ่นต้นแบบที่มีช่วงเดือน รายการรายเดือน ข้อยกเว้นเฉพาะเดือน และการยกเลิกเฉพาะเดือน
- เก็บ snapshot ของรายการรายเดือนแยกจากต้นแบบ พร้อมระบุ explicit override การยืนยันยอดจริงเป็น override แม้ยังไม่จ่าย
- บังคับ unique ที่ต้นแบบ + เดือน ไม่ใช่รุ่นต้นแบบ + เดือน เพื่อไม่สร้างซ้ำเมื่อเปลี่ยนรุ่น รายการครั้งเดียวมี ID ของตัวเอง
- เก็บ actual amount, payment status และ payment date ให้สัมพันธ์กัน รายการจ่ายแล้วต้องมี actual amount และวันที่จ่าย เมื่อยกเลิกจ่ายคง actual amount และล้างวันที่
- ไม่เก็บยอดสรุปซ้ำกับรายการต้นทาง ใช้ transactions สำหรับการจ่าย การแก้ต้นแบบ และการเปลี่ยนข้อมูลที่เกี่ยวข้อง เปิด foreign-key enforcement และห้าม cascade ลบข้อมูลการเงินผ่านการลบหมวด
- ตั้ง schema version และ snapshots ตั้งแต่ฐานข้อมูลรุ่นแรก ทุก schema change มี migration และตรวจข้อมูลเดิมจากทุกรุ่นที่รองรับ

### การสร้างแผนและแก้ประวัติ

- ใช้ recurrence engine ร่วมสำหรับเงินเดือนและภาระ แยกกฎประเภทเงินได้/ภาระออกจากกฎเดือนและรุ่นที่มีผล
- เติมรายการที่ขาดตั้งแต่เดือนเริ่มจนถึงช่วงที่ต้องใช้งาน รวมเดือนก่อนหน้าที่ไม่เคยเปิด เพื่อให้บิลค้างไม่หาย การเปิดซ้ำหรือเรียกพร้อมกันต้องได้หนึ่งรายการต่อ template/month
- การเปิดดูอนาคตไม่ตรึงรายการจนเปลี่ยนต้นแบบไม่ได้ รายการที่ยังไม่มี override และยังไม่จ่ายต้องตามรุ่นต้นแบบที่มีผล
- แก้เฉพาะเดือนโดยไม่เปลี่ยนต้นแบบ การแก้ตั้งแต่เดือนที่เลือกต้องรักษาเดือนก่อนหน้า รายการจ่ายแล้ว และ monthly overrides
- การแก้ตั้งแต่เดือนที่เลือกแทนรุ่นต้นแบบที่เคยตั้งล่วงหน้าตั้งแต่เดือนนั้นทั้งหมด หลังแสดงผลกระทบก่อนยืนยัน เช่น ตั้งมิถุนายน 9,000 แล้วแก้ตั้งแต่เมษายน 8,500 จะใช้ 8,500 ต่อไป โดยไม่เขียนทับรายการที่ต้องรักษา
- การหยุด/ย่องวดแสดงรายการที่จะนำออกก่อนยืนยันและรักษารายการจ่ายแล้วหรือค้างจ่าย จำนวนงวดใหม่เริ่มนับที่เดือนมีผล
- การยกเลิกเฉพาะเดือนต้องคง tombstone หลังเปิดแอปใหม่ การลบรายการครั้งเดียวที่จ่ายแล้วต้องเตือนว่ายอดสรุปจะเปลี่ยน
- วันประจำ 29–31 ใช้วันสุดท้ายของเดือนสั้นโดยจำวันเดิมไว้ งวดที่ค้างไม่เลื่อนหรือขยายตารางผ่อน

### ยอดสรุปและการจ่าย

- ใช้ยอดจ่ายจริงก่อน ตามด้วยยอดจริงที่ยังไม่จ่าย แล้วจึงยอดคงที่/งวด/ประมาณการตามประเภท รักษา `ภาระรวม = จ่ายแล้ว + ยังต้องจ่าย`
- หมวดใหญ่รวมรายการโดยตรงและรายการในหมวดย่อย แต่ยอดทั้งเดือนนับแต่ละรายการครั้งเดียว
- การจ่ายหนึ่งครั้งชำระเต็มรายการด้วยจำนวนเงินจริงที่ยืนยัน ไม่มีเศษค้างจากส่วนต่างประมาณการ แก้/ยกเลิกการจ่ายกระทบเฉพาะเดือนของรายการ
- ใช้วันที่จริงของอุปกรณ์ตัดสินค้างจ่าย วันที่ครบกำหนดวันนี้ยังไม่ค้าง หากไม่มีกำหนดให้ค้างหลังสิ้นเดือน
- บิลค้างอยู่เดือนเดิม แสดงยอดและรายการค้างจากเดือนก่อนในส่วนแยก ไม่รวมในภาระเดือนที่กำลังดู การจ่ายข้ามเดือนหรือล่วงหน้าปรับสรุปตามเดือนของภาระ
- ไม่ยกยอดเงินเหลือบวกหรือลบเป็นรายรับหรือภาระเดือนถัดไป เงินเหลือติดลบแสดงตามจริงพร้อมข้อความภาระเกินรายรับ

## หน้าจอและสถานะ

ใช้ Material 3 ภาษาอังกฤษ/THB หน้าแรกคือสรุปรายเดือน มีเดือนปัจจุบัน อีก 12 เดือน ประวัติที่มีข้อมูล และปุ่มกลับเดือนปัจจุบัน เชื่อมไปหน้ารายรับ หมวดหมู่ รายการประจำ แบบฟอร์มภาระ และรายละเอียด/การจ่าย

หน้าสรุปมียอดห้าช่อง หมวดที่ขยายได้ ป้ายประมาณการแยกจากสถานะจ่าย ลำดับงวด วันครบกำหนด และบิลค้างที่กลับไปรายการเดิมได้ หน้าผ่อนแสดงเดือนสุดท้ายก่อนบันทึก ทุก confirmation ใช้ชื่อเดือนจริงที่เลือก

ทุกแบบฟอร์มตรวจข้อมูลใกล้ช่อง เก็บค่าที่กรอกเมื่อบันทึกล้มเหลว ป้องกันแตะบันทึกซ้ำ และเตือนเมื่อจะทิ้งการแก้ไข สถานะมีข้อความกำกับ รองรับขนาดตัวอักษรระบบขนาดใหญ่ ครั้งแรกไม่มีข้อมูลการเงินตัวอย่าง

## รอบส่งมอบ

รอบปัจจุบัน: **3 — Two-level categories** พร้อมให้ผู้ใช้ตรวจและ commit/push รอบ 2 ถูก commit แล้วที่ `231ff05` รอบนี้เชื่อม category UI กับ repositories จริง เพิ่ม category service, reusable picker และ typed refusal เมื่อมีอ้างอิง ผ่าน 103 tests, coverage gates และ Android/iOS build/integration แล้ว AC26 ผ่านครบตามหลักฐาน ส่วน AC ที่เชื่อมฟอร์มการเงิน/สรุปยังอยู่รอบถัดไป ดู test matrix; GitHub-hosted run จะเกิดหลังผู้ใช้ push

| รอบ | Commit message ที่เสนอ | งานและ test ในรอบเดียวกัน | AC หลัก |
| --- | --- | --- | --- |
| 0 | `docs: define implementation and testing contract` | เก็บ PRD/README เพิ่มแผน test matrix และ AGENTS ตรวจความครบของ FR/AC, ลิงก์ และการรักษา PRD | ตรวจเอกสารเท่านั้น |
| 1 | `build: establish app foundation and quality gates` | โครงชั้นโปรแกรม Riverpod (รอบ 1 ใช้ไทย; ปรับเป็นอังกฤษหลังรอบ 3) Money/YearMonth/LocalDate/Clock หน้าเริ่มต้นยอดศูนย์ และ CI; test ศูนย์/สตางค์/ข้อมูลผิด ข้ามปี leap year และ coverage checker | AC01, AC23, AC25 บางส่วน |
| 2 | `feat: add transactional local persistence` | Drift schema/repositories/constraints/snapshots; test real SQLite, file reopen, rollback, FK, unique และ migration เมื่อมีรุ่นก่อนหน้า | AC24, AC27 ส่วนข้อมูล |
| 3 | `feat: manage two-level categories` | หมวด CRUD และตัวเลือกหมวดร่วม; test ownership, ระดับที่สาม, rename ไม่เปลี่ยนเงิน, delete ที่มีอ้างอิง | AC04, AC25, AC26 |
| 4 | `feat: generate recurring monthly plans` | Engine เงินเดือน บิล ครั้งเดียว ผ่อน และ due date; test งวด/ยอดรวม เปิดซ้ำ concurrency เดือนสั้น ค้างไม่เลื่อนงวด และเดือนที่ไม่เคยเปิด | AC10, AC11, AC15–AC17, AC22 |
| 5 | `feat: preserve history across recurring changes` | Scoped-edit/stop/shorten/cancel use cases และ impact preview; test ประวัติ paid/override/overdue, เปิดอนาคตก่อนแก้, แทนแผนรุ่นถัดไป และ tombstone | AC12–AC14 |
| 6 | `feat: manage salary and monthly income` | หน้ารายรับประจำ/ครั้งเดียวและ scoped edits; test 30,000 + 2,000 เฉพาะเดือน วันที่รับเงิน validation persistence/failure | AC02, AC12–AC14, AC20, AC25 |
| 7 | `feat: manage expense types and actual amounts` | แบบฟอร์มภาระครบประเภท รายละเอียด หมายเหตุ ยอดจริง ลบครั้งเดียว และ preview งวดสุดท้าย; test validation, actual zero, isolation รายเดือน และ confirmation | AC04, AC06, AC10, AC11, AC25 |
| 8 | `feat: show monthly summaries and overdue bills` | สรุปห้าช่อง หมวด ป้ายประมาณการ ตัวเลือกเดือน ประวัติ และบิลค้าง; test ชุด PRD ไม่บวกซ้ำ ติดลบ ไม่ยกยอด และขอบเขตเดือน | AC01, AC03, AC05, AC06, AC17, AC18, AC20–AC22 |
| 9 | `feat: record and revise full payments` | จ่าย/แก้/ยกเลิก พร้อมสรุปและบิลค้าง; test ตัวเลข PRD ข้ามเดือน/ล่วงหน้า ศูนย์ แตะซ้ำ rollback และ success หลังบันทึก | AC07–AC09, AC19, AC27 |
| 10 | `feat: manage recurring schedules in the app` | หน้ารายการประจำและ UI scoped edits/stop/shorten; widget/integration tests ของ impact confirmation เดือนจริง ยกเลิกเฉพาะเดือน และแผนล่วงหน้า | AC12–AC14 |
| 11 | `test: verify complete offline mobile acceptance` | ตรวจ E2E ทั้งหมด ออฟไลน์ process restart upgrade Android จริง iOS build/core flows; แก้บั๊กพร้อม regression tests | AC01–AC28 เน้น AC24, AC28 |

รอบ 11 ตรวจการทำงานร่วมกันและอุปกรณ์จริง Tests ของ feature ต้องมีและผ่านตั้งแต่รอบที่เพิ่ม feature ไม่รอรอบ 11 หาก AC ยังครอบคลุมเพียงบางส่วนให้คงสถานะ partial จนมีผลครบทั้งข้อ

## Test strategy และ quality gates

### รายละเอียด persistence ที่ตัดสินใจในรอบ 2

- ใช้ 5 tables: `categories`, `plan_templates`, `plan_versions`, `expense_entries`, `income_entries` รายการจ่ายใช้ actual amount และ paid date ใน expense row เดียว จึงไม่มี ledger ซ้ำหรือสถานะ paid ที่ขัดกับวันที่
- หมวด parent เปลี่ยนไม่ได้ใน MVP; รองรับ create/rename/delete โดย FK RESTRICT ปกป้องการเงิน และ composite FK บังคับ subcategory ให้ตรง root
- รุ่นต้นแบบมีช่วง `[from_month, until_month)` ที่ไม่ซ้อนกัน เฉพาะรุ่นที่ไม่ superseded; เก็บรุ่นที่ superseded เพื่อให้ historical snapshot ยังอ้างกลับได้ Stop month เก็บใน template โดยยังไม่ดำเนินการ generation/scoped edit จนถึงรอบ 4–5
- รายการประจำอ้าง source version/template/kind ที่ต้องสัมพันธ์กัน Unique template/month ไม่ขึ้นกับ revision ส่วนรายการครั้งเดียวไม่มี source และเกิดหลายรายการในเดือนเดียวกันได้ Cancelled monthly rows คงเป็น tombstones โดยไม่ลบจาก monthly repository queries
- Interfaces และ records อยู่ใน core domain ไม่มี Drift types; concrete repositories/providers อยู่ core data `save` แทนทั้ง snapshot และ update ID ที่หายต้องแจ้ง failure `UnitOfWork` ครอบหลาย repositories ที่ใช้ AppDatabase เดียว
- `AppDatabase.open` ใช้ application support directory และ native background SQLite ผ่าน drift_flutter; tests inject path หรือ executor เพื่อไม่ปะปนข้อมูลจริง
- เก็บ schema v1 และ generated schema helpers เพิ่ม read-only schema export comparison ใน verifier และทดสอบ runtime schema เทียบ snapshot ไม่มี migration สมมติข้ามรุ่น ส่วน schema ที่ไม่รองรับต้องปฏิเสธโดยไม่ล้างข้อมูล

### ชุดทดสอบและ gates

- Unit: เงิน validation ปฏิทิน สูตรรวม การจัดหมวด recurrence/history และ invariants ใช้วันที่คงที่และข้อมูลหลายชุดที่ทำซ้ำได้
- Repository: real SQLite ทั้ง memory และไฟล์ชั่วคราว ตรวจ constraints/transactions/reopen/migrations ใช้ฐานข้อมูลใหม่ต่อ test
- Provider/application: container ใหม่ต่อ test แทน clock/repository ตาม boundary ตรวจ loading/error/success และการอัปเดตหลัง transaction
- Widget: interactions validation confirmations estimates/payment labels empty/error states form retention unsaved navigation และ large text
- Integration: UI จริง + database จริง เพิ่มรายรับ/หมวด/ภาระ ดูสรุป จ่าย แก้/หยุด และเปิดใช้ต่อ Fixture เป็นข้อมูลทดสอบ ไม่ใช้ข้อมูลการเงินจริง
- ทุก bug fix เพิ่ม regression test ที่แสดง failure เดิมได้ก่อนแก้

### รายละเอียดหมวดหมู่ที่ตัดสินใจในรอบ 3

- เปิด category management จากหน้าสรุป สร้าง root แล้วเพิ่ม child ผ่านเมนูของ root; child ไม่มีคำสั่งเพิ่มระดับที่สาม การ rename คง parent เดิม ไม่มี schema/dependency changes
- แยก domain validation/selection, application service/providers และ presentation; service ใช้ repository interfaces และ UnitOfWork ของฐานข้อมูลเดียว
- Repository delete ตรวจ children/version/expense references ใน transaction แล้ว throw `CategoryInUse` ที่ UI แปลเป็นเหตุผลได้ ขณะที่ raw SQLite FK ยังทำหน้าที่ guard สุดท้าย
- ฟอร์ม intercept back เพื่อตรวจ controller ณ เวลาที่กด ไม่พึ่ง dirty state ของ frame ก่อนหน้า จึงเตือนแม้กดย้อนกลับทันทีหลังพิมพ์ ฟอร์มที่ยังไม่แก้ไขออกได้ทันทีผ่านปุ่มย้อนกลับ และระหว่าง save ป้องกันการออก/แตะบันทึกซ้ำ
- แจ้งผลคำสั่งล่าสุดแทนคิว SnackBar ของคำสั่งเก่า มี progress ขณะ save/delete เพื่อแสดง pending state ก่อนการบันทึกฐานข้อมูลสำเร็จ
- Picker รับ controlled selection, root required/child optional, ล้าง child เมื่อเปลี่ยน root และปฏิเสธ stale/wrong-parent selections แม้ dropdown แสดงค่าไม่เลือก รอโหลด/โหลดล้มเหลวต้องไม่ผ่าน form validation
- CRUD หมวดมี UI จริงในรอบนี้ แต่ picker จะเชื่อมกับฟอร์มภาระรอบ 7 และยอดรวมหมวดอยู่รอบ 8 จึงยังไม่อ้างว่า AC03/AC04/AC25 ผ่านครบทั้งแอป

ตั้งแต่รอบ 1 ต้องมีคำสั่ง verification เดียวที่ local และ CI ใช้ร่วมกันสำหรับ format check, `flutter analyze`, `flutter test --coverage` และ coverage enforcement; รัน integration ที่ได้รับผลกระทบด้วย ทุก push/PR รัน suite เต็มพร้อม Android/iOS build และ integration ของ flows ที่มีแล้ว

Line coverage ขั้นต่ำ 95% สำหรับ domain/application และ core money/calendar; 85% สำหรับ handwritten production Dart ทั้งหมด รวมไฟล์ที่ไม่มี coverage ด้วย ยกเว้นเฉพาะ generated files ไม่ยกเว้น handwritten bootstrap/UI/migrations รอบ 1 ใช้วิธี fail closed: ถ้าไฟล์ใดไม่มี executable coverage record ให้ gate ตกทันทีแทนการตัดออกจากตัวหาร; นับ DA lines ที่ไม่ซ้ำและไม่เชื่อค่า LF/LH ที่อาจรวมซ้ำ Generated exclusion ต้องมีทั้ง `.g.dart` และ generator header ทดสอบ checker เรื่อง missing file, threshold boundary และ exclusion policy ห้าม skip tests หรือลด threshold เพื่อให้ผ่าน

Critical branches ด้านเงิน ประวัติ วัน และ rollback ต้องมี explicit assertions แม้ coverage ผ่าน Migration ทุกครั้งตรวจ schema และ data preservation จากทุกรุ่นที่รองรับ รุ่นแรกตรวจ fresh schema/reopen และเก็บ snapshot จริง ไม่สร้าง migration สมมติเพื่ออ้างว่าผ่าน

ก่อนระบุว่าพร้อมทั้งสองระบบต้องมี Android จริงและ iOS build/core-flow evidence การปิด process/เปิดใหม่และ offline acceptance ต้องไม่ล้างข้อมูลหรือติดตั้งใหม่ระหว่างขั้นที่พิสูจน์ persistence

## ขั้นตอนส่งมอบแต่ละรอบ

1. ตรวจ Git state และรอบล่าสุดที่ผู้ใช้ commit แล้ว รักษางานเดิมที่ยังค้าง
2. ทำ implementation/tests/documentation ของรอบนั้นให้ครบและตรวจ quality gates ที่เกี่ยวข้อง
3. อัปเดต matrix ด้วย test paths จริง ผลตรวจ และหลักฐาน พร้อมระบุ AC ที่ยัง partial/unverified
4. ส่ง behavior/files/checks/coverage/FR-AC progress และ commit message แล้วหยุดให้ผู้ใช้ stage, commit, push และสั่งเริ่มรอบถัดไป ไม่ทำ Git mutations แทน

หาก required check ไม่ผ่าน ให้แก้ในรอบเดิม หากติด environment/device ให้ระบุว่ายังไม่ตรวจและไม่อ้างว่ารอบหรือ AC ผ่านครบ

## ข้อจำกัดที่ทราบ

Baseline `flutter test --no-pub` ในช่วงวางแผนเคยติดสิทธิ์เขียน engine cache ภายนอก workspace รอบ 1 รันด้วยสิทธิ์ SDK/cache ที่จำเป็นได้แล้ว และผ่าน format/analyze/unit/widget/coverage gate ดูผลใน test matrix สำหรับการรันผ่าน agent ให้ใช้สิทธิ์ที่จำเป็นกับ Flutter/Dart และอุปกรณ์แทนการเปลี่ยน configuration ของผู้ใช้

Scope ยังคงตาม PRD: offline, on-device, English UI, THB ไม่มี accounts/sync/notifications/backend/backup ข้อเปลี่ยนแปลงผลิตภัณฑ์ในอนาคตต้องปรับ PRD/plan/matrix ให้สัมพันธ์กัน

อ้างอิงเทคนิค: [Drift setup](https://drift.simonbinder.eu/setup/), [Drift testing](https://drift.simonbinder.eu/testing/), [Drift migrations](https://drift.simonbinder.eu/migrations/), [Riverpod testing](https://riverpod.dev/docs/how_to/testing)

## Round 4 implementation decisions - 2 December 2026

- Added `RecurrenceEngine.generate(template, versions, through)`: a pure projection of persisted active revisions. Intervals use an exclusive end, superseded revisions are ignored, overlapping active revisions are rejected, and stopped months are excluded. Expense snapshots retain categories, notes, source IDs, estimates, optional due dates, and installment ordinals. Salary generates income snapshots without a received date.
- `PlanGenerationService.ensureThrough` fills every missing month from revision starts through the target, including historical months the user never opened. It does not depend on today's wall clock; callers supply the calendar target. The summary/month selector will call it in round 8. Passing current month +12 produces the forecast window; navigation restrictions are still round 8 work.
- Generation only inserts missing template/month snapshots. Existing snapshots always win, including payments, actual zero, overrides, cancellations, historical rows, and one-offs. One-off fixed/variable expenses and extra income are stored directly as monthly records and never enter recurring generation. Reconciliation of unprotected materialized future rows after edits is explicitly round 5 work; generation alone does not perform scoped edits or deletion.
- The complete multi-template/multi-month batch uses the shared UnitOfWork. Native Drift uses BEGIN IMMEDIATE; a connection-level `PRAGMA busy_timeout = 5000` permits concurrent background connections to wait for the writer. Two real connections, parallel calls, rollback after partial writes, and retry are tested. Schema version 1, generated code, snapshots, and dependencies are unchanged.
- Added the pure `isOverdue(expense, today)` rule for strict due-date/month-end boundaries. It excludes paid/cancelled items, leaves overdue installments in their original month, and never extends an installment schedule. Overdue lists and live clock-driven UI updates remain round 8 work.
- Comprehensive domain, real SQLite/application/provider, and native integration tests ship in this round. See the test matrix for actual checks and remaining UI acceptance; no new product AC is marked fully passed solely from engine tests. User staging/commit/push ownership remains unchanged.

## Round 5 implementation decisions - 2 December 2026

The user explicitly requested round 5 while round 4 changes were still uncommitted. Preserve all round 4 work and implement round 5 on top; do not stage, commit, or push either round. The working tree therefore contains both rounds, and the user retains ownership of the commit boundaries.

- Added `ScopedChangePlanner`, typed monthly/revision/stop/cancel requests, immutable state/impact models, and `ScopedChangeService.preview/apply`. Preview is read-only. Apply checks a private confirmation fingerprint of revisions, source-linked snapshots, categories, and local date in the same UnitOfWork as all writes; stale or competing confirmations require a new preview.
- Monthly edits create explicit overrides and keep other months/templates unchanged. Paid monthly corrections require an actual amount and retain the payment date and installment metadata; payment operations remain round 9. Cancelling paid occurrences requires undo first; cancellation writes a tombstone even when the selected month was not generated yet.
- Revisions close earlier active intervals at the selected month, supersede every later active revision, and insert the replacement before reconciling snapshots. Superseded versions remain for protected historical references. April 8,500 replaces a scheduled June 9,000 after preview. New installment counts start at the effective month, including that month as ordinal one.
- Reconciliation preserves earlier months, paid snapshots, explicit monthly overrides, confirmed actual amounts including zero, cancellations, and overdue expenses. Income with a received date is also protected. Existing protected source IDs and every stored field remain intact. Direct monthly edits are the explicit route to correcting an overdue or paid item.
- Impact covers the requested horizon, today's month, and all stored future months. It includes virtual scheduled removals with null IDs. Stop/shorten removes only eligible records; virtual removals need no SQL delete. Old overdue occurrences never materialized are projected before the change and saved with their original revision, so changing a schedule cannot erase skipped-month arrears (RG22).
- Source-scoped repository reads cover all history/future rows without assuming the last opened month. One-offs are excluded by their null source IDs. Schema version 1, source schema, generated files, snapshots, PRD, dependencies, and English/THB product UI remain unchanged.
- Stop requests can move a stop earlier but never silently resume it. A revision effective within an already stopped interval is rejected. Explicit resume/restore workflows are outside this round.
- Tests cover pure rules/validation, real SQLite reconciliation and rollback, stale previews, two background connections, reopen/regeneration, providers, and native salary/expense/arrears flows. Confirmation UI is still assigned to the feature rounds and round 10; do not claim complete AC12-AC14 from service-only evidence.
