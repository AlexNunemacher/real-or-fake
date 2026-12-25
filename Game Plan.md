---
tags: [design, plan]
game: "Real or Fake"
date: 2026-12-23
status: map and items built, game code in progress
---
# Real or Fake: Game Plan
Back to [[Inbox]] · Why this game → [[2026-12-23 Market Research - New Game]] · **The built map → [[Map]]** · Look → [[Style Guide]] · Money → [[Monetization Plan]] · **Done and left → [[Change Log - Real or Fake]]**

> **Everything is new.** No models, UI, icons, sounds or scripts from Yoink. New place, new art style. Only the lessons carry over (section 9).

## 1. The game in one minute
**Pitch:** Run a collectibles shop. Inspect every item, catch the fakes, haggle, sell. Got fooled? **Sell the fake to another player at the auction.**

- **Players:** 8 per server, each with a shop around one market square.
- **First audience:** 16+, because Roblox opens every new game to 16+ first. Keep it Minimal or Mild so younger players can join later.
- **Session:** a market "day" lasts 6 minutes. Two or three days is a good session.

### Why the auction is in the plan
About ten Roblox pawn-shop games already do "inspect, spot fakes, haggle". Nearly all have 0-100 players (Own a Pawn Shop 77, Pawn Shop Empire 105, six others at 0). The shop alone is not enough.

| Bigger games have | Failed pawn shops | Our answer |
|---|---|---|
| Players go and **pick** their stock (Flip for Profit, Storage Hunters) | Wait at a counter | Market stalls **and** walk-in customers |
| Players **affect each other** (Thrift Off! ratings) | Mostly solo | The auction |
| Something to **keep** (closets, albums) | Stock turns into cash | Collection, Fake Files, famous fakes |
| Skill stays valuable | Some sell an X-ray pass | We never sell answers |

I found no Roblox auction with hidden fakes. Storage Hunters has "Replica" items, but they come from luck, not from spotting them.

---

## 2. One market day (6:00)
```mermaid
flowchart LR
A[Shop time 2:30] --> B[Bell 0:15] --> C[Auction 3:00] --> D[Results 0:15] --> A
```
1. **Shop time (2:30).** Serve customers, or walk to the market stalls and choose items yourself. One place there holds a rarer item each day. Put good items on your shelves.
2. **Bell (0:15).** Pick one of your own items to send to the auction.
3. **Auction (3:00).** 5 lots, 36 seconds each: 4 from players, then the special item from the game. Skipping it is fine, your shop stays open, but customers come five times slower.
4. **Results (0:15).** Sharpest Eye, Best Bluff, Biggest Bargain.

---

## 3. Inspecting (the heart of the game)
**Controls:** the item sits on a mat. Drag to turn it, tap a tool, tap a spot. Then stamp it **REAL** or **FAKE**. Aim for 10-20 seconds per item.

### What can be wrong
| # | Check | Tool | Example of a fake |
|---|---|---|---|
| 1 | Shape or count | eyes | 5 rivets instead of 6 |
| 2 | Color | eyes | wrong eye color |
| 3 | Logo or spelling | magnifier | one letter wrong |
| 4 | Stitching or print | magnifier | crooked seam, blurry dots |
| 5 | Weight | scale | 80 g instead of 120 g |
| 6 | Hidden mark | UV lamp | no glowing star |
| 7 | Serial number | serial book | number was never made |

The **Guidebook** shows what a real one looks like and its **normal price** (the bid limit uses that number). You start with the Guidebook and magnifier, and buy the other three at the TOOLS stall:

| Tool | Price | What it finds |
|---|---|---|
| Scale | $150 | a wrong weight |
| Serial book | $400 | numbers that were never made |
| UV lamp | $1,200 | the hidden mark. The only way to spot a Factory Error |

**Pointing at something that is fine** costs a heart and makes the item 15% more expensive. So tapping on everything loses money.

