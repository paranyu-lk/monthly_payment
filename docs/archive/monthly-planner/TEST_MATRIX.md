> Historical monthly-planner scope, archived from checkpoint `9039096` on 2 December 2026. Superseded by the [single-sheet PRD](../../PRD.md). Test results below describe the old scope only.

# Feature และ acceptance test matrix

ข้อกำหนด: [PRD](PRD.md)
แผนและรอบส่งมอบ: [Implementation plan](IMPLEMENTATION_PLAN.md)


## Round 5 status

Round 5 implements the scoped-change planner and preview/apply services on top of the preserved, uncommitted round 4 work, as explicitly requested by the user. Monthly edits, revision replacement, stop/shorten, and cancellations have backend tests. Their income/expense/recurring confirmation UI remains in rounds 6, 7, and 10. AC26 remains the only fully passed product acceptance criterion; AC12-AC14 are partial until their complete UI flows are verified.

## Round 4 status

Round 4 adds recurring projection, transactional materialization, and the overdue calendar rule. Generation does not yet run from the summary UI. Salary/obligation forms, month navigation, scoped-edit reconciliation, overdue lists, and complete financial summaries remain in their planned rounds. Product AC26 remains the only fully passed acceptance criterion; the engine-backed criteria below are partial until their UI and complete flows are verified.

## วิธีใช้และสถานะ

เอกสารนี้ติดตามทั้ง tests ที่ต้องสร้างและหลักฐานที่รันแล้ว รอบ 0 ตรวจเอกสาร รอบ 1 เพิ่ม core types/หน้าเริ่มต้น รอบ 2 เพิ่ม transactional persistence และรอบ 3 เพิ่ม category CRUD UI/service กับ reusable picker โดย AC ที่ยังขาด engine, ฟอร์มการเงิน, สรุป หรือ process-restart/offline flow ยังคง **partial** จนตรวจครบทั้งข้อ

- `planned`: ยังไม่มี test/evidence ที่ยืนยันข้อกำหนด
- `partial`: มีบางส่วนแล้ว ต้องระบุส่วนที่ผ่านและส่วนที่ยังขาด
- `passed`: assertions ครบข้อและมีผลตรวจจริง ห้ามใช้เพียงชื่อ test หรือ coverage percentage เป็นหลักฐาน
- `blocked`: มี test/check แต่รันไม่ได้ ระบุคำสั่ง วันที่ และสาเหตุ ไม่เท่ากับผ่าน
- `failed`: รันแล้วไม่ผ่าน เก็บ failure และรอบแก้ให้ตรวจสอบได้

ใส่รหัส `ACxx` / `RGxx` ใน test descriptions เพื่อค้นหาได้ เส้นทางในตารางเป็น **planned targets** จนกว่าจะสร้างจริง หลังสร้างให้แทนด้วย paths และ test names จริง พร้อม evidence ของ run ที่เกี่ยวข้อง Test หนึ่งรองรับหลาย AC ได้เมื่อมี assertions ครบ แต่แต่ละ AC ต้องย้อนกลับไปหาหลักฐานได้

ระดับ: **U** = domain/unit, **R** = real SQLite repository, **P** = provider/application, **W** = widget, **I** = device/emulator integration, **D** = device/build acceptance ผล U/R/P/W ไม่แทนผล I/D ที่ข้อกำหนดต้องใช้

## ความครอบคลุมของ feature

| FR | พฤติกรรม | AC ที่เกี่ยวข้อง | รอบ implementation | ระดับที่ต้องมี | สถานะ |
| --- | --- | --- | --- | --- | --- |
| FR01 | สรุปรายเดือนและสูตร | AC01, AC03, AC05–AC09, AC18–AC21, AC23, AC27 | 1, 8, 9 | U/P/W/I | partial |
| FR02 | เงินเดือนและรายรับเฉพาะเดือน | AC02, AC12–AC14, AC20, AC25 | 4–6 | U/R/P/W/I | partial |
| FR03 | หมวดสองระดับและยอดรวม | AC03, AC04, AC25, AC26 | 3, 7, 8 | U/R/W/I | partial |
| FR04 | คงที่ แปรผัน ผ่อน ครั้งเดียว | AC04–AC06, AC10, AC11, AC25 | 4, 7 | U/R/P/W/I | partial |
| FR05 | ประมาณการกับยอดจริง | AC06, AC08, AC09, AC25 | 7–9 | U/R/P/W/I | partial |
| FR06 | จ่ายเต็มยอด แก้และยกเลิก | AC07–AC09, AC19, AC27 | 9 | U/R/P/W/I | partial |
| FR07 | รุ่นต้นแบบ ข้อยกเว้น และหยุด | AC10–AC14 | 4–7, 10 | U/R/P/W/I | partial |
| FR08 | เดือนปัจจุบัน อนาคต และประวัติ | AC01, AC10, AC12–AC14, AC22 | 4, 5, 8, 10 | U/R/W/I | partial |
| FR09 | กำหนดจ่ายและบิลค้าง | AC14–AC19 | 4, 5, 7–10 | U/R/P/W/I | partial |
| FR10 | Local/offline persistence และมือถือ | AC10, AC14, AC24, AC27, AC28 | 2 เป็นต้นไป, ตรวจรับ 11 | R/I/D | partial |

## Acceptance scenarios

ทุก scenario ต้องตรวจผลลัพธ์ของ PRD ทั้งข้อ ตารางระบุจุดสำคัญและตำแหน่ง test ที่จะสร้าง การทดสอบหลักของแต่ละ feature อยู่ใน `test/features/<feature>/`; tests ของค่าเงิน/วันที่อยู่ใน `test/core/domain/`; end-to-end อยู่ใน `integration_test/`

