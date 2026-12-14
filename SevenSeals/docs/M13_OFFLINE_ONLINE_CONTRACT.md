# M13 — Offline & Online Simulation Consistency Contract

- **Offline Mode (100% Playable Without Server)**: Local `SSNEWorldSim` runs the same domain rules, production chains, caravan states, and Scenario A–E resolutions. Offline elapsed-time catch-up on load is strictly capped at `3` in-game days (`12` phases) to prevent clock exploits.
- **Online Mode (Server-Authoritative FastAPI + SQLite WAL)**:
  - `GET /api/v1/m13/world-snapshot`: Returns authoritative clock, `snapshot_version`, 7 settlements, 4 caravans, chronicle, and resolved scenarios.
  - `POST /api/v1/m13/tick`: Bounded server simulation tick (`1..12` phases).
  - `POST /api/v1/m13/scenarios/resolve`: Authenticated, idempotent resolution (`idempotency_key` primary key in `m13_scenario_resolutions`); duplicate keys return `HTTP 409`. Rewards are computed and granted server-side via `award_combat_reward()`.
  - `POST /api/v1/m13/sync-offline`: Safe offline-to-online merge. Never overwrites newer server `snapshot_version` with stale client data, never trusts client prices/inventory, and imports only valid non-duplicate scenario completions.