### Four kinds of fake
- **Lazy:** 3-4 mistakes, easy to see
- **Decent:** 2 mistakes
- **Good:** 1 mistake
- **Perfect:** only a tool can find it

**Hidden mistakes are rare on purpose.** Weight, mark and number are each wrong in only 20 to 34% of the fakes. In the first version it was much more, and one tap on the lamp found 87% of all fakes. Then nobody has to look at the items any more.

### Rare items
Every item has one of five levels. **The tag shows what the item claims to be, not if it is real.** A fake golden robot says Legendary too. That is the bait.

| Level | Tag | Normal price | Fakes | How good the fakes are | Stall | Corner Shop |
|---|---|---|---|---|---|---|
| Common | gray | 100 | 35% | mostly Lazy and Decent | 80% | 60% |
| Rare | blue | 400 | 35% | mostly Decent and Good | 18% | 30% |
| Epic | purple | 1,500 | 40% | mostly Good | 2% | 9% |
| Legendary | gold | 6,000 | 50% | Good and Perfect | never | 1% |
| **Mythic** | pink | 20,000 | 50% | Good and Perfect | never | never |

The last two columns show how often a customer brings one to a shop of that size.

- **Where they come from:** customers (a better shop gets rarer items), and **one special place at the market stalls each day**, a different one every time. First come, first served: do you check it slowly or grab it fast?
- **What you do with one:** sell it for a lot, send it to the auction, or keep it on your favorites shelf, where everybody sees it.
- **Mythic items come only from the special item at the auction** (section 6). No customer and no stall ever has one. After that, the only way to get one is from the player who owns it.
- **47 items in 10 families** are built as models, 6 of them Mythic → [[Item List]]. **30 are switched on for launch:** robots, cards, sneakers, cars, ducks and handheld games, with 4 Mythics. With only four families the stalls showed the same few things again and again. The other 17 come as weekly drops, one switch per family. The golden Boltbot from the fountain is the Legendary robot.
- **Factory Errors happen only on Common and Rare items.** At 20x, a Common one is worth more than an Epic, and a Rare one more than a Legendary. So cheap items stay exciting. About 1 in 80 customers brings one, but only when you own the UV lamp. Saying "Factory Error!" about something else costs 10% of its price, or everybody would ask about every item.
- **No green level.** Green means REAL in this game.
- **Never for Robux:** no luck, no better customers ([[Monetization Plan]], section 3).
- Prices and chances were tuned with a simulation (section 8). All numbers of the game are in one file: `Studio/Game/Shared/Config.luau`.

### Two rules that make it deep
- **Worn is not fake.** Dirt, scratches and fading lower the price, but the item is real.
- **Factory Errors.** Looks wrong, but the hidden mark is right? It is a real misprint worth **20x** (only on Common and Rare items). So never call a fake too early.

**Fair rule:** every fake a customer brings can be caught with tools you already own. And a Common or Rare fake with only one visible mistake always has a wrong UV mark. So one mistake and the right mark means: Factory Error.

### Example item: Boltbot (wind-up robot)
All 47 items with their mistakes → [[Item List]]
| | Real | Possible fakes |
|---|---|---|
| Rivets | 6 | 5 or 7 |
| Left eye | red | orange |
| Label | BOLTBOT | BOLTB0T |
| Weight | 120 g | 80 g |
| UV mark | star on left foot | none, or right foot |
| Serial | starts with B | starts with 8 |

Mixing these parts makes many different fakes from one model. This is how we avoid the "same every day" complaint players have about Probably Stolen.

---

## 4. Haggling (what you find is your weapon)
1. The seller names a price. They have **3 patience hearts** and a secret lowest price.
2. You make an offer, or **point at a flaw** you found.
   - Real flaw: the price drops.
   - Nothing there: they lose a heart, and the price goes up 15%.
3. Prove it is fake and the seller panics. Send them away for reputation and a reward (10% of the normal price), or buy the fake for almost nothing.
4. No hearts left: they walk out.
5. You said no? Then you learn if it was real. You bought it? Nobody tells you.