| AC | Assertions ที่ต้องมี | Planned target / ระดับ | รอบเจ้าของ → ตรวจครบ | สถานะ |
| --- | --- | --- | --- | --- |
| AC01 | ครั้งแรกใช้เดือนปัจจุบัน ยอดห้าช่องเป็นศูนย์ ไม่มีข้อมูลตัวอย่าง และเริ่มเพิ่มข้อมูลได้ | widget (`test/features/summary/presentation/monthly_summary_page_test.dart` at checkpoint `9039096`), integration (`integration_test/first_launch_test.dart` at checkpoint `9039096`); W/I (round 1 shell only) | 1 → 8, 11 | partial |
| AC02 | ม.ค.เงินเดือน 30,000 + เพิ่ม 2,000 = 32,000; ก.พ. 30,000 | generation (`test/features/recurring/application/plan_generation_service_test.dart` at checkpoint `9039096`), native (`integration_test/recurring_test.dart` at checkpoint `9039096`); R/P/I (salary + extra totals; income UI pending) | 4, 6 -> 11 | partial |
| AC03 | อาหารสองหมวดย่อย 4,000 + 2,000 = 6,000 และเดือนนับเพียง 6,000; รวมรายการตรงหมวดใหญ่ด้วย | summary/categories; U/W/I | 8 → 11 | planned |
| AC04 | บันทึกภาระใต้หมวดใหญ่โดยไม่มีหมวดย่อยได้และรวมยอดถูกต้อง | picker (`test/features/categories/presentation/category_picker_test.dart` at checkpoint `9039096`), constraints (`test/core/data/schema_constraints_test.dart` at checkpoint `9039096`); U/R/W (expense form and summary pending) | 3, 7 → 8, 11 | partial |
| AC05 | Fixture PRD: รายรับ 32,000 ภาระ 17,500 จ่ายแล้ว 0 ยังต้องจ่าย 17,500 เหลือ 14,500 | summary; U/P/W/I | 8 → 11 | planned |
| AC06 | ค่าไฟ actual ม.ค. 1,720 ทำให้รวม 17,720 เหลือ 14,280; ก.พ.ยัง estimate 1,500 และป้ายถูกต้อง | expenses/summary; U/R/W/I | 7 → 8, 11 | planned |
| AC07 | จ่ายค่าเช่า 8,000 + ไฟ 1,720: paid 9,720 unpaid 8,000 total 17,720 | payments/summary; U/R/P/W/I | 9 → 11 | planned |
| AC08 | จ่ายอาหารจริง 3,800 แทน estimate 4,000 เป็น paid เต็มรายการ ไม่มีค้าง 200 และเดือนไม่เกี่ยวข้องคงเดิม | payments/recurring; U/R/W/I | 9 → 11 | planned |
| AC09 | ยกเลิกจ่าย actual 1,720: unpaid, actual คงเดิม, payment date ว่าง และสรุปถูกต้อง | payments/summary; U/R/P/W/I | 9 → 11 | planned |
| AC10 | ผ่อน 2,000 × 6 เริ่ม ม.ค.2027 มี ม.ค.–มิ.ย.รวม 12,000 ไม่มี ก.ค.; เปิดซ้ำ/เปิดใหม่ไม่ซ้ำ | engine (`test/features/recurring/domain/recurrence_engine_test.dart` at checkpoint `9039096`), generation (`test/features/recurring/application/plan_generation_service_test.dart` at checkpoint `9039096`), native (`integration_test/recurring_test.dart` at checkpoint `9039096`); U/R/P/I (schedule, repeated calls, reopen; expense UI pending) | 4 → 7, 11 | partial |
| AC11 | รายการครั้งเดียว มี.ค.ไม่เกิดซ้ำ เม.ย.; ทดสอบทั้ง fixed และ variable | generation (`test/features/recurring/application/plan_generation_service_test.dart` at checkpoint `9039096`), native (`integration_test/recurring_test.dart` at checkpoint `9039096`); R/I (fixed + variable one-offs not copied; forms pending) | 4 → 7, 11 | partial |
| AC12 | แก้เฉพาะ มี.ค.เปลี่ยนเพียงเดือนนั้น ไม่เปลี่ยน template/เดือนอื่น; ทดสอบรายรับและภาระ | planner (`test/features/recurring/domain/scoped_change_test.dart` at checkpoint `9039096`), service (`test/features/recurring/application/scoped_change_service_test.dart` at checkpoint `9039096`), native (`integration_test/scoped_changes_test.dart` at checkpoint `9039096`); U/R/P/I (salary + expense monthly overrides; UI pending) | 5 → 6, 10, 11 | partial |
| AC13 | แก้ตั้งแต่ เม.ย.รักษาเดือนก่อนหน้า paid และ monthly overrides รวม actual ที่ยืนยันแล้ว; ทดสอบรายรับ/ภาระ | planner (`test/features/recurring/domain/scoped_change_test.dart` at checkpoint `9039096`), service (`test/features/recurring/application/scoped_change_service_test.dart` at checkpoint `9039096`), native (`integration_test/scoped_changes_test.dart` at checkpoint `9039096`); U/R/I (history, paid/actual/override protection and future reconciliation; UI pending) | 5 → 6, 10, 11 | partial |
| AC14 | Stop แล้ว reopen ไม่สร้างใหม่ รักษา paid/overdue และแสดงรายการที่จะนำออกก่อนยืนยัน | service (`test/features/recurring/application/scoped_change_service_test.dart` at checkpoint `9039096`), native (`integration_test/scoped_changes_test.dart` at checkpoint `9039096`); U/R/I (stop impact, protected history, virtual arrears, tombstones/reopen; confirmation UI pending) | 5 → 10, 11 | partial |
| AC15 | วันประจำ 31 ให้ 31 ม.ค., 28 ก.พ., 31 มี.ค.2027 และจำวันต้นฉบับ | engine (`test/features/recurring/domain/recurrence_engine_test.dart` at checkpoint `9039096`), native (`integration_test/recurring_test.dart` at checkpoint `9039096`); U/R/I (generated due dates; forms/month navigation pending) | 4 → 7, 8, 11 | partial |
| AC16 | วันประจำ 29 ให้ 29 ก.พ.2028 ตาม leap year | engine (`test/features/recurring/domain/recurrence_engine_test.dart` at checkpoint `9039096`); U (generated leap-year dates; forms/month navigation pending) | 1, 4 → 7, 8, 11 | partial |
| AC17 | ไม่มีกำหนดยังรวมยอด; ค้างหลังสิ้นเดือนเท่านั้น ไม่ค้างระหว่างเดือน | engine (`test/features/recurring/domain/recurrence_engine_test.dart` at checkpoint `9039096`), generation (`test/features/recurring/application/plan_generation_service_test.dart` at checkpoint `9039096`); U/R (no-due generation + overdue boundaries; summary pending) | 4 → 8, 11 | partial |
| AC18 | ม.ค.ค้างแสดงแยกใน ก.พ. ระบุอยู่นอกภาระ ก.พ. และเปิดรายการเดิมได้ | summary + overdue flow; U/R/W/I | 8 → 11 | planned |
| AC19 | จ่ายบิล ม.ค.ใน ก.พ.: payment date ก.พ. แต่ paid/summary เปลี่ยนที่ ม.ค. และหายจากค้าง | payments/summary; U/R/W/I | 9 → 11 | planned |
| AC20 | เงินเหลือบวก/ลบและรายรับครั้งเดียวไม่ถูกยกเดือนถัดไป | income/summary; U/R/W/I | 6 → 8, 11 | planned |
| AC21 | รายรับ 10,000 ภาระ 12,000 เหลือ −2,000 พร้อมข้อความภาระเกินรายรับ | summary; U/W/I | 8 → 11 | planned |
| AC22 | ปัจจุบันถึง +12 เดือนรวม 13 เดือน ปฏิเสธ +13; กลับเดือนปัจจุบัน เปิดประวัติที่มีข้อมูล และสิ้นสุดผ่อนถูกต้อง | generation (`test/features/recurring/application/plan_generation_service_test.dart` at checkpoint `9039096`), native (`integration_test/recurring_test.dart` at checkpoint `9039096`); R/I (13-month materialization + installment end; navigation/+13 rejection/history UI pending) | 4 → 8, 11 | partial |
| AC23 | Parse/save/reopen/sum/display 0.10 + 0.20 = 0.30 โดยไม่มี floating-point artifacts | money (`test/core/domain/money_test.dart` at checkpoint `9039096`), persistence (`test/core/data/persistence_test.dart` at checkpoint `9039096`); U/R (summary UI flow pending) | 1, 2 → 8, 11 | partial |
| AC24 | ไม่มี network/login: เพิ่มและแก้ทุกชนิดที่เกี่ยวข้อง ปิด process เปิดใหม่แล้วรายการ/สรุป/สถานะยังอยู่ | persistence (`test/core/data/persistence_test.dart` at checkpoint `9039096`), native integration (`integration_test/database_test.dart` at checkpoint `9039096`); R/I (close/reopen; process restart and full offline UI pending) | 2 เป็นต้นไป → 11 | partial |
| AC25 | ช่องเงินว่าง/ติดลบ/>2 decimals, งวดไม่เป็นบวกหรือไม่เป็น integer, หมวดผิด ownership บันทึกไม่ได้ และ error อยู่ใกล้ช่อง | money (`test/core/domain/money_test.dart` at checkpoint `9039096`), rules (`test/features/categories/domain/category_rules_test.dart` at checkpoint `9039096`), picker (`test/features/categories/presentation/category_picker_test.dart` at checkpoint `9039096`), category UI (`test/features/categories/presentation/category_management_test.dart` at checkpoint `9039096`); U/R/W (income/expense forms pending) | 1, 3, 6, 7, 9 → 11 | partial |
| AC26 | Rename ไม่เปลี่ยนเงิน/paid; delete ที่มี children หรือ financial refs ถูกป้องกันและข้อมูลไม่หาย | service (`test/features/categories/application/category_service_test.dart` at checkpoint `9039096`), category UI (`test/features/categories/presentation/category_management_test.dart` at checkpoint `9039096`), native flow (`integration_test/categories_test.dart` at checkpoint `9039096`); R/W/I | 3 → 11 | passed |
| AC27 | แก้จ่ายคำนวณใหม่ถูกต้อง; failure rollback ทุก write, ไม่มี success ก่อนบันทึกจริง และ retry/double-tap ไม่ซ้ำ | repositories (`test/core/data/repositories_test.dart` at checkpoint `9039096`), native integration (`integration_test/database_test.dart` at checkpoint `9039096`); R/I (atomic storage; payment UI pending) | 2 → 9, 11 | partial |
| AC28 | เพิ่มรายรับ เพิ่มภาระ ดูสรุป และจ่าย ผ่าน Android จริง พร้อม iOS build และ core-flow results | mobile acceptance; I/D | 11 | planned |

