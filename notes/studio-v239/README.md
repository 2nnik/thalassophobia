# Dive Career • Studio 239

Team Create save 239 in place 133428803360145. Unpublished. Complete files for the eight scripts in this update. Add DiveCareer as a ModuleScript in ServerScriptService before the dependent scripts. Preserve unrelated work.

## Personal progression

CAREER opens in the bunker. One automatic kit alongside a trait. Player profiles keep their existing data. Initial XP is 150 per recorded return and one per 100 m of best depth for older profiles. Later XP comes from base credits earned plus order bonuses, with a new rank every 200 XP. Spending CR never lowers rank. Gear is permanent and uses earned credits. No purchase flow. Ranks 16, 31 and 61 also earn titles.

| Ability | Rank | Credits | Trigger |
|---|---:|---:|---|
| Last Breath | 1 | 0 | At 18 s oxygen, add 18 s |
| Second Wind | 2 | 100 | At 35% HP, restore 25 HP, bleeding continues |
| Black Start | 3 | 225 | At 25 battery, add 10 |
| Iron Keel | 5 | 350 | At 40 hull, add 14 without sealing damage |
| Flash Foam | 8 | 500 | Seal one ordinary crack, never a major breach |
| False Wake | 12 | 750 | At 80% pursuit, reduce by 20 points |

The last four are shared once each per ship. The first two are personal. They trigger once per dive and do not refill on respawn. The lobby flags duplicate team equipment. Abilities and order awards use server records.

## Orders

Reach 2,500 m, return through the airlock at 1,000 m or deeper, reach 5 km without a life loss over the dive, help repair damage, bring the artifact aboard, then surface alive. A settled dive reaching 1 km advances the rotation, including a loss. Meeting the current order on that dive adds 50 XP and 25 CR. The recap includes those bonuses. A shallow dive retains the order.

## Checks

26 local Lune suites on each source tree. Mocked co-op roster, profile retries, legacy migration, ownership, shared caps and campaign math. Studio Edit career-ui check uses mock players, loaded sources and a stub marketplace. No live client, real cross-server data or paid tests. Tune with actual crews before public launch.