**Why buy a fake on purpose?** For the auction, or for your Fake Files.

## 5. Selling
- **Shelves:** three prices to tap: FAST (90%), NORMAL and SLOW (125%). Too high and it sits there. The more you have for sale, the more shoppers come.
- **Wanted board:** collectors ask for one exact item and pay extra.
- **Sold a fake by mistake?** The buyer comes back angry: refund, and you lose reputation.

---

## 6. The auction (what makes us different)
**Who picks the items? The players.** At the bell everybody may send in one of their own items, real or fake. Nothing is drawn at random. Four player items run per auction. If more are sent in, whoever waited longest goes first and the others get their item back. If fewer are sent in, the game fills the empty places with its own items.

**The special item (always last).** The game puts up a fifth item itself, and it is always Rare or better:

| Level | Chance |
|---|---|
| Rare | 30% |
| Epic | 40% |
| Legendary | 15% |
| **Mythic** (only here) | 15% |

A server sees a Mythic about every 40 minutes, and half of them are fake. All Mythics have the same chance.

- **It can be fake,** as often as other items of its level (section 3). If it were always real, there would be nothing to call.
- Its level is on the board beside the stage from the start of the day, so you can save coins for it. The limit of half your coins counts for all five lots together.
- The winner pays the game, so those coins leave the game. That helps against rising prices.
- Fooled? You own the fake and can pass it on. Busted? It is gone, because it has no owner.
- Never a Factory Error. Robux can never change what comes up.
- The chances are starting numbers for step 5.

Each lot, 36 seconds:
1. **Inspect (16s).** Everyone sees the item in plain white light. Each player gets **two tool tests**, with any tool, even one they have not earned yet. Only they see the result.
2. The seller picks a ready-made line: "Mint condition!", "Was my grandma's!", "No refunds!" No typing, so it works for players without chat.
3. Everyone secretly calls **REAL** or **FAKE**. Right calls earn Eye Points, even if you don't bid.
4. **Bid (12s).** Who bids says REAL. A bid in the last 3 seconds adds 3 seconds.
5. **Reveal (8s).** Drum roll, stamp, crowd reaction.

| Result | What happens |
|---|---|
| Real | Buyer keeps it, seller is paid |
| Fake, most people caught it | **Busted!** No sale. The fake goes back to its owner as a trophy and can never be auctioned or sold again |
| Fake, the buyer fell for it | Seller is paid. The buyer owns the fake and can try to pass it on |

**Famous fakes:** every fake remembers how many people it fooled. "This robot fooled 7 people" is a trophy worth showing in your shop.

**Keeping it friendly:**
- **A bid stops at twice the normal price** in the Guidebook. Factory Errors have the same limit, because a higher one would give the answer away.
- In one auction you can spend at most **half the coins you had at the bell**.
- Your first 3 bad buys are refunded by the game, up to $300 each.
- Items on your favorites shelf can never be sold by accident.
- Computer bidders fill up to 5 people, and at least 2 are always there. So quiet servers still work, and friends cannot agree on a cheap price.

**Why these rules:** they keep the auction a game of skill and make cheating harder → [[Monetization Plan]], section 6.

### The holes, and how they are closed (2026-12-25)
| Hole | Answer |
|---|---|
| **Real items were not worth sending.** Buyers bid less when a lot may be fake, so every lot would be a fake | The game doubles the winning bid for a real one, up to 1.3 times its worth. Once per item, and only for items from a customer or a stall |
| **Your own lot broke your row of right calls** | It counts as a right call, so sending something in never costs you |
| **Ties.** Two people bid the limit | The first one wins |
| **Everybody sees the stamp** | The same item never runs twice in one server |
| **Who pays the 3 refunds?** | The game, up to $300 each |
| **Somebody leaves in the middle** | The lot ends. The seller gets the item back, and nobody gets it for a smaller bid |