## Regression และข้อกำหนดข้าม feature

รายการนี้ต้องมี tests นอกเหนือจากตัวอย่าง happy path ของ AC หากพบ defect เพิ่ม scenario และ owner ในตารางนี้ด้วย

| รหัส | Scenario และผลที่ต้องตรวจ | ระดับ | รอบเจ้าของ | สถานะ |
| --- | --- | --- | --- | --- |
| RG01 | มี.ค.ถูกยกเลิกเฉพาะเดือนแล้ว generation/reopen/template update ไม่สร้างกลับ | U/R/I | 5, 10 | partial |
| RG02 | เปิดแผนอนาคตไว้ก่อนแก้ template: future ปกติตามรุ่นใหม่ แต่ paid/override คงเดิม | U/R/I | 5 | partial |
| RG03 | ไม่เคยเปิด ม.ค. แล้วเข้า ก.พ.: บิล ม.ค.ที่ควรเกิดยังตรวจพบเป็น overdue | U/R/I | 4, 8 | partial |
| RG04 | Generator ถูกเรียกพร้อมกัน/ซ้ำข้าม revision: หนึ่ง occurrence ต่อ template/month ทั้งรายรับและภาระ | R/I | 4, 5 | partial |
| RG05 | ตั้ง มิ.ย.9,000 แล้วแก้ตั้งแต่ เม.ย.8,500: แทนรุ่นถัดไป มี impact preview และยังรักษา paid/overrides | U/R/W/I | 5, 10 | partial |
| RG06 | Stop/shorten รักษา overdue/paid ลบเฉพาะรายการที่ยืนยันให้นำออก; งวดใหม่เริ่มนับที่เดือนมีผล | U/R/W/I | 5, 10 | partial |
| RG07 | วันครบกำหนดวันนี้ยังไม่ overdue; ข้ามวัน/เดือน/ปีแล้วสถานะอัปเดตโดยไม่ต้องเปลี่ยนข้อมูลการเงิน | U/P/W/I | 4, 8 | partial |
| RG08 | เปลี่ยน timezone ไม่เลื่อน month/due/payment/received dates ที่บันทึก; วันนี้ใช้ local clock | U/R/I | 1, 2, 8, 9 | partial |
| RG09 | เงินศูนย์ใช้ได้ทั้ง estimate/actual/payment/income; null/ช่องว่างไม่ถูกตีเป็นศูนย์ | U/R/W/I | 1, 6, 7, 9 | partial |
| RG10 | ยอดรวมสัมพันธ์กันหลัง create/edit/actual/pay/edit-pay/undo/delete/cancel และไม่บวก subtotal ซ้ำ | U/R/P/I | 8, 9, 10 | planned |
| RG11 | จ่ายล่วงหน้าเปลี่ยนยอดเฉพาะเดือนของภาระ และไม่เปลี่ยนเดือนของ payment date | U/R/W/I | 9 | planned |
| RG12 | ลบ one-off paid มีคำเตือน ยอดเปลี่ยนหลัง transaction สำเร็จเท่านั้น; failure ไม่ลบครึ่งชุด | R/W/I | 7, 9 | planned |
| RG13 | Form validation/failure คงข้อมูล ไม่มี false success ป้องกัน duplicate submit และ back แบบ unsaved มี confirmation | P/W/I | ทุก feature ที่มีฟอร์ม | partial |
| RG14 | Income received date อยู่ในเดือนที่เลือก; เปลี่ยนหมวดใหญ่ล้าง/ปฏิเสธหมวดย่อยเดิมที่ไม่ตรง | U/R/W/I | 3, 6, 7 | partial |
| RG15 | ข้อความอังกฤษและชื่อผู้ใช้ Unicode/ตัวอักษรระบบใหญ่ไม่ overflow; paid/unpaid/overdue/estimate มีข้อความ ไม่พึ่งสีอย่างเดียว | W/I/D | ทุก feature UI, 11 | partial |
| RG16 | ทุก schema upgrade ที่รองรับคง IDs/versions/overrides/cancellations/actuals/payment dates และสรุปเดิม | R/I | ทุก schema change, 11 | partial |
| RG17 | Coverage gate นับ source ที่ไม่มี coverage, แยก threshold 95/85, boundary ผ่าน/ตก และยกเว้น generated เท่านั้น | U | 1 | passed |
| RG18 | Unit/widget tests แยก clock/container/database/fixtures ไม่มีการพึ่งลำดับหรือ network | U/R/P/W | ทุกรอบ code | partial |
| RG19 | ต้นแบบรายรับที่ expense_kind เป็น NULL ต้องปฏิเสธ installment_count ไม่ให้ SQL CHECK ประเมิน NULL แล้วผ่าน | R | 2 | passed |
| RG20 | หลังหลายคำสั่ง ข้อความผลของคำสั่งล่าสุดต้องแทนข้อความสำเร็จในคิว โดยไม่บังเหตุผลที่บันทึกหรือลบไม่ได้ | W/I | 3 | passed |
| RG21 | English UI และชื่อเดือน/ปี ค.ศ. แม้ device locale เป็นไทย; ยอดระบุ THB สองตำแหน่ง; ชื่อหมวดไทย/Unicode และข้อมูลการเงินคงเดิมหลัง rename/reopen | U/W/I | หลัง 3 | passed |
| RG22 | Stop/revise must retain overdue scheduled months never materialized; impact must include virtual future removals and expand through local today. | U/R/I | 5 | passed |

