# TARANG69 - Project Context & Knowledge Base
> **ไฟล์สรุปบริบทโครงการสำหรับเริ่มต้นแชทใหม่ (AI Context Handoff)**  
> ปรับปรุงล่าสุด: 7 ธันวาคม 2026 | โครงการ: แอปพลิเคชันและวิดเจ็ตตารางเรียน ม.6/9 (**v2.0.0**)

---

## 1. ข้อมูลพื้นฐานโครงการ (Project Overview)
- **ชื่อโครงการ:** TARANG69 (ตารางเรียน ม.6/9)
- **เวอร์ชันปัจจุบัน:** `2.0.0` (`main` — ดีไซน์ Apple Calendar v2 HIG; ส่วนโค้ด v1.0.24 เดิมถูกเก็บแยกไว้ที่ branch `v1-legacy` และ `ux-ui-front-end-audit` ที่คอมมิต `fa8c6ce`)
- **กลุ่มผู้ใช้งาน:** นักเรียนและคุณครูห้อง ม.6/9 (แผนการเรียนวิทยาศาสตร์-คณิตศาสตร์)
- **วัตถุประสงค์:** เช็กคาบเรียนปัจจุบัน คาบถัดไป ครูผู้สอน และเวลานับถอยหลังได้อย่างรวดเร็วทั้งบนหน้าเว็บ, แอปพลิเคชัน Flutter และ Android Home Screen Widget
- **GitHub Repositories:**
  - Web/PWA (ต้นแบบดีไซน์ v2): `tarang69` (`C:\Users\Advice\Desktop\project\School & Education\tarang69`)
  - Mobile App & Widget: `WE-BORED-afk/tarang69-app` (`C:\Users\Advice\Desktop\project\School & Education\tarang69_app`)
- **อุปกรณ์ทดสอบจริง:** Samsung Galaxy A51 (รหัส ADB USB: `R58N34WMCKZ`, IP Wi-Fi: `192.168.100.151`)

---

## 2. ข้อตกลงสำคัญในการพัฒนา (Crucial Development Agreements)

### กฎการสร้าง GitHub Release
1. **ห้ามสร้าง Release ใหม่โดยพลการ:** หากมีการแก้ไขโค้ดสำคัญ **ต้องสอบถามผู้ใช้ทุกครั้ง** ว่าต้องการให้ push `main` เพื่อสร้าง Release หรือไม่
2. **ไม่สร้าง Release พร่ำเพรื่อ:** ตั้งค่า `paths-ignore` ใน `.github/workflows/build-apk.yml` สำหรับ `scripts/**`, `**.md`, และ `.gitignore` เพื่อป้องกันไม่ให้เกิด Release ใหม่เวลาแก้ไขสคริปต์หรือเอกสาร
3. **การตั้งชื่อ Release และไฟล์ APK (v2.0.X):**
   - `build-apk.yml` คำนวณเลข `2.0.(github.run_number - 26)` และใช้ `versionCode = github.run_number`
   - ชื่อหัวข้อ: `TARANG69 Android APK - v2.0.X` (`tag_name: v2.0.X`)
   - ไฟล์แนบ: `tarang69-v2.0.X.apk` ควบคู่กับ `app-release.apk`

---

## 3. สถานะสถาปัตยกรรมและดีไซน์ปัจจุบัน (v2.0.0 State)

### 3.1 หน้าตาแอป Flutter (`Apple Calendar v2 HIG`)
- **Theme & Palette (`lib/theme/app_theme.dart`):**
  - `TarangPalette.light` และ `TarangPalette.dark` ถอดค่าสี 11 หมวดวิชา (`math`, `phys`, `chem`, `bio`, `eng`, `thai`, `social`, `tech`, `arts`, `activity`, `free`) ให้ตรงกับเว็บ `tarang69` v2 เป๊ะๆ พร้อมตัวเลข `tabularNumFeatures` (`FontFeature.tabularFigures()`)