---

## 7. Growing and coming back
| Goal | What it is |
|---|---|
| **Eye Rank** | Rookie → Spotter → Appraiser → Expert → Master. Comes only from right calls. Unlocks a few looks for free |
| **Shop level** | Stall → Corner Shop → Boutique → Gallery. More shelves, richer customers and rarer items |
| **Collection** | Finish a family (every item real, a Mythic is extra) for a shop bonus |
| **Fake Files** | A second book, one page for every kind of fake you have caught |
| **Fake of the Day** | One item, the same for every player in the world, one guess. "81% were fooled today" |
| **Weekly drop** | New items or a new trick for fakes |

## 8. Money
**Full plan** (prices, rules, income, the question for Roblox) → [[Monetization Plan]]

- **One currency: coins.** Earned only, **never sold**. Used for buying items and bidding. Everything in the launch shop has a plain Robux price, so there is no second currency.
- **Why:** a stranger's fake would cost a player real money, and bought coins would win auctions. Every mystery item would also become a [paid random item](https://create.roblox.com/docs/production/monetization/paid-random-items), with odds rules and limits by country.
- **Cost of this choice:** at least 13 of the 14 games I checked sell their in-game money. My guess is that skipping it halves what the shop could earn. Plan on about 0.3 Robux per visit, roughly $1,140 per million visits.

| For sale at launch | Robux |
|---|---|
| Crowd Throws (roses, confetti, tomatoes) | 29 for 5, 119 for 25 |
| Grand Opening Kit | 49 |
| Seller Lines | 49 |
| Host the Next Auction | 59 |
| Reveal Effects (3) | 49, 79, 99 |
| Gold Card (VIP) | 299 |

**First update:** Color Wheel 149, Shop Themes 249 and 349, Collector Bundle 599.

**Never sold:** coins, 2x coins, answers, X-ray, luck, faster customers, stall restocks, extra shelves, a shop helper.

**Open risk:** Roblox has not confirmed that the auction is allowed. The question to send now is in the [[Monetization Plan]].

### Starting numbers (V = what a real item is worth)
- 35% of customer items are fake on average (by level: section 3, Rare items). A fake is worth 5% of V.
- Sellers ask about 75% of V. Good haggling gets about 60%.

| Player | Average profit per customer |
|---|---|
| Buys everything, no haggling | loses 8% of V |
| Buys everything, haggles | gains 7% of V |
| Spots every fake, haggles | gains **26% of V** |

So a sharp player earns about 4 times more than a guesser. These are paper numbers, to be tuned in step 5.

---

## 9. Lessons from Yoink
- The first win must be **guaranteed**. The first Koi could be lost.
- Hints must match the real control ("HOLD" was shown for a tap).
- Nothing should repeat a long scene. Every reveal can be skipped.
- No Robux popup in the first session.
- Always leave the player something to do right after the tutorial.
- Send only what changed to the player, never the whole save.
- The server decides everything. Never trust the player's position or timing.

## 10. How it works inside Roblox
- **The server makes each item** and keeps the answer. The player's device gets only what is visible. Weight, UV and serial results are sent only when that tool is used.
- **Cheaters** can still compare the visible parts with the Guidebook. The bid limit, and a check on players who are never wrong, keep the damage small.
- **Every item has its own ID and history** (owners, times sold, people fooled).
- **Auction safety:** the item leaves the seller's save when it is sent in. If the server crashes, it goes back by mail. No copies, no losses.
- **Roblox systems to use:** Input Action System (one setup for phone, PC and controller), PreferredInput for button hints, the new Audio API, player IDs in save keys, PolicyService (who may trade, see ads, subscribe), AnalyticsService for tutorial drop-off, ConfigService to change numbers live.
- **Avatars:** set to **R15 only** (Experience Settings, Avatar). Roblox pays the higher rate for US players aged 18+ only then.
- Read the current Roblox guides before building each step. They change often.