## หลักฐานการตรวจ

| ขอบเขต | คำสั่ง/วิธี | ผล | หมายเหตุ |
| --- | --- | --- | --- |
| Baseline ก่อน implementation | SDK Flutter 3.47.5: `flutter test --no-pub` | blocked | ช่วงวางแผน 1 ธ.ค.2026 เขียน engine cache นอก writable workspace ไม่ได้ ยังไม่ถึงการรัน test |
| รอบ 0: เอกสาร — 1 ธ.ค.2026 | Python 3 standard library ตรวจเทียบ identifiers กับ PRD, สถานะ, ลิงก์ภายใน, จำนวนคอลัมน์ตาราง, รอบและ commit messages | passed | ครบ 10 FR, 28 AC, 18 regression scenarios, 12 รอบ (0–11), ลิงก์ภายใน 11 จุด; product FR/AC ทุกข้อยัง planned |
| รอบ 0: รักษาข้อมูลเดิม — 1 ธ.ค.2026 | SHA-256 ของ PRD ก่อน/หลัง และตรวจ README diff | passed | PRD คงเดิม: `f65ee81418c5daed66cd6a7ffa34afc3bbf041ac686f6bc3e4c765d69fcb8453`; README คงส่วนเดิมและเพิ่มเฉพาะทางเข้าเอกสาร |
| รอบ 0: tracked diff — 1 ธ.ค.2026 | `git diff --check` | passed | ตรวจ tracked diff เท่านั้น; เอกสารใหม่ตรวจลิงก์/ตาราง/identifiers แยกตามรายการด้านบน ไม่มี application code เปลี่ยน จึงไม่รัน application tests ในรอบเอกสาร |
| รอบ 1: quality — 1 ธ.ค.2026 | `dart run tool/verify.dart` บน Flutter 3.47.5 / Dart 3.13.4 | passed | Format 21 files ไม่เปลี่ยน, analyzer ไม่มี issues, unit/widget/tool tests 38 tests ผ่าน ไม่มี skip |
| รอบ 1: coverage — 1 ธ.ค.2026 | `tool/coverage_gate.dart` ใช้ `coverage/lcov.info` จาก suite ข้างต้น | passed | Handwritten lib 137/137 lines = 100.00%; domain/application 103/103 = 100.00%; ไม่มี handwritten source หลุดจากรายงาน |
| รอบ 1: iOS — 1 ธ.ค.2026 | `dart run tool/verify.dart mobile ios 8BA1B4B4-FD2F-4ED7-B1DE-3D5D1D21E77A` | passed | Build debug แบบ unsigned simulator และ first-launch integration 1 test ผ่าน บน iPhone 18 Pro / iOS 27.0 Simulator; ยังไม่ใช่ผลบน iPhone จริง |
| รอบ 1: Android — 1 ธ.ค.2026 | `dart run tool/verify.dart mobile android emulator-5554` | passed | Build APK debug และ first-launch integration 1 test ผ่าน บน Pixel 8 / Android 17, SDK 37 (sdk_full 37.2), arm64 emulator; มี SDK XML version warning ในเครื่อง แต่ build/test สำเร็จ |
| รอบ 1: GitHub workflow — 1 ธ.ค.2026 | Ruby YAML parser ตรวจ `.github/workflows/ci.yml` และตรวจคำสั่ง jobs เทียบ verifier | partial | YAML ถูกต้อง มี quality + Android + iOS jobs ใช้ SDK จาก `.fvmrc`; ยังไม่มีผล GitHub-hosted run เพราะผู้ใช้ยังไม่ได้ push รอบนี้ |
| รอบ 1: Android จริง | ต้องตรวจบน physical device ตาม PRD | planned | ไม่มี Android จริงเชื่อมต่อในรอบนี้ เก็บเป็นเกณฑ์ตรวจรับรอบ 11; ผล emulator ไม่แทน AC28 |
| รอบ 1: เอกสารและ diff — 1 ธ.ค.2026 | Python 3 ตรวจ FR/AC/RG, ตาราง, local links, รอบ และ PRD SHA-256; `git diff --check` | passed | ครบ 10 FR, 28 AC, 18 RG, 12 รอบ และลิงก์ภายใน 24 จุด; PRD คงเดิม ไม่มี product AC ถูกยกเป็น passed ก่อนครบข้อ |
| รอบ 2: quality — 2 ธ.ค.2026 | `dart run tool/verify.dart` บน Flutter 3.47.5 / Dart 3.13.4 | passed | Format 37 files ไม่เปลี่ยน, analyzer ไม่มี issues, schema source/snapshot/helpers ตรงกัน และ 71 unit/widget/repository/tool tests ผ่าน ไม่มี skip |
| รอบ 2: coverage — 2 ธ.ค.2026 | `tool/coverage_gate.dart` จาก suite สุดท้ายหลังแก้ trigger | passed | Handwritten production Dart 391/391 lines = 100.00%; domain/application 112/112 = 100.00%; ไม่พบ handwritten source หลุดจากรายงาน SQL constraints ตรวจแยกด้วย repository tests ไม่รวมเป็น Dart line coverage |
| รอบ 2: Android — 2 ธ.ค.2026 | `dart run tool/verify.dart mobile android emulator-5554` หลังแก้ trigger | passed | APK debug build และ integration 2 tests ผ่าน: first-launch + native SQLite close/reopen/rollback บน sdk_gphone16k_arm64 / Android 17 emulator ที่มีอยู่แล้ว; ยังไม่ใช่ Android จริง |
| รอบ 2: iOS — 2 ธ.ค.2026 | `dart run tool/verify.dart mobile ios 8BA1B4B4-FD2F-4ED7-B1DE-3D5D1D21E77A` หลังแก้ trigger | passed | Unsigned debug simulator build และ integration 2 tests ผ่าน: first-launch + native SQLite close/reopen/rollback บน iPhone 18 Pro / iOS 27.0 Simulator |
| รอบ 2: schema v1 และ regressions — 2 ธ.ค.2026 | Persistence tests (`test/core/data/persistence_test.dart` at checkpoint `9039096`), constraints (`test/core/data/schema_constraints_test.dart` at checkpoint `9039096`) และ read-only schema gate | passed | Runtime schema ตรง snapshot v1, ข้อมูลครบหลัง reopen, ปฏิเสธ version 2 โดยไม่ล้างข้อมูล, RG19 nullable CHECK และ RG02 INSERT row-ID guard เคย fail ก่อนแก้และผ่านใน suite สุดท้าย; ไม่อ้างผล migration ข้ามรุ่นที่ยังไม่มี |
| รอบ 2: CI definition — 2 ธ.ค.2026 | Ruby YAML parser และตรวจ quality entrypoint/dependencies ใน workflow | partial | Definition ถูกต้องและเรียก verifier เดียวกับ local จึงรวม schema gate ใหม่ด้วย; ยังไม่มีผล GitHub-hosted run ของโค้ดรอบ 2 ก่อนผู้ใช้ push |
| รอบ 2: เอกสารและ Git diff — 2 ธ.ค.2026 | ตรวจ local links/table widths/FR-AC-RG/รอบ, PRD SHA-256, `git diff --check`, staged diff และ SQLite ignore patterns | passed | 10 FR, 28 AC, 19 RG, 12 รอบ, 48 local links; PRD คงเดิม ไม่มี product AC ถูกยกเป็น passed ก่อนครบข้อ ไม่มี staged changes และ runtime SQLite files ถูก ignore |
| รอบ 3: quality — 2 ธ.ค.2026 | `dart run tool/verify.dart` บน Flutter 3.47.5 / Dart 3.13.4 | passed | Format 49 files ไม่เปลี่ยน, analyzer ไม่มี issues, schema consistency ผ่าน และ 103 unit/widget/repository/tool tests ผ่าน ไม่มี skip |
| รอบ 3: coverage — 2 ธ.ค.2026 | `tool/coverage_gate.dart` หลังแก้ RG13/RG20 และเพิ่ม pending-state tests | passed | Handwritten production Dart 665/665 lines = 100.00%; domain/application 164/164 = 100.00%; ไม่มีไฟล์ handwritten หลุดจากรายงาน |
| รอบ 3: iOS — 2 ธ.ค.2026 | `dart run tool/verify.dart mobile ios 8BA1B4B4-FD2F-4ED7-B1DE-3D5D1D21E77A` | passed | Unsigned debug simulator build และ integration 3 tests ผ่าน: category UI, first-launch, native persistence บน iPhone 18 Pro / iOS 27.0 Simulator หลังแก้ RG20 |
| รอบ 3: Android — 2 ธ.ค.2026 | `dart run tool/verify.dart mobile android emulator-5554` | passed | APK debug build และ integration 3 tests ผ่านชุดเดียวกับ iOS บน sdk_gphone16k_arm64 / Android 17 emulator ที่เปิดอยู่ ไม่ใช่ผล Android จริง |
| รอบ 3: AC26 และ regressions | Service/widget/native tests ที่ระบุใน AC26 และ RG20 | passed | Rename รักษาทุก financial field/paid state; การลบที่มี children/version/expense refs ถูกป้องกันพร้อมเหตุผล; unused delete และข้อมูลหลัง reopen ถูกต้อง RG13 immediate-back และ RG20 stale notification queue มีผล red ก่อนแก้และ green หลังแก้ |
| รอบ 3: CI definition | Workflow เรียก verifier เดียวกับ local และ native integration ทั้ง directory | partial | ไม่มี workflow changes ในรอบนี้ ยังไม่มีผล GitHub-hosted run ของโค้ดรอบ 3 ก่อนผู้ใช้ push |
| รอบ 3: เอกสารและ Git diff — 2 ธ.ค.2026 | ตรวจ links/tables/FR-AC-RG/รอบ, PRD hash, `git diff --check`, staged diff และ shared CI entrypoint | passed | 10 FR, 28 AC, 20 RG, 12 รอบ, 59 local links; PRD/schema/snapshots/dependencies คงเดิม AC26 เป็น AC เดียวที่ผ่านครบในขณะนี้ ไม่มี staged changes |

