# M15 — معماری یکپارچه هوش روایی، تصمیمات و پیامدها
- **بدون تکرار سرویس:** کل منطق روایت، ارزیاب شرط (`evaluate_condition`)، موتور پیامد فوری/تأخیری (`apply_dialogue_choice`, `trigger_delayed_consequences_for_region`)، روابط چندبعدی و اکتشاف محیطی روی `SSNEQuestSystem` توسعه یافت.
- **مهاجرت امن ذخیره (`SAVE_VERSION` 5 → 6):** ذخیره‌های قدیمی (v1 تا v5) بدون حذف پیشرفت و با پشتیبان خودکار به نسخه ۶ ارتقا می‌یابند.
- **یکپارچگی با M13 و M14:** تصمیمات روایی مستقیماً امنیت منطقه‌ای M13، اعتبار جناح‌ها و منبع تمرکز (`Focus`) و قفل `SEAL-MEMORY` در M14 را مصرف و تغییر می‌دهند.
- **همگام‌سازی آنلاین و آفلاین:** جداول `m15_narrative_state` و `m15_decision_ledger` در SQLite WAL و اندپوینت‌های `GET /api/v1/m15/narrative-state/{char_id}`، `POST /api/v1/m15/decisions/commit` (با رد تعارض `409`) و `POST /api/v1/m15/sync-offline`.
