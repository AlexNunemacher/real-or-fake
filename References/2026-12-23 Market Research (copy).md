---
tags: [research, new-game]
date: 2026-12-23
status: copy for GitHub
---
# Market Research: the next game (2026-12-23)
Back to [[Game Plan]]

> **This is a copy,** so the GitHub repo has everything about this game. The original is [[2026-12-23 Market Research - New Game]] in the folder `New Game Ideas`. Change that one, not this one.

## Short answer
1. **Best pick: a "Real or Fake?" shop game** (shop / flipping market).
2. **Higher ceiling, harder build: a game where you attack the towers** (strategy market).
3. **Small and cheap: Marching Band** (music market).
4. **Animal Tower, my earlier pick, drops out.** Its market is the most overcrowded one.

## Where the numbers come from
- **Roblox's own charts**, pulled 2026-12-23 about 12:30: 926 games with players, age and genre. "Earning place" = Roblox's Top Earning chart (Robux spent in the last 7 days).
- **profitable.app** free pages. Its revenue is **estimated from visits only**, so it is good for size, bad for profit. Its time filter is paid, so trends come from elsewhere.
- **romarket.app** public API: 826 games for sale. Its seller-shared revenue may not be used by AI tools, so it is left out here.
- **ROLearn** for growth (average players, May to Nov 2026).
- **Statroblox** for Robux per visit: Top Earning games only, small samples. Smaller games earn about half.

## Markets compared
| Market | Growth May-Nov | Robux per visit | Room | Verdict |
|---|---|---|---|---|
| **Strategy / tower defense** | +83% | 1.47 | 450 tower defense games, but the top 10 strategy games hold 66% of players | ⭐ best earner we can build |
| **Shops, flipping, cozy jobs** (inside Tycoon) | Tycoon +50% | 1.20 | Tycoon is crowded (8,000 games), good shop themes are not | ⭐ best fit |
| Vehicle sims | +107% | not found | no game over 5% | growing, hard physics |
| Physics / ragdoll | 6.3x | not found | 600 new "ragdoll" titles in 90 days | players yes, money no |
| Survival / horror | +43% | 0.61 | crowded | players yes, money low |
| RPG / anime | -26% | 2.42 | big teams | earns most, too big for us |
| Obby | tower obby -27% | 0.36 | crowded | skip |
| Animal / egg collecting | part of Tycoon | 1.20 | 559 new "for animals" titles in 90 days | overcrowded |
| Music / rhythm | not measured | not found | 57 games | small, but earns above its size |

