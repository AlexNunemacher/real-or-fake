---
tags: [tracking]
game: "Real or Fake"
date: 2026-12-25
---
# Real or Fake: Change Log
Back to [[Game Plan]] · [[Map]] · [[Style Guide]] · [[Monetization Plan]]

_Newest first. One entry per session. "Left to do" at the bottom is always the current list._

> **Where it stands (2026-12-25, night):** the whole game runs, from the first customer to the auction. Everything has the same studs, all tests pass, and the finished game is in your private Roblox version. Nothing is public and nothing is on sale. Next: tutorial, player retention, sound.

## 2026-12-25, day and evening: the whole game runs, one stud look for everything
You asked for safe testing, the missing pieces, the same studs everywhere, smaller windows when you inspect something, and everything that was left on the list.

### Play it
- [x] **The game code is in the place and a whole day was played:** first customer, haggling, shelf, stalls, tools, Fake of the Day, bell, auction, results, bigger shop. On the computer, and the main windows at phone size too
- [x] **All windows are there:** counter, look, my items, one item, tonight, auction, bigger shop, Guidebook, tools, Fake of the Day, travel map, results, settings, Robux shop
- [x] **Eight players over several days** are played by a test: nobody loses or doubles an item or a coin

### The same studs everywhere
- [x] **Map:** walls, floors, signs, price tags and trims have studs that fit. Before, 6,981 of 11,234 parts had none. Now it is 319 of 11,193, and those are letters, faces and glass
- [x] **All 47 collectibles** have the same studs as the houses, on every face. Smooth on purpose: glass, lenses, clock faces, screens, eyes and printed words, so you can read them. All 1,749 new shapes are uploaded
- [x] **Every window** shows them too
- [x] The places where the Guidebook points ("look here") were measured again for all 47

### Inspecting
- [x] **Smaller windows, bigger middle.** The item is always as big as the free space allows, on every screen. It never hides behind a window again

### Bigger shops
- [x] **Level 3, the Boutique** (15,000 coins): a fashion house with balconies and a steep roof. 12 shelf places, 3 show stands
- [x] **Level 4, the Gallery** (60,000 coins): a little museum with marble columns and a dome. 16 shelf places, 4 show stands
- [x] **Precious things wait longer** for a buyer in a bigger shop. Who does not want to wait goes to the auction. Without this a big shop earned too much

### Robux shop (built, nothing is on sale)
- [x] **All nine offers work:** throws, Grand Opening Kit, Seller Lines, three stamp effects, host a show, Gold Card. Never coins, never answers → [[Monetization Plan]]
- [x] They say SOON! until the passes and products exist at Roblox

### Weekly drops and the Roblox page
- [x] **Four drops are ready:** teddies, cameras, watches, crowns (17 items). You write a date into one line, the rest happens by itself on every server
- [x] **Name, text and picture plan** for the page → [[Roblox Page]]

### Plan and game compared
Fresh readers put every promise of the plan beside the finished game. What was missing is in now:
- [x] **Every new Eye Rank** gives the frame of your stamp a new color, for free
- [x] **The Guidebook** also counts real things you win or sell at the auction, and tells you when a new one gets in. Last goal in the game: find all collectibles
- [x] **A fake on your show stand** tells everybody how many people it fooled
- [x] **The board at the stage** shows all five things of the evening. The paint shop and the Wanted board say SOON!
- [x] **A small check on players who are never wrong.** It only sends you a number
- [x] **The plans say what the game really does,** also the text for Roblox about the auction. Please read that one again before you send it

### Mistakes found and fixed
- [x] **Two memory eaters.** One test ran in an endless loop until Studio had 13.7 GB. That is very likely what crashed the PC in the night. In the evening Studio's own script checker never finished one of our files and took up to 34 GB. Both are cured, and there is a tool that finds such files
- [x] **A review of the whole game** by fresh readers found about 40 real mistakes. The worst ones: buying a thing nobody had seen by tapping twice, coming too late to an own auction, paying for a bigger shop that was not built yet. All are fixed and most have a test

### Tests
- [x] **All 42 tests pass** (818 checks), one after the other in the finished place
- [x] **The whole map is checked:** no way out, no spot where you get stuck, nothing in the way, nothing flickers
- [x] **Played by hand** on the computer, and the main windows at the size of an iPhone 16. No errors
- [x] **Speed:** the heaviest view needs 433,000 of our limit of 500,000 triangles, and this PC shows a steady 60 pictures a second
- [ ] **Not good enough yet:** when all eight players own the biggest shop and it is full of goods, it is 600,000. Fine on this PC, not tested on a weak phone → [[Map]], section 5

