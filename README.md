# TARANG69 Mobile App (Flutter & Home Screen Widget)

แอปพลิเคชันตารางเรียน ม.6/9 (**v2.0.0**) พัฒนาด้วย **Flutter** พร้อม **Android Home Screen Widget** ดีไซน์สไตล์ Apple Calendar (HIG) ที่ถอดแบบและซิงก์ข้อมูลร่วมกับเวอร์ชันเว็บ

## ฟีเจอร์หลัก (Features)
- **Apple Calendar v2 UI & Light/Dark Mode:** อินเทอร์เฟซสไตล์ Apple Calendar แยกสีวิชา 11 หมวดหมู่ รองรับทั้ง Light Mode และ Dark Mode อัตโนมัติ พร้อมตัวเลขเวลาแบบ `tabular-nums`
- **มุมมองรายวันและสัปดาห์ (`รายวัน` / `สัปดาห์`):** แสดงไทม์ไลน์แนวตั้งตามสัดส่วนเวลาจริง (proportional time-grid), เส้นแดงบอกเวลาปัจจุบัน, ตัวกรองหมวดวิชา/ห้องพิเศษ และหน้ารายละเอียดคาบเรียน
- **Home Screen Widget บน Android:** ปักหมุดบนหน้าจอโฮม ขนาดเริ่มต้น `3×1` รองรับการขยายแนวตั้ง (`3×2` / `3×3`), ปรับธีม Light/Dark อัตโนมัติ, แถบสีหมวดวิชาด้านซ้าย `4dp`, จุดแดงสถานะสด, นับถอยหลัง `Chronometer` + `AlarmManager` ทำงานอิสระแม้ปิดแอป
- **ไอคอนแอป Adaptive v2:** ไอคอนปฏิทิน TARANG69 โทน Apple Red/White ทั้งบน Android Adaptive Icon (`mipmap-*`) และ Web/PWA
- **4 Bell Plans & Auto Daily Reset:** รองรับแผนเวลาเรียนทั้ง 4 แผน พร้อมรีเซ็ตกลับเป็น `plan1` อัตโนมัติเมื่อขึ้นวันใหม่ทั้งฝั่งแอปและ Kotlin Widget
- **Single Source of Truth & Offline First:** ดึงข้อมูล `assets/data/schedule.json` ส่วนกลางจาก GitHub อัตโนมัติ และทำงานแบบออฟไลน์ผ่าน local cache & asset
- **Auto-Build Release APK (`v2.0.X`):** ระบบ GitHub Actions ตรวจสอบโค้ด ทดสอบ Dart/Kotlin และสร้างไฟล์ `.apk` อัตโนมัติเมื่อ push เข้าสาขา `main` (สาขาเวอร์ชัน v1 เดิมถูกเก็บไว้ที่ `v1-legacy`)

## วิธีติดตั้ง Widget บน Android
1. ดาวน์โหลดไฟล์ `tarang69-v2.0.X.apk` หรือ `app-release.apk` จากหน้า [Releases](https://github.com/WE-BORED-afk/tarang69-app/releases) มาติดตั้งบนมือถือ
2. เปิดแอป TARANG69 ขึ้นมาหนึ่งครั้งเพื่อให้ระบบลงทะเบียนข้อมูล (และอนุญาตสิทธิ์ Alarms & Reminders สำหรับตัวนับถอยหลังแบบเรียลไทม์บน Android 14+)
3. ไปที่หน้าจอหลัก (Home Screen) แล้วกดค้างที่พื้นที่ว่าง
4. เลือก **Widgets** > ค้นหา **ตารางเรียน ม.6/9** (`TARANG69`) > ลากมาวางและปรับขนาดได้ตามต้องการ
