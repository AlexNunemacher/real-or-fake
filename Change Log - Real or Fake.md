---
tags: [tracking]
game: "Real or Fake"
date: 2026-12-23
---
# Real or Fake: Change Log
Back to [[Game Plan]] · [[Map]] · [[Style Guide]] · [[Monetization Plan]]

_Newest first. One entry per session. "Left to do" at the bottom is always the current list._

> **Where it stands:** the plan, the look and the whole map are finished. **The game itself is not started:** no inspecting, haggling, bidding, coins, menus, saving or sounds yet.

## 2026-12-23, late evening: rare items in the plan
You asked if there will be rarer items, and who picks the items for the auction.
- [x] **Rare items** were missing in the plan. Now there are four levels: Common, Rare, Epic, Legendary, with prices, chances and how good their fakes are → [[Game Plan]], section 3
- [x] **One special place at the market stalls** holds a rarer item each day. First come, first served
- [x] **Auction rule fixed:** players put up their own items, nothing is random. Four items run, whoever waited longest goes first. That closes one of the five holes in the rules
- [x] **Numbers checked** with a small calculation: earnings stay the way they were planned
- [x] Colors for the tags → [[Style Guide]], section 3
- [x] **Your idea: a special item from the game** closes every auction. Always Rare or better, and it can be fake. The day stays 6 minutes: auction 2:55, shop time 2:35 → [[Game Plan]], section 6
- [x] **Your idea: Mythic items,** a fifth level that only the special item can bring (15% chance). Three of them at launch, one per family
- [x] **List of all 15 items** with price, look and how each fake gives itself away → [[Item List]]
- [x] **30 more items, now 45 in 10 families.** New: cars (Epic to Mythic), ducks, teddies, cameras, handheld games, watches, crowns. 21 are for launch, 24 for weekly drops
- [x] **All items now based on real collectibles,** with names that wink at the original (your wish). No real logos, brand names or exact copies

Only the plan changed. Map and scripts are the same: the board, clock and stage screen still count 4 items until step 3.

## 2026-12-23, evening: more space everywhere
Your wish: "right now the map feels cramped, expand the space between stores, the streets and all the space." Saved in three places: Roblox (version 10, still private), the place file and GitHub. The two maps were compared at the end: all 19,351 things are the same.

### Wider
- [x] **Between two shops:** 26 studs of free space, was 8
- [x] **Streets:** 26 wide, were 14
- [x] **Whole market:** 224 x 290, was 164 x 214. That is 85% more ground
- [x] **Square, terrace and auction yard** are wider too, the stalls stand further apart
- [x] **Nothing in the way:** no ropes across streets, no benches or tubs before the shop doors
- [x] **Players walk faster** (24, was 20), so the longer ways don't feel slow
- [x] **The camera starts further back** (16 studs, was 12.5), so you see more of the street

### New in the extra space
- [x] **Six gardens** between the shops, each with a small joke: a statue with only two boots, "real" grass on a roll, a stone cake. You can sit on the benches
- [x] **Stand "THROW STUFF!"** (roses, confetti, tomatoes, host the next auction) and the board **"NEXT 4 ITEMS"**. Not for sale yet, but game code can use them now
- [x] **Market map** ("you are here") and a **newspaper** beside the gate
- [x] **Pictures on the ground** fill the wide places: paint splashes, hopscotch, two chalk robots ("FIND 3 MISTAKES")
- [x] Signs on the town houses, more lamps, flags and string lights
- [x] **Bigger signs at the spawn.** On a phone their words are about twice as high as before. The first one now asks the question of the game: "REAL OR FAKE?" with BUY, CHECK, TRICK

### Checked by four fresh eyes
Four reviewers who had not built the map looked at it: one for the space, one as a new player, one for the art, one for the code. They wrote down 39 points, nearly all are fixed. The biggest ones:
- [x] Flags and lights across the streets hung in the camera. Now they mark the garden gates
- [x] The auction yard was packed. One row of 6 benches instead of 12, and only four visitors come to watch
- [x] Names now say what you do there: **Paint shop** (was Style shop), **THROW STUFF!**, **NEXT 4 ITEMS**, and OPENING SOON instead of FOR RENT
- [x] Bare corners got trees and a bench
- [x] Studs on round floors looked pressed in. Now they stick out like all others