## หลักฐาน test ของรอบ 1 และส่วนที่ยังขาด

- Money tests (`test/core/domain/money_test.dart` at checkpoint `9039096`): AC23/AC25/RG09 — exact satang, explicit zero, invalid input, signed 64-bit boundaries/overflow, negative balances, formatting, equality และ arithmetic invariants ยังไม่พิสูจน์ persistence หรือฟอร์มของ feature
- Calendar/clock tests (`test/core/domain/calendar_test.dart` at checkpoint `9039096`): AC15/AC16/RG08/RG18 — strict calendar values, storage roundtrip, ข้ามปี, leap-year/century rules, day clamp และ local clock ยังไม่พิสูจน์ due dates จากบิลจริงหรือการบันทึกฐานข้อมูล
- Provider tests (`test/core/application/clock_provider_test.dart` at checkpoint `9039096`): RG18 — fresh containers ใช้ fixed dates แยกกัน default wiring ใช้ SystemClock โดยไม่ assert วันที่วันนี้จริง
- Widget tests (`test/features/summary/presentation/monthly_summary_page_test.dart` at checkpoint `9039096`): AC01/RG15/RG21 — ภาษาอังกฤษและ THB แม้อุปกรณ์ไทย เดือนจาก injected clock ยอดศูนย์ห้าช่อง empty state bootstrap และจอ 320×640 ที่ text scale 2.5 ยังไม่มีฟอร์มเพิ่มข้อมูล ตัวเลือกเดือน หรือสถานะจ่ายจริง
- Integration test (`integration_test/first_launch_test.dart` at checkpoint `9039096`): AC01 — assertion ชุดเดียวกับ widget บน Android/iOS ผ่าน UI จริงโดยใช้ fixed date; ยังไม่มี data-entry/persistence flow
- Coverage checker tests (`test/tool/coverage_gate_test.dart` at checkpoint `9039096`) และ verification step tests (`test/tool/verification_steps_test.dart` at checkpoint `9039096`): RG17 ผ่าน exact thresholds, source missing, handwritten bootstrap/UI/migrations, generated-only exclusions, duplicate LCOV records, malformed coverage, critical layer classification และคำสั่ง mobile/quality

