# M14 — معماری جامع گیم‌پلی نقش‌آفرینی، توسعه شخصیت و مبارزه
**پروژه:** هفت مُهر: خاطره زمین، آتش و فراموشی (کتاب اول)  
**موتور:** Godot 4.7.2-stable (`gl_compatibility`, Nearest-Neighbor, Orthographic 3/4 2D Y-Sorting)

## اصل همگرایی بدون تکرار سرویس
در مایلستون M14 هیچ سرویس موازی یا تکراری ساخته نشد؛ بلکه سرویس‌های موجود پروژه توسعه یافتند:
- `SSNEPlayerState` (`ssne_core/player_state/player_state_service.gd`): گسترش‌یافته به عنوان منبع مرکزی صفات، فرمول‌های مشتق شفاف (`compute_derived_stats_breakdown`), منبع تمرکز (`focus`), تقویت تجهیزات (`+1..+3`), بازآرایی کنترل‌شده (`respec_character`), الگوهای ساخت (`build_presets`), رتبه مهارت‌ها (`ability_ranks`), چارچوب هفت مُهر و مهاجرت ذخیره `SAVE_VERSION` از ۴ به ۵.
- `SSNEPlayerController` (`scripts/player/player_controller.gd`): گسترش‌یافته با ماشین وضعیت مبارزه (`CombatState`), پنجره دفع دقیق (`Parry`) + ضدحمله (`Counterattack`), ضربه سنگین (`perform_heavy_attack`), و اجرای قدرت‌های هفت مُهر (`perform_seal_ability`).
- `SSNECraftingService` (`scripts/economy/crafting_service.gd`): گسترش‌یافته با سامانه تقویت تجهیزات محدود و متعادل (`+1` آبدیده، `+2` استادکار، `+3` مُهرشاهی).
- `SSNEM14RpgHubRuntime` (`scripts/world/m14_rpg_hub_runtime.gd`): رابط موبایل‌محور راست‌به‌چپ با ۴ تب و دکمه‌های سریع نبرد، متصل‌شده از طریق `ResourceLoader.exists` در `m12_world_master.gd`.
- `Server/database.py` و `Server/main.py`: افزوده‌شدن جداول `m14_character_rpg` و `m14_action_ledger` در SQLite WAL و ۴ اندپوینت احراز هویت‌شده.