- **โครงสร้างหน้าจอ (`lib/screens/home_screen.dart` & widgets):**
  - Header Bar แสดงโลโก้จริง (`assets/icons/app_icon.png`), ชื่อ `TARANG69`, badge `ม.6/9`, ตัวสลับสัปดาห์/แผนเวลา, ปุ่มสลับ Light/Dark Mode และสลับมุมมอง `รายวัน` / `สัปดาห์`
  - **NowNextBanner (`lib/widgets/now_next_banner.dart`):** การ์ดสรุปสถานะปัจจุบัน/คาบถัดไปแบบเรียลไทม์ รองรับช่วงก่อนเข้าเรียน, ระหว่างคาบ, พักเบรก/พักกลางวัน (จุดแดง + Apple Red), หลังเลิกเรียน และวันหยุดสุดสัปดาห์ (ห่อข้อความด้วย `Flexible` ป้องกัน overflow บนจอแคบ)
  - **DailyTimeline (`lib/widgets/daily_timeline.dart`):** ไทม์ไลน์แนวตั้งตามสัดส่วนเวลาจริง พร้อมเส้นแดงบอกเวลาปัจจุบัน และป้ายห้องพิเศษ (`SpecialRoomPill`) เฉพาะวิชาที่เปลี่ยนห้อง
  - **WeeklyView (`lib/widgets/weekly_view.dart`):** มุมมองสัปดาห์แบบ responsive (agenda รายวันบนมือถือ และตาราง 5 วันแบบ time-grid บนแท็บเล็ต/เดสก์ท็อป) พร้อมแตะเพื่อสลับดูรายวัน
  - **Bottom Sheets:** `SubjectDetailSheet`, `FilterBottomSheet` (`lib/widgets/schedule_sheets.dart`) และ `PlanBottomSheet` (`lib/widgets/plan_bottom_sheet.dart`)

### 3.2 ตรรกะเวลา, Schema และ Daily Bell Plan Reset
- **ข้อมูลตารางเรียน (`assets/data/schedule.json`):** ซิงก์ตรงกับโปรเจกต์เว็บ `tarang69` (มี `meta`, `categories`, `dayOrder`, `schedule` ที่มี `category`/`periodStart`/`periodEnd`/`breakKey`, และ `bellPlans` 4 แผนรวมชื่อพักเที่ยงยาวของ Plan 4)
- **TimeEngine (`lib/services/time_engine.dart`) & ScheduleService (`lib/services/schedule_service.dart`):** คำนวณ `NowNextState`, `computeDayState`, ตัวกรอง `matchesFilter`, รีเซ็ตแผนเวลาเรียนเป็น `plan1` อัตโนมัติเมื่อขึ้นวันใหม่ (`selected_plan_date`), และคง `getCurrentStatus` + `WidgetService.updateWidgetData` สำหรับเชื่อมต่อ Android Widget

### 3.3 ไอคอนแอปและ Android Home Screen Widget (v2)
- **Adaptive Icon v2:** เปลี่ยนพื้นหลังเป็น `#FFFFFF` (`ic_launcher_background`) และปรับวางโลโก้ TARANG69 ในเซฟโซนของ Android ครบทั้ง 16 ไฟล์ (`mipmap-mdpi..xxxhdpi` `ic_launcher.png` & `ic_launcher_foreground.png`, `assets/icons/app_icon.png`, `web/favicon.png`, `web/icons/Icon-*.png`)
- **Widget Design (`widget_layout.xml`, `values/colors.xml`, `values-night/colors.xml`):**
  - การ์ดขอบโค้ง `18dp` + เส้นขอบ hairline `1dp` รองรับ Light Mode (`#FFFFFF`) และ Dark Mode (`#1C1C1E`) อัตโนมัติ
  - แถบสีหมวดวิชาด้านซ้าย `4dp` (`ImageView` + `setColorFilter`) แยก 11 หมวดสี (Light/Dark), Apple Red ช่วงพัก, และสีเทากลางช่วงหลังเลิกเรียน/วันหยุด
  - ตัดอีโมจิทั้งหมดออก ใช้จุดแดง `6dp` (`widget_live_dot`) ช่วงมีคาบ/พัก, ตัวเลข `fontFeatureSettings="tnum"`, และใช้ `<ImageView>` ทำเส้นคั่น hairline (หลีกเลี่ยง `<View>` ซึ่ง Android `RemoteViews` ไม่อนุญาตให้ inflate)
  - ขนาดเริ่มต้น `3×1` และขยายแนวตั้งตาม `OPTION_APPWIDGET_MIN_HEIGHT` บน One UI (`>= 100dp` แสดง `ถัดไป`, `>= 145dp` แสดง `ต่อไปอีก`)
