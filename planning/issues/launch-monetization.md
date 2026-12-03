## Summary

Create the real game passes and developer products and wire their ids. Until then every Robux item shows "Not on sale yet", which is intended.

## Tasks

- [ ] Publish the experience, then create on the Creator Dashboard: VIP, Double Wing Power, Double Coins, +2 Pet Slots, Auto Train, Rainbow Wings (passes) and 100 Gems, 500 Gems, 2x Wing Power 30 min (products)
- [ ] Put each id in <code>C.GamePasses</code> / <code>C.Products</code> in <code>Config.lua</code> (never invent ids)
- [ ] Test purchases in Studio's test purchase mode, including the receipt de-duplication

## Acceptance criteria

- Buying each item grants it exactly once; passes are detected on rejoin
