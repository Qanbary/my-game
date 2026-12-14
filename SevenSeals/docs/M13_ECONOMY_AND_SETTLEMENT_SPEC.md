# M13 — Economy, Settlement & Caravan Simulation Spec

## Canonical Item Reuse
Zero parallel item catalogs. All storage, production chains, and caravan cargos use canonical `SSNEMerchantCatalog` IDs (`CON-DATE-BREAD`, `CON-HERB-INFUSION`, `CON-FRONTIER-SALVE`, `MAT-CLAY-TABLET`, `MAT-LINEN-CLOTH`, `MAT-LEATHER-STRAP`, `MAT-POMEGRANATE-OIL`, `MAT-BRONZE-INGOT`, `MAT-IRON-ORE`, `MAT-MOUNTAIN-HERB`, `MAT-ASH-RESIN`).

## Production Chains & Bounded Pricing
- **7 Production Chains** span `persis`, `royal_road`, `royal_court`, `red_pass`, and `nameless_ruin`.
- Disrupted/Damaged settlements (`prod_mult < 0.50`) pause production until recovered; stable/growing settlements replenish storage (capped at 30 units/item to prevent inflation).
- `SSNEWorldSim.get_region_price_multiplier()` combines base regional scarcity + settlement storage level + settlement condition + regional reputation tier, strictly clamped to `[0.72, 1.55]`.
- **Caravans (`CAR-01`..`CAR-04`)** traverse M12 routes, respect destination security thresholds, and deposit cargo directly into destination settlement storage upon `ARRIVED`.