### Tests
| Check | Result |
|---|---|
| Ways out of the map, places to get stuck | 0, with small and with big shops |
| Things in the way of walkers, flickering faces | 0 and 0 |
| Shop to the farthest bid stand | 9.3 seconds. The bell rings 15 seconds before |
| Longest walk, corner to corner | 11.5 seconds (was 9.5) |
| Camera from 27,560 positions | 2.4% of the views are covered by something |
| Speed on this PC | a steady 60 pictures a second, day and night |
| Load | at most 293 draw calls and 299,000 triangles. Our limits are 500 and 500,000 |
| Light on weak devices | right at graphics levels 1, 4, 10 and 21 |
| Phone (simulated iPhone 17 Pro) | every sign near you is readable |
| Error messages in play tests | none |
| Real phone, several real players | **not tested** |

## 2026-12-23: idea, plans, style and the whole map
Roblox version 7. The game is private: only you can open it.

### Plans
- [x] **Market research:** 926 games compared, trend video and both websites checked → [[2026-12-23 Market Research - New Game]]
- [x] **Game Plan:** rules, auction, economy, 15 building steps, two tests with real players → [[Game Plan]]
- [x] **Monetization Plan:** 6 launch offers from 29 to 299 Robux. Coins, answers and luck are never sold → [[Monetization Plan]]
- [x] **Both plans now agree.** The auction got new rules: two tool tests, a busted fake goes back to its owner, two limits on bids
- [x] **Five holes in the auction rules** found and written down with ideas (Game Plan, section 6)

### Look
- [x] **Studied the best studded maps:** six games in detail, 24 reference pictures, sizes measured → [[2026-12-23 Studded Maps Research]]
- [x] **Style Guide** for map, models and UI: ten rules, colors, letters, buttons
- [x] **Our own art:** 9 stud textures (16 materials in Studio), a day and a night sky, a floor arrow
- [x] Nothing taken from Yoink or from other games. Yoink was not touched

### The map
- [x] **8 player shops:** own color, giant item and prop, 4 roof shapes. Each one exists as a small level 1 stall and a level 2 shop, and it builds itself brick by brick
- [x] **Market square:** 6 stalls to pick stock from, a fake golden robot as fountain, a giant magnifier
- [x] **Auction:** stage with show table, two screens, REAL and FAKE stamps, 8 bid stands, benches, bell tower with a clock that works
- [x] **Arrival terrace:** first view over everything, how-to-play board, signpost, 4 leaderboards, a gate with 5 hidden mistakes. At the foot of the stairs: a giant Guidebook and a Wanted board
- [x] **More places:** style shop, Fake of the Day tent, weekly drop truck, photo spot, "NOT A" Fake Factory, waterfall, a cave for later events
- [x] **Around it:** town houses, cliffs and hills, so you never see an edge
- [x] **22 kinds of goods,** all invented, on shelves and stalls

### Life
- [x] **Three looks:** sunny day, golden light at the bell, night with lamps for the auction
- [x] **8 shopkeepers** that look at you, wave and talk. **8 visitors** that stroll around and run to the auction. 6 cardboard guests as a fake audience
- [x] **Bell:** the rooster crows and arrows on the floor lead to the stage
- [x] **Night:** a cheap fake moon comes down on ropes, price tag $5
- [x] Balloons, pigeons, a cat, a waterfall, robots on a belt, light bulbs around the sign

### For later building
- [x] **The whole map is made by 26 scripts.** One piece can be changed and rebuilt in seconds
- [x] **241 invisible markers** show the game code where things belong: shelves, bid stands, counters, cameras
- [x] **Automatic checks** for gaps, traps, flicker, blocked ways, camera views and walking times

### Tests
| Check | Result |
|---|---|
| Ways out of the map, places to get stuck | 0, with small and with big shops |
| Flickering faces | 285 found and repaired, 0 left |
| Longest walk | 9.5 seconds (goal: under 10) |
| Speed on this PC | 60 pictures a second, day and night |
| Load | about half of our own limit for draw calls, 63% for triangles |
| Light on weak devices | right at graphics levels 1, 4, 8, 10 and 21 |
| Phone (simulated iPhone 17 Pro) | every sign readable |
| Error messages in play tests | none |
| Four critics who looked for mistakes | 7.5 to 8 out of 10. Their confirmed points are fixed since then |
| Real phone, several real players | **not tested** |

### Mistakes found on the way and fixed
- You could climb on the shop roofs, fall behind the shops and be locked in there. Now closed.
- Pigeons, balloons and robots stood still, because their parts arrive late on the player's device.
- The clock did not explain itself. Now: red hand on gold = bell, purple = auction.
- Shelves and signs stood in the camera in some places. Moved, and the camera comes closer inside shops.
- White parts on the stage burned out on weak devices. The lamps are softer now and only lamps glow.
- When a player hosts the auction, the rooster was gone but still in the way. Now his spot is really free.
- Several parts of the game were in no building step: a shop for every player, buying and selling, computer bidders, two tools, the leaderboards, the Roblox page. They are in the list below now.