เมื่อจบรอบ 1 ทุก product AC ยังคง planned/partial ไม่มี AC ใดผ่านครบจาก core types หรือหน้าเริ่มต้นเพียงอย่างเดียว ส่วน database isolation ของ RG18 เพิ่มในรอบ 2 ตามหลักฐานด้านล่าง

## หลักฐาน test ของรอบ 2 และส่วนที่ยังขาด

- Repository tests (`test/core/data/repositories_test.dart` at checkpoint `9039096`): 10 tests ของ CRUD/nullable-field replacement, record mapping, monthly queries, notifications หลัง commit, missing-ID errors, transaction commit/rollback และ retry หลัง failure ครอบคลุมการเปลี่ยนหลาย repositories บนฐานข้อมูลเดียว
- Schema constraint tests (`test/core/data/schema_constraints_test.dart` at checkpoint `9039096`): 14 tests กับ SQLite จริง บังคับสองระดับ/root/subcategory, amount เป็น integer ไม่ติดลบ, calendar strings, payment actual/date, installment counts/ordinals, FK/source kind/version, version overlap, unique template/month และห้ามลบ financial references
- Persistence tests (`test/core/data/persistence_test.dart` at checkpoint `9039096`): 5 tests ของ fresh database, file close/reopen ทุก field/ID/override/payment/stop/cancellation, 0.10 + 0.20 = 0.30 หลัง reopen, schema v1 เทียบ snapshot, ปฏิเสธ schema ใหม่กว่าโดยไม่ reset และ duplicate writes จากสอง real connections
- Database provider tests (`test/core/data/database_providers_test.dart` at checkpoint `9039096`): 2 tests ของ default app-support path, shared repositories/unit of work, close lifecycle และความเป็นอิสระระหว่าง provider containers/database instances
- Schema gate tests (`test/tool/check_schema_test.dart` at checkpoint `9039096`): 2 tests ของ artifact missing/extra/changed โดยรวม constraints และ recursive discovery; verification tests (`test/tool/verification_steps_test.dart` at checkpoint `9039096`) ยืนยันว่าคำสั่งหลักรัน schema check ก่อน suite/coverage
- Native database integration (`integration_test/database_test.dart` at checkpoint `9039096`): เปิด SQLite ผ่าน native assets และ path_provider, transaction fixture ที่มีทุก table, ปิด/เปิดใหม่และตรวจ snapshot เดิม, rollback แล้วข้อมูลคงเดิม ใช้ temporary test directory แยกจากข้อมูลแอป
- RG19 เคยรันทดสอบแล้วพบว่ารับ installment metadata ของรายรับผิดประเภทได้ ก่อนแก้ `expense_kind = 'installment'` เป็น null-safe comparison; regression ผ่านหลังแก้และยังอยู่ใน suite
- RG02 เพิ่ม regression ที่เคยล้มเหลวเมื่อมี existing version ID −1 แล้ว insert ด้วย auto ID: INSERT trigger ต้องตรวจทุก existing row โดยไม่อ้าง NEW.id ก่อนกำหนด ส่วน UPDATE จึงค่อยยกเว้นแถวตัวเอง Regression ผ่านหลังแก้ พร้อม regenerate snapshot/helpers ของรุ่นแรกที่ยังไม่ส่งมอบ

รอบนี้พิสูจน์ persistence/constraints เท่านั้น Stop month และ superseded versions เป็น metadata ที่บันทึกได้ ยังไม่ใช่ recurrence/scoped-edit engine; tombstones ถูกเก็บและอ่านคืน แต่ยังไม่อ้างว่าทดสอบการ generate หลังยกเลิกแล้วครบ ฟอร์ม การจ่ายผ่าน UI การสรุปเงินจริง process restart และ offline acceptance ครบ flow ยังต้องทำในรอบของแต่ละ feature

Schema version 1 เป็นรุ่นแรกและเก็บ snapshot จริง ไม่มีการอ้างว่าได้ทดสอบ upgrade จากรุ่นก่อนที่ไม่มีอยู่ RG16 จึงยัง partial และต้องเพิ่ม migration/data-integrity tests เมื่อเพิ่ม schema version ถัดไป

## หลักฐาน test ของรอบ 3 และส่วนที่ยังขาด

- Category rules (`test/features/categories/domain/category_rules_test.dart` at checkpoint `9039096`): 5 tests ของชื่อว่าง/ภาษาไทย, root required, child optional, stale/wrong-owner/root-as-child, การล้าง child เมื่อเปลี่ยน root และข้อความจาก typed failures
- Category service (`test/features/categories/application/category_service_test.dart` at checkpoint `9039096`): 6 tests กับ SQLite จริง ของ create/rename/delete, ชื่อซ้ำ/quotes, parent missing/third level, missing IDs, financial JSON เดิมหลัง rename และห้ามลบ category ที่มี children/versions/paid/cancelled entries
- Category management widgets (`test/features/categories/presentation/category_management_test.dart` at checkpoint `9039096`): 13 tests ของ navigation จาก summary, empty state, CRUD สองระดับ, validation, save/delete pending + duplicate guards, failure/retry ที่คง input/ข้อมูลเดิม, confirmation/unsaved back และจอ 320×640 ที่ text scale 2.5
- Picker widgets (`test/features/categories/presentation/category_picker_test.dart` at checkpoint `9039096`): 8 tests ของ root required/child optional, filtered children, root-change reset, malformed/stale/deleted selection, live rename, disabled fields และ loading/error ที่ต้องไม่ bypass validation รวม large-text layout
- Native category flow (`integration_test/categories_test.dart` at checkpoint `9039096`): ใช้ UI จริงสร้างและแก้ชื่อสองระดับ ปฏิเสธการลบที่มีอ้างอิง ลบ unused root และเทียบข้อมูลหลัง close/reopen DB ใน temporary directory รายการจ่ายแล้วถูก seed ผ่าน storage API เพราะ payment form ยังเป็นงานรอบ 9
- RG13 มี regression ที่เคยล้มเหลวเมื่อพิมพ์แล้วกดย้อนกลับก่อน frame ถัดไป ตรวจ controller ณ เวลา back แล้วจึงยืนยัน/ทิ้งการแก้ไข ป้องกันการออกระหว่าง save และไม่แสดง success ก่อน commit
- RG20 เคยพบใน iOS integration และทำให้ widget regression ล้มเหลวได้ก่อนแก้ โดยคิว SnackBar ของ success เก่าบัง refusal ใหม่ หลังแก้ให้ clear คิวก่อนแจ้งผลล่าสุด และมี progress ขณะ native storage pending

