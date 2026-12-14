# مسیر مهاجرت دیتابیس از SQLite WAL به PostgreSQL (M8)

## چه زمانی SQLite WAL کافی است و چه زمانی باید به PostgreSQL مهاجرت کرد؟
- **SQLite WAL (فعلی با دیسک ماندگار `/var/data`):** برای تک‌نمونه (Single Instance) تا حدود ۵۰ تا ۱۵۰ بازیکن هم‌زمان، راه‌اندازی با موبایل، هزینه حداقلی و پشتیبان‌گیری ساده کاملاً مناسب است. (توجه: پلن رایگان Render دیسک ماندگار ندارد؛ برای ماندگاری واقعی روی Render باید پلن دارای Persistent Disk یا دیتابیس مدیریت‌شده PostgreSQL استفاده شود.)
- **PostgreSQL (زمان مهاجرت):** زمانی که سرور به بیش از یک نمونه (Horizontal Scaling)، بیش از ۱۵۰ بازیکن هم‌زمان با نرخ نوشتن بالا در نبرد/چت/تجارت، یا نیاز به Replication و Point-in-Time Recovery برسد.

## مراحل مهاجرت ایمن بدون حذف داده
1. یک سرویس PostgreSQL مدیریت‌شده (مثلاً Render Postgres یا Neon/Supabase) ایجاد کرده و متغیر محیطی `DATABASE_URL` را تنظیم کنید.
2. جداول موجود در `database.py` (تمامی ۱۸ جدول از `accounts` تا `world_event_rewards` و `schema_migrations`) عمداً بدون ویژگی‌های اختصاصی SQLite طراحی شده‌اند (به‌جز `PRAGMA` و `BEGIN IMMEDIATE` که در PostgreSQL معادل `BEGIN` + `SELECT ... FOR UPDATE` برای قفل اتمیک ردیف‌های تجارت است).
3. قبل از انتقال، از دیتابیس SQLite با `python3 backup_db.py` پشتیبان گرفته و با `PRAGMA wal_checkpoint(TRUNCATE)` فایل اصلی را یکپارچه کنید.
4. داده‌ها را جدول‌به‌جدول با حفظ ترتیب کلید خارجی (`accounts` -> `characters` -> `guilds` -> `guild_members` -> `region_states` -> `transaction_ledger` -> `world_events`) به PostgreSQL منتقل و مجموع موجودی سیگلوس و تعداد رکوردها را تطبیق دهید.