## 11. Look and sound (all new)
**Changed 2026-12-23:** everything is made of **studded blocks**: map, models and UI. Rules → [[Style Guide]].
- **Setting:** a sunny studded market town. The light turns golden at the bell, and the auction happens at night.
- **Items:** half-realistic models with real curves, covered with small studs. Each one is built from photos of a real collectible, and something on it always moves a little. Slightly oversized, so small mistakes can be seen on a phone.
- **UI:** chunky studded buttons and panels, plus price tags, ink stamps and receipts.
- **Signature moment:** the big **REAL / FAKE** stamp slam.
- **Brands:** every item is based on a real collectible. You recognize the shape, but name, signs and details are our own. No real brand names, logos or characters ([[Item List]], section 3). **Before the game goes public:** have the names checked, and the shapes of the cars, shoes and watches, because some makers also protect the shape.

---

## 12. Order of design
**Riskiest first.** One change, 2026-12-23: you asked for the finished map now, so step 6 is done early ([[Map]]). The two tests are still the next step, and they decide if the game is fun.

| # | Design this | Size | Done when |
|---|---|---|---|
| 1 | **Item rules:** 3 test items (robot, card, sneaker) with every real and fake part written down | S | You can play it on paper |
| 2 | **Inspection prototype:** one table, gray models, magnifier, scale, stamps | M | Works on phone and PC |
| 🚦 | **TEST 1: is spotting fun?** 5 people aged 16+, 20 items each | | Right calls rise from about 55% to 75%, and 4 of 5 want more |
| 3 | **Auction prototype:** calls, bids, reveal, still gray. Close the four holes in section 6 first. Update the map to 5 lots: clock script and clock face, the board NEXT 4 ITEMS, "ITEM 1/4" on the stage screen. The question to Roblox should already be sent by then ([[Monetization Plan]], section 6) | M | 4 people can play 10 lots |
| 🚦 | **TEST 2: is fooling people fun?** 4 or more real people | | People laugh or argue, 30-60% of fakes get sold, about half the lots are real items, most want another round |
| 4 | **Haggling:** hearts, offers, pointing at flaws | M | Finding a flaw clearly beats guessing |
| 4b | **Your shop:** every player gets a shop when joining, with the name on the sign. Pick stock at the market stalls, put it on your shelves, customers buy it | M | One full round works: buy, check, shelve, sell |
| 5 | **Economy:** prices, fake rates, shop costs, run through a simulation | S | Guessers stay poor, sharp players grow, nobody gets stuck |
| 6 | ✅ **Day clock and map:** square, 8 shops, stalls, auction stage → [[Map]] | M | Everybody reaches the auction before it starts: the bell rings 15 seconds before, the longest walk on the whole map takes 11.5. The first goal (any walk under 10 seconds) was dropped for more space |
| 7 | **Art test:** one finished item, one finished shop corner | M | You like the look on a phone |
| 8 | **UI:** inspect, haggle, auction, Guidebook, shop, collection | L | Every screen works at phone size |
| 9 | **First 5 minutes,** with **computer bidders** for the practice auction and for empty servers | M | A new player catches a fake within 60 seconds, unaided |
| 10 | **Progress:** Eye Rank, shop levels, collection, Fake of the Day, real names on the 4 leaderboards (Fake Files later) | M | There is always a next goal on screen |
| 11 | **Saving and safety:** item IDs, auction transfers, cheat checks | L | Leaving or crashing mid-auction never copies or loses an item |
| 12 | **Items for launch:** 30 items in 6 families (robots, cards, sneakers, cars, ducks, handheld games), 4 Mythics among them → [[Item List]]. 17 more are ready as four weekly drops. ✅ **The models of all 47 are finished** (2026-12-24), each with a real and a fake version. Left for this step: price, texts and serial numbers in the game. The last two tools must be ready by then: UV lamp and serial book | L | Every item has at least 5 kinds of fake |
| 13 | **Sound and effects:** stamp, drum roll, crowd | S | The reveal feels great with your eyes closed |
| 14 | **Robux shop** | S | Nothing sold gives answers or luck, and the list in the [[Monetization Plan]], section 9, is ticked off |
| 15 | **Playtest, then launch to 16+.** Also icon, pictures and text for the Roblox page, and counting the numbers from the [[Monetization Plan]], section 8 | M | No blocker bugs, first weekly drop is ready |