Sources: [ROLearn growth](https://rolearn.dev/trend-reports/genre-shift-2026-predictions/) · [ROLearn concentration](https://rolearn.dev/insights/unsaturated-roblox-game-genres-2026/) · [Statroblox](https://statroblox.com/tools/roblox-revenue-calculator) · [profitable.app](https://profitable.app/roblox/genres?level=sub) · [RoStats titles](https://rostats.io/analyze?terms=for+animals)

**Conflict:** Roblox says RPG, action and shooter grew fastest by playtime in 2026 ([Replay](https://about.roblox.com/newsroom/2026/12/the-2026-roblox-replay-what-players-searched-wore-and-watched-and-what-comes-next)). ROLearn has RPG falling. They measure different things.

## Small new games that earn above their size
| Game | Age | Players | Place by players (of 926) | Earning place |
|---|---|---|---|---|
| Flip for Profit | 32 days | 20.6K | 103 | **45** |
| Jazz Band Simulator | 24 days | 9.4K | 216 | **88** |
| Reverse Tower Defense | 21 days | 46.8K | 48 | 54 |
| Thrift Off! | 23 days | 87.8K | 24 | 70 |

**Popular but not in the Top Earning chart:** Hyper Realistic Ragdoll (135K), THE BLEAK (74K), Skinwalker (58K), Crash Down a Hill (50K).

## Warnings from the data
- **Hits fade.** Charting games with 10K+ players: 51 are 31-60 days old, 15 are 61-90, only 5 are 91-120. (Charts favor new games, so this overstates it a bit.)
- **Copycats die.** Half of the 826 games for sale on Romarket are simulators, and about 85% of all listings showed zero players.
- **New games start at 16+.** Under-16s can join only after 100 plays by "highly engaged" 16+ players in 60 days, plus ID check, 2FA and a fee or subscription ([Roblox](https://create.roblox.com/docs/production/publishing/kids-and-select)). So the game must also be fun for a 16-year-old. Same rule as Yoink.
- **Money is small at first.** 1.20 Robux x $0.0038 = about **$4,500 per million visits** for a Top Earning tycoon, maybe half that for a normal game.

---

## Idea 1 ⭐ Real or Fake? (shop / flipping)
**Pitch:** You run a collectibles shop. Customers bring treasures. Some are fake. Inspect, haggle, sell, and don't get tricked.

- **Demand:** Probably Stolen on Steam hit [186,095 players on Nov 8](https://steamranker.com/game/4348910/probably-stolen-cyberpunk-shopkeeper-sim). On Roblox, Thrift Off! and Flip for Profit prove buying and selling is hot.
- **Gap, corrected later the same day:** smaller than first thought. About ten pawn-shop games already do "inspect, spot fakes, haggle", and nearly all have 0-100 players. The open part is **players fooling each other**. See [[Game Plan]].
- **Loop:** customer arrives → inspect (magnifier, UV light, scale) → offer a price → sell or display → better shop, rarer items, trickier fakes.
- **Hook for clips:** a million-coin item turns out to be a fake because of one wrong eye.
- **With friends:** run one shop together, plus a **Bluff Table**: show another player an item, they say real or fake. No betting, just points and titles.
- **Reason to return:** daily customers, a collection book, weekly new fakes, a shop rank.
- **Sells:** VIP, extra display shelves, faster customers, shop themes, tool skins. No paid luck, so no paid random item rules.
- **What we reuse:** nothing. (My first idea was to use the Yoink critters and menus. Decided later the same day: everything is made new.)
- **Smallest version:** 1 shop, 12 items, 3 tools, 5 kinds of fake, haggling, 1 upgrade path, saving.
- **Hardest part:** enough kinds of fakes. Build them from parts (wrong color, wrong label, wrong weight, missing stitch) so they mix.
- **Risks:** the small rivals may be small because the idea is hard to make fun. No real brands, no crime theme.
- **Test:** 5 people aged 16+ inspect 20 items. If they don't ask for more, stop.

## Idea 2: Attack the towers (strategy)
**Pitch:** Build a critter army and break into forts **other players designed**.

- **Demand:** Reverse Tower Defense reached 46.8K players in 21 days at 92%. Build an Army! has 20K at 98%. Roblox's 2027 Incubator lists strategy as [underrepresented for 18+](https://devforum.roblox.com/t/apply-now-build-novel-games-for-18-players-with-the-2027-roblox-incubator/4984934).
- **Gap:** one big "reverse" game. In search, base-raiding games were mostly small Brainrot copies.
- **New part:** player-made forts mean endless levels. You earn while others fail your fort.
- **Sells:** x2 gold, speed, army slots, VIP, fort themes.
- **Reuse:** all Yoink critter models as units.
- **Hardest part:** balance, and fort checks so nobody makes an unbeatable one. Several times the work of Idea 1.

## Idea 3: Marching Band (music)
**Pitch:** Play your instrument on the beat **while** marching in formation through a parade.

- **Demand:** Jazz Band Simulator is in Top Earning with only 9.4K players, selling three passes at 89-119 Robux.
- **Gap:** Marching Band: Rehearsal Site (1,283), Marching Band Simulator (about 150).
- **Hardest part:** timing on phones, and enough songs. Old marches are often public domain, but each recording needs its own rights.
- **Risk:** close to the Jazz and Orchestra games, so it can look like a copy.

## Idea 4: Muddy pet wash (cleaning)
- **Demand:** Clean a Pool! has 28.8K players, but isn't in Top Earning.
- **Gap:** My Dog Salon (56), My Pet Salon (22). Pet Store Tycoon has 2.1K.
- Easiest build, weakest money. A good practice project.

## Skip
- **Animal Tower:** nobody owns it, but it sits in the crowded animal-collecting market.
- **Raccoon co-op burglary:** Sneaky Thief already has 40K and isn't in Top Earning.
- **Rarest-answer party games:** the current ones have 51-65% likes.

## Not checked
- Whether these ideas are fun. Only a prototype tells us.
- Christmas week pushes player counts up. Re-check the top two in mid-January.
- Roblox search shows about 40 games per search, so a small rival could be missed.