| Where | What is in it |
|---|---|
| **This PC** and `Studio/Real or Fake.rbxl` | Everything |
| **GitHub** | Everything in this folder, except the item photos and [[Item Sources]] (on purpose) |
| **Roblox** (private) | The finished game. Compared piece by piece with the file: all the same (version 40). **Not published,** so nobody can see it, your phone neither |
| **GitHub, second private repo** `roblox-notes` | All other notes of the vault |

## 2026-12-25, morning: everything saved after a crash, new plan
The PC crashed at about 2:34 AM while the game code was being tested. It is the same crash code (0xD1) as on 2026-12-16, when the old storage driver was the reason. Studio was using more and more memory right before it, which means a lot of work for the drive. So that is probably what started it, but it is not proven.
- [x] **Nothing in the files is broken.** The 16 files that were not on GitHub yet are there now
- [x] **The Roblox version is complete:** map and all items are there, saved again as version 32. Its scripts were compared with this folder: all the same, except three small changes and two new files that belong to the game code
- [x] **"Left to do" is rewritten.** The game code is much further than the old list said

| Where | What is in it |
|---|---|
| **This PC** | Everything |
| **GitHub** | Everything in this folder, except the item photos and [[Item Sources]] (on purpose) |
| **Roblox** (private) and `Studio/Real or Fake.rbxl` | Map and items. **Not the game code yet,** because it has never run as a whole |

## 2026-12-24: 47 real collectibles, built from photos
You sent two pictures (a two-blue hypercar and a watch with a wave dial) and asked for real photos, studded but half realistic models, and small movements.

![[All items in motion.mp4]]

All of them in one picture: ![[All Items.jpg]]

### The shapes are on Roblox
The curved parts of the models (a car body, a duck, a crown) are drawn by code, and only Roblox can store them. After your OK for the screen **all of them are uploaded: 2,353 drawings.** It cost nothing.
- [x] **Every single one checked:** loaded back from Roblox and compared with its drawing, 2,353 of 2,353 are the same
- [x] **Both copies are built with them,** your private Roblox version and the place file. The models now stay when you press Play and when you close and open the place
- [x] **The running game is tested with the real shapes:** every item with every mix of mistakes, speed by day and by night (numbers below)

### Mistakes found in the running game, all fixed
- [x] **The game's own code could not build a single item.** Only my test tool could, because it is allowed more. Now the test is written like real game code, and everything works
- [x] **Items came too late.** Small copies for shelves took up to 1.4 seconds each, big ones up to half a second. Now all 47 small copies together take 0.07 seconds, and a big item about 0.005
- [x] **Fakes on a shelf looked real.** Now you can see a wrong color there too
- [x] **Some fakes on a shelf showed the wrong mistake.** My short mark for a mistake was its first two letters, and "**co**unt" and "**co**lor" got the same one. So a fake with a wrong *number* of parts had a wrong *color* on the shelf, and some with a wrong color looked real. 188 of 705 mixtures were wrong. Now every mistake has its own mark, and a new check builds every mixture of every item and compares them
- [x] **The fake Floaty '92 could not appear,** and later its studs were wrong. It has its own shapes now
- [x] **Studs were cut off at the edges** of many big models. Now every big model has studs in exactly its size
- [x] **Words hovered a little** in front of their plates. Now all 165 sit on them
- [x] **Tiny cracks and spots** on six cars and one watch are closed. A new tool looks for such places by itself
- [x] **The glass stand of the Nine Dragon Crown** hid the flaps behind it. Now you see them
- [x] **Some moving pieces dipped into others** at the end of their way: name tags into a head, watch hands into the magnifier, lace ends into their metal rings, the teeth of Grimjaw into each other, the tail of the Bugnotti Noir into the car. All 397 moving pieces are measured at both ends now, and 13 items got a new way. A second new tool does this by itself
- [x] **Flaws you only see from close up.** Five fresh viewers marked 217 places on all 47 items, I looked at every one. Most are fine from near by, about 20 were real and are fixed. For example: two fins hid the exhaust pipes you have to count on the Bugnotti Noir, the words beside the keys of the Game & Clock were half covered, the day numbers on the Patrick Grandmaster ran into each other, the seat belts of the Manxter ended in the air
- [x] **The Build-It Bear** got sewn pads on its paws, like the ones on its feet