**If Test 1 fails:** change the items and tools once, test again, then stop.
**If Test 2 fails:** don't build the plain shop version. That is the one that keeps failing.

### The first 5 minutes (step 9)
1. **0:00** Your very first visit starts at your own counter, with a customer waiting. No menus. (After that you arrive at the gate, see [[Map]].)
2. **0:10** An obvious fake: a robot with three eyes. Stamp FAKE. Guaranteed win.
3. **0:40** A real item. Buy it, shelve it, it sells at once.
4. **1:30** A scratched but real item. Point at the scratch and the price drops.
5. **2:30** Pick one item from a market stall yourself.
6. **3:30** Your own short practice auction, against computer bidders. It doesn't wait for the market bell, because that clock is the same for everyone.
7. **5:00** You are handed a fake: "Your turn to fool them."

## 13. Smallest version worth launching
- 1 square, 8 shops, stalls and the auction
- 30 items in 6 families and 5 levels, Common to Mythic ([[Item List]]). 5 tools, all 7 checks
- Haggling, shelves, 2 shop levels, Eye Rank, Collection
- Fake of the Day
- Launch shop: Crowd Throws, Grand Opening Kit, Seller Lines, Host the Next Auction, 3 Reveal Effects, Gold Card

**First update:** Color Wheel, Shop Themes, Collector Bundle.
**Later:** Fake Files, Wanted board, restoring items, seasons, private markets.

## 14. Risks
| Risk | Plan |
|---|---|
| A brand complains about a name that is too close | Reserve names are ready ([[Item Sources]]). Names and labels stay easy to swap |
| Spotting gets boring | Fakes built from parts, Factory Errors, weekly drops |
| Players hate being fooled | Bid limit, refunds at the start, fakes become trophies |
| Empty servers at launch | Computer bidders |
| Too small to see on a phone | Big items, zoom, phone test in step 2 |
| Someone copies it | Launch small and update weekly |
| Pawn Shop Empire takes off first | It is 19 days old and got most of its players in the last day. Check it weekly |
| Roblox says no to the auction | Ask before building it. A softer version is ready in the [[Monetization Plan]], section 6 |
| Rating questions | Bidding uses earned coins only. A 16+ launch asks only one question. The gambling question comes with the full form, before younger players may join |

## 15. Open questions for you
- [x] Is the auction in? **Yes, it stays** (decided 2026-12-23).
- [x] Name: **Real or Fake** stays (decided 2026-12-23). Good to know: a game called "[💎] Real or Fake?" is already on Roblox, with 0 players.
- [ ] Who can be the 5 testers aged 16+?

## Sources
- Probably Stolen: [TheGamer](https://www.thegamer.com/probably-stolen-beginner-tips-tricks-guide/) · [KeenGamer](https://www.keengamer.com/articles/guides/probably-stolen-complete-walkthrough-beginner-tips/) · [Steam: "Everything feels the same"](https://steamcommunity.com/app/4348910/discussions/0/573807265645110588/)
- [Flip for Profit inspecting](https://flipforprofitwiki.space/inspect) · [Storage Hunters guide](https://www.storagehunterswiki.wiki/guides/beginners-guide/) · [Thrift Off! guide](https://thriftoff.wiki/beginner-guide/)
- [Who can play a new game](https://create.roblox.com/docs/production/publishing/kids-and-select) · [Input Action System](https://create.roblox.com/docs/input/input-action-system)
- Player counts: Roblox's public data, 2026-12-23