### Saved
| Where | What |
|---|---|
| **GitHub** (public since you changed it in the evening) | This whole folder: plans, scripts, art, pictures, the place file → [AlexNunemacher/real-or-fake](https://github.com/AlexNunemacher/real-or-fake) |
| **Roblox** (private game "Real or Fake") | The map |
| **This PC** | `Real or Fake/Studio/Real or Fake.rbxl`, the same map |

- Compared at the end: all 34 scripts and all 10,826 parts are identical in the file and in the Roblox version.
- "Data Sharing" (Roblox may train AI with your place) was on by default. It is **off** now. You can switch it on again in the Creator Hub.

---

# Left to do
## Only you can do these
- [ ] **Ask Roblox if the auction is allowed.** The text is ready in [[Monetization Plan]], section 6. Send it at [roblox.com/support](https://www.roblox.com/support). Biggest open risk, so do it first
- [ ] **Server size from 50 to 8** (8 shops, 8 bid stands). Studio: File, Experience Settings, Places. My access was not allowed to change it
- [ ] **Avatars on R15 only.** Studio: File, Experience Settings, Avatar
- [ ] **Look at the map on your phone.** First press File, Publish to Roblox in Studio: a phone shows the last *published* version, not the last saved one. The game stays private
- [ ] **Find 5 testers aged 16+** for Test 1
- [ ] **Decide if the GitHub page stays public.** It is public since you switched it, so everybody can read the plans and scripts
- [ ] Optional: a subtitle such as "Real or Fake: Auction Night". A game "[💎] Real or Fake?" with the same idea exists (0 players), so name and icon should be easy to tell apart

## The game, in this order
Numbers are the steps in the [[Game Plan]], section 12. S, M, L = small, medium, large.

- [ ] **1. Item rules** (S): robot, card, sneaker, every real and fake part written down. First version → [[Item List]], still to do: check the names and play it on paper
- [ ] **2. Inspection prototype** (M): table, magnifier, scale, stamps
- [ ] 🚦 **Test 1: is spotting fakes fun?** 5 people. If not, change the items and tools once and test again. Still not fun? Then stop
- [ ] **3. Auction prototype** (M): first close the four holes that are left in the rules, and change board, clock and stage screen from 4 to 5 items
- [ ] 🚦 **Test 2: is fooling people fun?** 4 or more people
- [ ] **4. Haggling** (M)
- [ ] **4b. Your shop** (M): every player gets a shop when joining, with the name on the sign. Pick stock at the market stalls, put it on your shelves, customers buy it
- [ ] **5. Economy** (S): prices and fake rates, run through a simulation
- [x] **6. Day clock and map**
- [ ] **7. Art test** (M): one finished item, one finished shop corner, on a phone. The shops are ready, the close-up item is missing
- [ ] **8. UI** (L): all screens in the studded style
- [ ] **9. First 5 minutes** (M), with computer bidders for the practice auction and for empty servers
- [ ] **10. Progress** (M): Eye Rank, shop levels, collection, Fake of the Day, real names on the 4 leaderboards
- [ ] **11. Saving and safety** (L)
- [ ] **12. 21 items for launch** (L): robots, cards, sneakers, cars → [[Item List]]. Every item has at least 5 kinds of fake. The last two tools must be ready by then: UV lamp and serial book
- [ ] **13. Sound** (S): bell, stamp, drum roll, crowd, water. The map is silent now
- [ ] **14. Robux shop** (S). Before anything goes on sale, finish the 7 points in the [[Monetization Plan]], section 9
- [ ] **15. Playtest and launch to 16+** (M): icon, pictures and text for the Roblox page, first weekly drop, counting the numbers from the [[Monetization Plan]], section 8. Needs Roblox's content questionnaire, only you can fill it in

## After launch
- [ ] **First update:** Color Wheel, Shop Themes, Collector Bundle (the paint shop gets its job)
- [ ] **Month 2:** gifts, private markets
- [ ] **Weekly drops:** 24 more items are already in the [[Item List]]
- [ ] **Later:** Fake Files, Wanted board, restoring items, seasons

## The map, later
- [ ] Shop levels 3 and 4: Boutique, Gallery
- [ ] Try SLIM: weak phones then see far buildings in a simple version
- [ ] Speed on a real, weak phone
- [ ] What is behind the boards in the cave (first event)
- [ ] A Christmas version, if you want one