รอบ 3 ไม่มี schema/dependency changes รุ่น 1 และ snapshot/helpers เดิมยังตรง source/runtime FK ของ SQLite ยังมี raw-SQL guard tests เพิ่มจาก transactional preflight และ `CategoryInUse` ที่ใช้กับข้อความ UI

FR03 ในตารางรวมยัง partial เพราะเชื่อม AC03/AC04/AC25 ข้าม feature: CRUD หมวดและ picker ของรอบนี้เสร็จแยกจากการรวมยอดหมวดรอบ 8 และการใช้ picker บนฟอร์มภาระรอบ 7 RG13/RG14/RG15 ยังต้องใช้กับฟอร์มการเงินอื่นและสถานะจ่ายในรอบถัดไป

เมื่อส่งมอบแต่ละรอบให้เพิ่มวันที่ SDK/อุปกรณ์ คำสั่ง test cases ผล จำนวน tests และ coverage ที่ตรวจได้จริง สำหรับอุปกรณ์จริงบันทึก OS/device และขั้นตอนโดยไม่ใส่ข้อมูลการเงินจริง

Round 0 documentation checks ไม่เปลี่ยน product FR/AC เป็น passed ผลตรวจเอกสารให้รายงานแยกจาก application test results

## การปรับภาษาอังกฤษหลังรอบ 3 — 2 ธันวาคม 2026

เปลี่ยน PRD และ UI เป็นอังกฤษตามคำขอผู้ใช้ โดยคง THB และชื่อ/หมายเหตุ Unicode เดิม ไม่มี schema หรือ financial behavior changes ไม่เริ่มรอบ 4 และไม่เปลี่ยนสถานะ AC ที่ยังขาด feature อื่น หลักฐานรอบ 0–3 ข้างต้นเป็นประวัติของโค้ดในรอบนั้น; PRD hash เก่าไม่ใช่ hash ของฉบับอังกฤษ

- RG21 widget regression (`test/features/summary/presentation/monthly_summary_page_test.dart` at checkpoint `9039096`): จำลอง device locale `th_TH` แล้วตรวจ app/Material locale `en_US`, `Cancel`, ชื่อเดือนอังกฤษ/ปี ค.ศ., summary labels และ `THB 0.00` ทั้งห้าช่อง โดยไม่มี USD หรือหน่วยบาทภาษาไทย
- Calendar tests (`test/core/domain/calendar_test.dart` at checkpoint `9039096`): ชื่อเดือนอังกฤษครบ 12 เดือนพร้อมปี ค.ศ.; การเลื่อนเดือน leap year และ short-month rules เดิมยังผ่าน
- Category management (`test/features/categories/presentation/category_management_test.dart` at checkpoint `9039096`) และ picker (`test/features/categories/presentation/category_picker_test.dart` at checkpoint `9039096`): ปุ่ม validation, empty/loading/error/retry, confirmation, save/delete progress และ failures ใช้ข้อความอังกฤษ; ชื่อหมวดไทยยังใช้ได้ รวมถึงจอแคบที่ขยายข้อความ 2.5 เท่า
- Native first-launch assertions (`test/support/first_launch_assertions.dart` at checkpoint `9039096`) และ category integration (`integration_test/categories_test.dart` at checkpoint `9039096`): ตรวจอังกฤษ/THB และ flow ที่สร้าง/แก้ชื่อหมวดไทย โดย paid amount/date/category IDs และชื่อที่บันทึกยังตรงหลัง close/reopen

| การตรวจ | คำสั่ง/ขอบเขต | ผล | หลักฐาน |
| --- | --- | --- | --- |
| Quality | `dart run tool/verify.dart` | passed | Flutter 3.47.5 / Dart 3.13.4; format 49 files ไม่เปลี่ยน; analyzer ไม่มี issues; schema consistency ผ่าน; 104 tests ผ่าน ไม่มี skip |
| Coverage | `tool/coverage_gate.dart` | passed | Handwritten lib 664/664 = 100.00%; domain/application 164/164 = 100.00% |
| iOS | `dart run tool/verify.dart mobile ios 9DAB1A01-FFBC-4197-A202-79AB1540470A` | passed | Unsigned debug simulator build และ integration 3 tests ผ่าน บน iPhone 17 / iOS 27.0 Simulator ที่เปิดอยู่ |
| Android | `dart run tool/verify.dart mobile android emulator-5554` | passed | Debug APK build and all 3 integration tests passed on the existing sdk_gphone16k_arm64 / Android 17 emulator; this is not physical-device acceptance. |
| Documentation and scope | FR/AC/RG IDs, local links, storage/dependency diff, staged diff, and `git diff --check` | passed | 10 FR, 28 AC, 21 RG, 66 local links; English PRD and production Dart; schema/snapshots/lockfile unchanged; no staged changes. |

RG21 is verified for the screens delivered in rounds 1-3. Every future feature must retain English/THB and ship with its own tests. AC26 remains the only fully passed product acceptance criterion; financial forms and the complete MVP are still pending. GitHub-hosted CI for this commit and physical Android acceptance have not been verified in this language update. At the language-update delivery, round 4 had not started. Current round 4 evidence is recorded below.

## Round 4 evidence - 2 December 2026