### The models
- [x] **All 47 items are built, each one from photos of the real thing.** 2 to 7 photos per item, measured first, then built
- [x] **The two from your pictures are new in the list:** Bugnotti Charon (Cars, Legendary) and Grand Sekai (Watches, Epic)
- [x] **Studs on most of the surface,** smooth glass, dials, lamps and edges, so you know at once which real thing it is
- [x] **Every item moves a little:** watch hands glide, wheels steer, teddies nod, wings flap, lamps glow. 397 moving pieces in all, the list is in the [[Item List]], section 3
- [x] **Every item has a fake** with four mistakes you can see: count, color, name, print or seams. Three more (weight, UV, serial) come with the game code → [[Item List]]
- [x] **Checked by fresh eyes:** somebody who had not built the model put it beside the photo and wrote down every difference. 512 points, nearly all are fixed. About 40 were solved in another way or stay on purpose, for example screws bigger than on the photo, so that you can count them
- [x] **No real logos, brand names or characters.** Signs, prints and creatures are our own

| Pictures | |
|---|---|
| ![[Items Robots.jpg\|400]] | ![[Items Cards.jpg\|400]] |
| ![[Items Sneakers.jpg\|400]] | ![[Items Ducks.jpg\|400]] |
| ![[Items Teddies.jpg\|400]] | ![[Items Cameras.jpg\|400]] |
| ![[Items Handheld games.jpg\|400]] | ![[Items Watches.jpg\|400]] |
| ![[Items Crowns.jpg\|400]] | |

**New: every item beside its fake** with all four mistakes. All ten pictures are in the [[Item List]], section 2:

![[Real or fake Cards.jpg|400]] ![[Real or fake Handheld games.jpg|400]]

### In the market
- [x] **Shops, stalls and roofs show the real items** instead of simple stand-ins. Every shop has the family of its theme, and a car or a watch on the stand. Every one of the 47 stands somewhere in the market
- [x] **Four stalls show a real one beside its fake:** Boltbot, Sky Hoopster 1, Theodore 1902 and Bleepo. See if you find the mistakes
- [x] **Six show windows beside the stage** hold the six Mythics

![[30 Show windows with the Mythics.jpg|400]] ![[32 All eight shops inside.jpg|400]]
- [x] **The fountain statue** is now a Golden Boltbot, still only painted
- [x] **Fake of the Day** is Captain Duckworth, with two mistakes
- [x] **Light for phones:** from far away every item turns into one simple piece. You don't see the change, but the device has less than half the work
- [x] `ServerStorage.Collectibles` holds one finished copy of every item, to look at or to drag into the map

### Tests
| Check | Result |
|---|---|
| Items on the map that move, in the running game | 106 of 106 |
| Moving pieces of the 47 big models, each one watched | 397 of 397 |
| Items that turn into the simple copy from far away | 105 of 105 |
| Ways out of the map, places to get stuck, things in the way, flickering faces | 0, 0, 0 and 0 |
| Items built in the running game by real game code | all 47 with every mix of mistakes, big and small: 1,551 built and compared, 0 wrong. Every mistake shows where it should and nowhere else |
| Speed on this PC, with the real shapes | a steady 60 pictures a second in the running game, in eight places, day and night |
| Load | at most 405 draw calls and 425,000 triangles. Our limits are 500 and 500,000 |
| Moving pieces that sink into something you can see, all 47 items and their fakes | 0 |
| The 188 mistakes you can see, compared with the [[Item List]] by five fresh viewers | all as written. One line of the list was wrong and is corrected (Aibark) |
| Error messages in play tests | none |
| Both copies compared | all 26,077 things are the same |
| Real phone, several real players | **not tested** |

### Good to know
- Your Roblox account now holds 2,503 small shapes named "RoF ...". **Please do not delete them,** the items would lose their form. (173 of them are older versions that nothing uses any more)
- When a model is changed later, only its new shapes have to be uploaded. That takes seconds
- On a shelf you can only see a wrong color. All other mistakes show on the big model on the inspection table. Only the pairs at the stalls show them in small
- The photos belong to other people, so they stay on this PC only: `References/Item Photos`. Which real thing an item comes from is in `Item Sources.md`, also only here
- The new names are **not checked by a lawyer.** The closest to a real brand are Tamagotcha, Mustank, Timberlog, Rolls-Choice Zero, Hasselblast, Rolliflip, Nite Mag and Rollo Submarino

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
Rewritten 2026-12-25, at night. "Step" is the number in the [[Game Plan]], section 12.

