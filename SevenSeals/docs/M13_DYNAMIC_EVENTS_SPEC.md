# M13 — Dynamic World Events & Integrated Scenarios (A–E)

All 5 integrated Section 19 scenarios are implemented end-to-end (client offline + server authoritative online) with explicit causes, lifecycle states (`GENERATED`, `ACTIVE`, `RESOLVED`), idempotency keys, and Chronicle records:

1. **Scenario A (`EVT-M13-CARAVAN-01` — `royal_road`)**: Interrupted Caravan (`CAR-01` delayed) → resolving escorts caravan to `ARRIVED`, replenishes bread/linen storage, shifts `royal_road` to `RECOVERING`, raises `FACTION-TRADE`, and chains `EVT-M13-REP-01`.
2. **Scenario B (`EVT-M13-WORKSHOP-01` — `persis`)**: Workshop Recovery → resolving restores clay tablet & linen production, shifts `persis` to `GROWING`, raises `FACTION-LOCAL`, and chains `EVT-M13-REP-01`.
3. **Scenario C (`EVT-M13-WILDLIFE-01` — `persis`)**: Zagros Wolf Wildlife Threat → resolving restores security (+16), returns settlement to `STABLE`, and normalizes farmer routines.
4. **Scenario D (`EVT-M13-FRONTIER-01` — `red_pass`)**: Frontier Security Raid → resolving raises security (+26), restarts `CAR-03` (`WAITING` → `TRAVELING`), replenishes garrison salves/iron, raises `FACTION-ROYAL`.
5. **Scenario E (`EVT-M13-REP-01` — `royal_court`)**: Player Reputation & Archive Access → unlocked via event chain or regional reputation ≥ 15; resolving grants `FACTION-ARCHIVE` standing and records the player in the Royal Court Chronicle.