- **Standalone Kotlin Updates (`Tarang69WidgetProvider.kt`, `WidgetScheduleCalculator.kt`):**
  - คำนวณตาราง/พัก/วันหยุด/แผนเวลา (`resolveDailyPlanId` เช็ก `selected_plan_date`) ได้เองแม้แอปปิดอยู่ พร้อม `Chronometer` นับถอยหลังสด (fallback เป็น `TextView` เมื่อไม่มีสิทธิ์ Exact Alarm) และ `AlarmManager` ปลุกเปลี่ยนคาบ/เที่ยงคืนอัตโนมัติ

### 3.4 Signing, Git Proxy และ CI Resilience
- **Signing:** ใช้ `android/key.properties` + `upload-keystore.jks` (gitignored) ในเครื่อง และ GitHub Actions Secrets (`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`) บน CI
- **CI Maven Central Mirror:** เพิ่ม Google Maven Central mirror (`https://maven-central.storage-download.googleapis.com/maven2`) ใน `android/settings.gradle.kts` และ `android/build.gradle.kts` พร้อม retry 3 ครั้งใน `build-apk.yml` เพื่อกัน error 429 จาก `repo.maven.apache.org`
- **Git Proxy บน Windows:** ตั้งค่า `git config --global http.sslBackend openssl` เพื่อให้ Git ใช้ `GIT_SSL_CAINFO` PEM certificate ของ local sandbox proxy ได้แทน `schannel`

---

## 4. ระบบการติดตั้งลงโทรศัพท์อัตโนมัติ (`scripts/deploy_a51.ps1`)
```powershell
.\scripts\deploy_a51.ps1
# หรือระบุไฟล์ APK ในเครื่องโดยตรง:
.\scripts\deploy_a51.ps1 -ApkPath "build\app\outputs\flutter-apk\app-release.apk"
```
รองรับทั้ง Wireless ADB (ค้นหา mDNS / IP `192.168.100.151`) และ USB (`R58N34WMCKZ`), คัดลอกไฟล์สำรองเข้าโฟลเดอร์ `Download` ผ่าน MTP และเปิดแอปอัตโนมัติ

---

## 5. สถาปัตยกรรมและโครงสร้างไฟล์สำคัญ (Key Files Mapping)