- Domain tests (`test/features/recurring/domain/recurrence_engine_test.dart` at checkpoint `9039096`): 12 tests for six installments/THB 12,000, fixed/variable/salary projections, exclusive intervals and gaps, superseded revisions, stop boundaries, installment numbering after a revision, Gregorian endpoints (years 1/9999), invalid persisted inputs, overlapping revisions, due-day clamping, leap years, explicit zero, and overdue boundaries. Immutable output snapshots retain source IDs, notes, categories, and Unicode data.
- Generation/application tests (`test/features/recurring/application/plan_generation_service_test.dart` at checkpoint `9039096`): 9 tests against real SQLite. Cover 13-month backfill, one-off fixed/variable expenses and extra income, repeated and parallel calls, uniqueness across replacement revisions, retaining paid/actual-zero/override/cancelled/one-off snapshots, overdue installments not extending, rollback of all months after injected SQL failure and successful retry, isolated Riverpod containers, drafts/gaps/stopped schedules, and two independent background connections followed by file reopen.
- Shared fixture (`test/support/recurrence_fixture.dart` at checkpoint `9039096`): independent input/expected values. Rent THB 8,000, electricity estimate THB 1,500, six THB 2,000 installments, salary THB 30,000, January bonus THB 2,000, and two March one-offs. Checks every month, source counts, due dates, notes, and totals rather than deriving expected values with the engine.
- Native integration (`integration_test/recurring_test.dart` at checkpoint `9039096`): provider/service + native SQLite flow, 13-month backfill, parallel generation, six-installment end, fixed/variable one-offs, protected actual-zero/payment date/cancellation after close/reopen, and extension to a new month without reviving installments. This is a service flow on devices; financial entry forms and process-restart UI acceptance are not yet implemented.
- RG03 backfills skipped months and finds original overdue installments. RG07 covers strict due-date/month-end status in the pure rule. They remain partial for live UI updates and overdue lists in round 8. RG01/RG02/RG04 remain partial for the complete scoped-edit/reconciliation flows in round 5; existing snapshots are never overwritten by generation.
- Schema version 1, source schema, generated files, snapshots, dependencies, PRD, and English/THB UI are unchanged. The only core data-layer change is the connection-level 5-second busy timeout; it does not alter the stored database format. Android physical-device acceptance and GitHub-hosted CI for this round still require later evidence.

| Check | Command/scope | Result | Evidence |
| --- | --- | --- | --- |
| Quality | `dart run tool/verify.dart` on Flutter 3.47.5 / Dart 3.13.4 | passed | Format 56 files unchanged, analyzer no issues, schema consistency passed, 125 unit/widget/repository/tool tests passed with no skips. |
| Coverage | `tool/coverage_gate.dart` | passed | Handwritten lib 780/780 lines = 100.00%; domain/application 279/279 = 100.00%. |
| iOS | `dart run tool/verify.dart mobile ios 9DAB1A01-FFBC-4197-A202-79AB1540470A` | passed | Unsigned debug simulator build and all 4 integration tests passed: category UI, first-launch, SQLite persistence, and recurring generation on the existing iPhone 17 / iOS 27.0 Simulator. |
| Android | `dart run tool/verify.dart mobile android emulator-5554` | passed | Debug APK build and all 4 integration tests passed on the existing sdk_gphone16k_arm64 / Android 17 emulator. This does not replace physical Android acceptance. |
| Documentation and scope | FR/AC/RG ownership, links, diff and staging checks | passed | 10 FR, 28 AC, 21 RG and 84 valid local links. PRD/schema/generated files/snapshots/dependencies unchanged. No staged changes; user owns commit/push. |

Round 4 implementation and required local checks are complete. FR02/FR04/FR07/FR08/FR09 gain engine/service coverage, while AC02/AC10/AC11/AC14/AC15/AC16/AC17/AC22 remain partial for their remaining forms, scoped-edit or summary/navigation flows. AC26 is still the only fully passed product acceptance criterion. Next delivery is round 5 (history-preserving scoped edits), after the user commits/pushes and requests it.

## Round 5 evidence - 2 December 2026

- Pure planner tests (`test/features/recurring/domain/scoped_change_test.dart` at checkpoint `9039096`): 10 tests for valid selected-month requests, immutable state/impact, malformed drafts/ranges, amount/date/category validation, paid/cancelled restrictions, virtual income edits/cancellations, protected historical/superseded versions, stop boundaries, and explicit overdue retention.
- Real SQLite/application tests (`test/features/recurring/application/scoped_change_service_test.dart` at checkpoint `9039096`): 27 tests, including separate salary/expense scenarios. Verify monthly isolation, read-only previews, pre-generated future reconciliation, April 8,500 replacing June 9,000, complete protected snapshots, actual zero, received dates, stop/shorten/ordinal rules, virtual overrides/tombstones/removals, missing earlier history, stale previews after edits/category/date changes, duplicate/competing confirmations, injected update/delete failures with full rollback/retry, provider/clock injection, independent background connections, and file reopen/regeneration.
- Native integration (`integration_test/scoped_changes_test.dart` at checkpoint `9039096`): three service/native SQLite flows: income changes, expense changes, and skipped-month arrears. These supplement existing category/first-launch/persistence/generation tests; they do not claim that the future financial forms or confirmation screens already exist.
- Shared scoped fixture (`test/support/scoped_fixture.dart` at checkpoint `9039096`) uses an injected mutable local clock and isolated database inputs. No production financial data is read or modified.
- RG22 had red evidence before the fix: the stop/revise preview ended in April rather than local August, and listed zero rather than nine virtual future removals. The fix projects the old schedule, retains/materializes original overdue snapshots, includes virtual removals, and checks all materialized future months. Native and full-suite results below record the final verification.
- RG01/RG02/RG04/RG05/RG06 now have scoped service coverage; UI-specific confirmation and complete feature acceptance remain pending. No schema/dependency/PRD changes; repositories add only source-template history queries. The working tree still includes round 4 changes; no staging/commit/push is performed.

| Check | Command/scope | Result | Evidence |
| --- | --- | --- | --- |
| Quality | `dart run tool/verify.dart` on Flutter 3.47.5 / Dart 3.13.4 | passed | Format 62 files unchanged, analyzer no issues, schema consistency passed, 162 tests passed with no skips. |
| Coverage | `tool/coverage_gate.dart` | passed | Handwritten lib 1138/1138 = 100.00%; domain/application 623/623 = 100.00%. |
| iOS | `dart run tool/verify.dart mobile ios 9DAB1A01-FFBC-4197-A202-79AB1540470A` | passed | Unsigned debug simulator build and all 7 integration tests passed on the existing iPhone 17 / iOS 27.0 Simulator, including income/expense scoped changes and RG22 skipped arrears. Database close/reopen was tested, not process restart. |
| Android | `dart run tool/verify.dart mobile android emulator-5554` | passed | Debug APK build and all 7 integration tests passed on the existing sdk_gphone16k_arm64 / Android 17 emulator, including all three new scoped-change flows. Not physical-device acceptance. |
| Documentation and Git | FR/AC/RG ownership, links, storage/dependency diff, staging and whitespace | passed | 10 FR, 28 AC, 22 RG, 96 valid local links. PRD/schema/generated files/snapshots/dependencies unchanged. Round 4 work preserved; no staged changes or Git mutations. |

Round 5 implementation and required local checks are complete. RG22 is passed for the planner/service/native regression; red-before-fix evidence and final green results are recorded above. AC12-AC14 and UI-specific regressions remain partial pending their feature screens and confirmation interactions. GitHub-hosted CI for these uncommitted changes, physical Android acceptance, and complete offline process-restart UI flows remain unverified. The user owns commit boundaries for the combined round 4/5 working tree. Do not start round 6 until requested.
