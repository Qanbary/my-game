# M15 — گزارش صادقانه راستی‌آزمایی و محدودیت‌ها
| بخش | برچسب وضعیت | نتیجه |
| :--- | :--- | :--- |
| تست زنده سرور M15 (`test_m15_narrative_intelligence.py`) | **SERVER TESTED / AUTOMATED TESTED** | ۶/۶ PASS (تصمیم شاخه‌ای، روابط چندبعدی، idempotency، رد تعارض 409، sync آفلاین، پایداری SQLite WAL) |
| تست‌های رگرسیون M14 / M13 / M8 | **SERVER TESTED / AUTOMATED TESTED** | ۱۹/۱۹ PASS (مجموع کل ۲۵/۲۵ تست زنده موفق) |
| پویش ایستای JSON و GDScript | **STATICALLY VERIFIED** | ۲۳/۲۳ فایل JSON معتبر؛ ۰ تابع تعریف‌نشده و ۰ فراخوانی نامعتبر |
| اجرای عملی در Godot 4.7.2 روی گوشی اندروید | **NOT VERIFIED** | نیازمند اجرای واقعی توسط مالک پس از همگام‌سازی FolderSync |
| تایید نهایی کیفیت توسط مالک | **OWNER ACCEPTED PENDING** | در انتظار بازبینی و تجربه واقعی روی دستگاه |