```
tarang69_app/
├── assets/
│   ├── data/schedule.json             # ตารางเรียนและ Bell Plans (ซิงก์กับเว็บ tarang69)
│   └── icons/app_icon.png             # ไอคอน TARANG69 v2
├── lib/
│   ├── main.dart                      # จุดเริ่มต้นแอป + ThemeMode state
│   ├── models/schedule_model.dart     # Data Models (ScheduleData, PeriodItem, BellPlan, CategoryInfo)
│   ├── screens/home_screen.dart       # หน้าจอหลัก v2, Header, Daily/Weekly Switcher, Simulator
│   ├── services/
│   │   ├── time_engine.dart           # ตรรกะสัดส่วนเวลา, สัปดาห์, filter, Bell Plan daily reset
│   │   ├── schedule_service.dart      # โหลด/ซิงก์ schedule.json, timer, อัปเดต Widget
│   │   └── widget_service.dart        # ส่งสถานะ + selected_plan_date เข้า HomeWidget
│   ├── theme/app_theme.dart           # TarangPalette Light/Dark + 11 category color tokens
│   └── widgets/
│       ├── daily_timeline.dart        # ไทม์ไลน์แนวตั้งรายวัน + เส้นเวลาปัจจุบัน
│       ├── weekly_view.dart           # มุมมองสัปดาห์ responsive (Mobile agenda / Desktop grid)
│       ├── now_next_banner.dart       # การ์ดสถานะคาบปัจจุบัน/ถัดไป/สรุปวัน/วันหยุด
│       ├── plan_bottom_sheet.dart     # แผ่นเลือก Bell Plan 1-4
│       ├── schedule_sheets.dart       # SubjectDetailSheet + FilterBottomSheet
│       └── tarang_common.dart         # TintedAccentCard, SpecialRoomPill, CategoryDot
├── android/app/src/
│   ├── main/kotlin/com/example/tarang69/
│   │   ├── MainActivity.kt
│   │   ├── Tarang69WidgetProvider.kt  # RemoteViews Light/Dark, tint แถบสี, AlarmManager
│   │   └── WidgetScheduleCalculator.kt # คำนวณสถานะ, สีหมวดวิชา, daily plan reset ฝั่ง Kotlin
│   ├── main/res/
│   │   ├── drawable/widget_*.xml      # card bg, accent bar, live dot, countdown pills
│   │   ├── layout/widget_layout.xml   # เลย์เอาต์วิดเจ็ต 3x1 + ขยายแนวตั้ง (RemoteView tags เท่านั้น)
│   │   ├── values/colors.xml          # สี Light Mode + ic_launcher_background (#FFFFFF)
│   │   ├── values-night/colors.xml    # สี Dark Mode ของวิดเจ็ต
│   │   └── xml/tarang69_widget_info.xml
│   └── test/kotlin/com/example/tarang69/
│       └── WidgetScheduleCalculatorTest.kt # JUnit4 tests (ตาราง, สี, plan reset, RemoteView tags)
├── test/
│   ├── schedule_test.dart             # Unit tests สำหรับ ScheduleService & TimeEngine
│   └── widget_test.dart               # Widget & responsive UI tests
├── .github/workflows/build-apk.yml    # CI/CD ทดสอบ Dart/Kotlin + Build APK + Release v2.0.X
└── scripts/deploy_a51.ps1             # สคริปต์ติดตั้ง APK เข้า Samsung Galaxy A51
```

---

## 6. ลำดับเวอร์ชันล่าสุด (Release History Summary)
- **v1.0.12 - v1.0.21:** ดูรายละเอียดในประวัติคอมมิตและสาขา `v1-legacy` (ระบบ Standalone Widget, AlarmManager, Chronometer, Keystore Secrets, CI test gates)
- **v1.0.22 - v1.0.24 (`v1-legacy`, commit `fa8c6ce`):** ปรับ CI `flutter analyze --no-fatal-infos`, แก้ async banner test, และ pin Flutter `3.47.9` ให้ตรงกับ AGP `9.1.0`
- **v2.0.0 (`main`):** Redesign แอปทั้งระบบเป็นสไตล์ Apple Calendar (v2 HIG) ให้เหมือนเว็บ `tarang69` v2, รองรับ Light/Dark Mode, 11 หมวดสีวิชา, ไทม์ไลน์รายวันและมุมมองสัปดาห์, อัปเดตไอคอน Adaptive v2, Redesign Android Home Screen Widget ให้รองรับ Light/Dark + แถบสีหมวดวิชา + โครงสร้างปราศจากอีโมจิ, เก็บ v1 เดิมไว้ที่ `v1-legacy`, เพิ่ม Google Maven Central mirror บน CI และปรับเลข Release เป็นสาย `v2.0.X`
