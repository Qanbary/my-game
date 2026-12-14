# M14 — مهاجرت امن ذخیره (v4 → v5) و همگام‌سازی سرور
- `SAVE_VERSION` در `player_state_service.gd` از ۴ به ۵ ارتقا یافت.
- ذخیره‌های قدیمی (v1 تا v4) پیش از ارتقا به صورت خودکار پشتیبان‌گیری شده و بدون از دست رفتن پیشرفت، فیلدهای `character_origin`, `focus`, `item_improvements`, `unlocked_seals`, `active_seal_id`, `active_build_preset`, `ability_ranks` را دریافت می‌کنند.
- اندپوینت‌های سرور FastAPI + SQLite WAL:
  - `GET /api/v1/m14/character-sheet/{char_id}`
  - `POST /api/v1/m14/improve-equipment`
  - `POST /api/v1/m14/respec`
  - `POST /api/v1/m14/seals/unlock`