## Only you can do these
- [ ] **Ask Roblox if the auction is allowed.** The text is ready in [[Monetization Plan]], section 6. Send it at [roblox.com/support](https://www.roblox.com/support). Biggest open risk, and an answer can take days, so send it before anything else
- [ ] **Find 5 testers aged 16+.** Needed for "Is it fun?". At least 4 of them should be online at the same time for Test 2
- [ ] **Server size to 8** (8 shops, 8 bid stands). Studio: File, Experience Settings, Places. My access was not allowed to change it
- [ ] **Avatars on R15 only.** Studio: File, Experience Settings, Avatar
- [ ] **Decide if the GitHub page stays public.** Everybody can read the plans and scripts there, also how the fakes are made
- [ ] **Look at the game on your phone.** First press File, Publish in Studio: a phone shows the last *published* version. The game stays private as long as you never press **Continue** in that window → [[Test Day]]
- [ ] **Say yes to the 5 passes and 4 products** of the Robux shop. Roblox never lets anybody delete them, so I don't create them without you
- [ ] **Dates for the first weekly drops,** when you know the launch day
- [ ] Optional: a subtitle such as "Real or Fake? Auction Night", because a game "[💎] Real or Fake?" exists (0 players)

## What the game can do
| Part | Step | State |
|---|---|---|
| Items and fakes, haggling, customers, shelves, stalls | 1, 4, 4b | works, tested, played |
| Saving, coins, no lost or copied items | 11 | works, tested |
| Auction with computer bidders and players | 3 | works, tested, played |
| Eye Rank, Fake of the Day, leaderboards, first day | 9, 10 | works, tested, played |
| Four shop buildings per player | 4b | works, tested, played |
| All windows | 8 | work, tested, played |
| Robux shop | 14 | works, tested. Nothing is on sale yet |
| Weekly drops | 12, 15 | ready, no date yet |
| Sounds | 13 | in the game, but nobody has listened to them critically |

## The plan, in this order
**Next, as you said: tutorial, player retention, sound.**
- [ ] **Tutorial:** a new player catches a fake within 60 seconds, without help (step 9). A test already plays the whole first day by following the hand (`FirstDay_Test`)
- [ ] **Player retention:** reasons to come back tomorrow
- [ ] **Sound:** the reveal feels great with your eyes closed (step 13)

**Is it fun?** Nothing big is added before both tests with real people.
- [ ] 🚦 **Test 1: spotting fakes.** 5 people, 20 items each. Goal: right calls rise from about 55% to 75%, and 4 of 5 want more. If not, change items and tools once and test again. Still not fun? Then stop
- [ ] 🚦 **Test 2: fooling people.** 4 or more people. Goal: 30-60% of fakes get sold, and most want another round. If not, don't build the plain shop version
- [ ] Prices and fake rates, with the numbers from the tests (step 5)
- [ ] Look and speed on a real, weak phone (step 7). First suspect: eight big shops full of goods. The way out is known: hide the goods in shops that are far away

**Launch to 16+**
- [ ] The 7 points in the [[Monetization Plan]], section 9 (step 14)
- [ ] Have the item names and the shapes of cars, shoes and watches checked. Closest to real brands: Tamagotcha, Mustank, Timberlog, Rolls-Choice Zero, Hasselblast, Rolliflip, Nite Mag, Rollo Submarino
- [ ] **Icon and five pictures** for the page → [[Roblox Page]]. Not made yet. New pictures for these notes are missing too: many still show the look of 2026-12-24
- [ ] **You:** Roblox's content questionnaire, and the final yes to go public

## After launch
- [ ] **Look at the numbers** from the [[Monetization Plan]], section 8. The game counts them already
- [ ] **First update:** Color Wheel, Shop Themes, Collector Bundle (the paint shop gets its job), Wanted board
- [ ] **Month 2:** gifts, private markets
- [ ] **Weekly drops:** 17 items are built and waiting → [[Item List]]
- [ ] **Later:** Fake Files, restoring items, seasons

## The map, later
- [ ] Try SLIM: weak phones then see far buildings in a simple version
- [ ] What is behind the boards in the cave (first event)
- [ ] A Christmas version, if you want one
