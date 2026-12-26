---
tags: [design, map]
game: "Real or Fake"
date: 2026-12-25
status: built, fourth version (the same studs on everything, four buildings per shop)
---
# Real or Fake: Map
Back to [[Game Plan]] · Look and colors → [[Style Guide]] · Research → [[2026-12-23 Studded Maps Research]]

> **One line:** a sunny studded market town for 8 players. You arrive high up at the gate, look down over the whole square, and the auction stage closes the view.

![[01 Arrival view - day.jpg]]

**Open it:** on Roblox it is your private game **Real or Fake** (Studio, start page). The same map is in the file `Real or Fake/Studio/Real or Fake.rbxl`. It has nothing to do with the Yoink place.

> **The curved parts of all collectibles are uploaded to Roblox** (2026-12-25 with the new studs, 2026-12-26 the light copies for far away). When a model changes later, its new shapes have to go up once more. Until then only the building mode shows it right. The running game shows the old shape, or it leaves the whole item out when a new shape is missing. The report of a build says if something is missing: look for the line with ATTENTION.

**What changed and what is left** → [[Change Log - Real or Fake]]

### More space (2026-12-23, evening)
The first version felt cramped, so the whole market was moved apart and filled again.

| | Before | Now |
|---|---|---|
| Free space between two shops | 8 | **26** |
| Streets in front of the shops | 14 | **26** |
| Whole market | 164 x 214 | **224 x 290**, 85% more ground |
| Walking speed (Roblox's normal is 16) | 20 | **24** |
| Camera distance when you join | 12.5 | **16** |

![[26 Before and after.jpg]]

New in the extra space: six gardens with benches you can sit on, a stand for things to throw at the auction, a board with the next five items, a market map, a newspaper, signs on the town houses. **Wide places are filled with pictures on the ground** (paint splashes, chalk games), so nothing stands in your way.

![[28 Boards and chalk games.jpg]]

## 1. Layout
Numbers are studs. A player is about 5 high. North is the stage, south is the gate.

![[02 Whole map from above.jpg]]

| Place | Where | What it is for |
|---|---|---|
| **Arrival terrace** | south, 4 studs up | Spawn. The gate has two towers, one is a fake with **5 mistakes** |
| **Question board, signpost** | left and right of the stairs | "REAL OR FAKE?" with BUY, CHECK, TRICK in three pictures. The signpost shows the time to the next auction and three ways |
| **Leaderboards** (4) | on the terrace | Richest and Best Bluff face the spawn. Collectors and Sharp Eyes face the paint shop and Fake of the Day |
| **Newspaper and Wanted board** | left and right of the gate | THE DAILY FAKE: its headline is the biggest news of this server. The Wanted board shows what will pay extra one day. It has a sign SOON!, its job comes with the first update ([[Game Plan]], section 13) |
| **Guidebook and market map** | between the stairs and the first stalls | What a real one looks like, and "you are here". There is something to read on the back of both |
| **Shops** (8) | 4 on each side | One per player. Each has its own color, giant item and a big prop in front. There are 4 roof shapes and 3 awning shapes |
| **Gardens** (6) | in the gaps between the shops | Jump on a bench and you sit down. In every garden something is not what it seems |
| **Market stalls** (6) | the square | Pick your own stock: 6 item spots each at TOYS, LOST & FOUND, ANTIQUES and GADGETS, with new goods every market day. One of these places holds the SPECIAL item, in another place every day. TOOLS and SNACKS sell tools and snacks |
| **Chalk games** | between the stalls | Hopscotch, and two robots: "FIND 3 MISTAKES". The left one is right, like in the Guidebook |
| **Wishing fountain** | middle | "Solid gold" robot (a painted Golden Boltbot), stamped FAKE. From behind, through the magnifier, you see it is made of paint |
| **Auction yard** | north | 8 bid stands in shop colors, 6 benches in one row |
| **THROW STUFF!** | stand left of the yard | Sells Host a Show and throws: roses, confetti, tomatoes ([[Monetization Plan]]). It says SOON! until the offers exist at Roblox |
| **NEXT 5 ITEMS** | board right of the yard | Who has sent something in for tonight, but never what it is: the question marks stay. The fifth place shows the level of tonight's special item |
| **Auction stage** | north end | Show table, two screens, REAL and FAKE stamps, bell tower with a working clock. **Six show windows** in the two wings hold the Mythics, they can only be won here. Two of them come with a weekly drop, their plates say COMING SOON until then |
| **Fake moon** | north-east sky, right of the stage | Comes down on ropes at night. Price tag: $5 |
| **Fake of the Day** | south-east | Round tent with the daily item and two big buttons |
| **Paint shop** | south-west | Here you will paint your shop. It has a sign SOON!, its job comes with the first update. Paint splashes on the street lead to it |
| **Weekly drop truck, old tree with a cat** | south corners | The truck is only for show: a message and the newspaper tell when new items come. The tree has a round bench around it, only to look at |
| **Photo spot** | north-west corner | Golden frame, stand inside: "THE REAL YOU" |
| **"NOT A" Fake Factory** | north-east corner | Three robots on a belt, the last one has an orange eye |
| **Cave and waterfall** | cliffs | Boarded up, "coming soon", for later events |

### Shops
| # | Side | Name | Color | On the roof | On the shelves | On the stand | In front |
|---|---|---|---|---|---|---|---|
| 1 | west | ROBO | red | Boltbot | robots | Seagull 300 | wind-up key |
| 2 | west | CARDS | orange | Winklo | cards | Bugnotti Charon | card boxes |
| 3 | west | DUCKY | teal | Ruba Duck | ducks | Mustank | ducks in a tub |
| 4 | west | CROWN | purple | Empress Eugenia | crowns, Royal Acorn | Velocari 250 | crown on a cushion |
| 5 | east | KICKS | blue | Sky Hoopster 1 | sneakers | Manxter | shoe boxes |
| 6 | east | TEDDY | pink | Theodore 1902 | teddies | Bugnotti Noir | toy chest |
| 7 | east | SNAP | yellow | Snappo | cameras | Grand Sekai | camera on legs |
| 8 | east | PIXEL | green | Bleepo | handheld games | Rollo Submarino | arcade machine |

All items are real models from the [[Item List]], with their small movements. They are examples until a player moves in.

![[32 All eight shops inside.jpg]]

**Every shop has four buildings, so players see it grow:**

| Level | Building | Costs | Shelf | Show stands | Looks like |
|---|---|---|---|---|---|
| 1 | **Stall** | free | 4 | none | small kiosk on grass |
| 2 | **Corner Shop** | 3,500 | 8 | 2 | a real shop with a counter and a Back Room door |
| 3 | **Boutique** | 15,000 | 12 | 3 | fashion house: two floors, tall windows, balcony, chandelier |
| 4 | **Gallery** | 60,000 | 16 | 4 | little museum: white columns, a gable with a big eye behind a magnifying glass, a dome, a wall of 16 golden niches, a round vault door |

![[16 Shop level 1.jpg|400]] ![[17 Shop level 2.jpg|400]]
![[33 Shop level 3.jpg|400]] ![[34 Shop level 4.jpg|400]]

A board in front of levels 1 to 3 shows a drawing of the next building. The map shows level 2 everywhere until players move in. **Try it:** press Play, switch to the server view and type `workspace:SetAttribute("Do", "shop")` into the command bar. Your shop grows by one level, brick by brick, and it costs nothing. Only works in Studio.

### Gardens
| Garden | The joke |
|---|---|
| Two trees | "ONE OF THEM IS REAL" |
| Duck pond | "REAL DUCKS ONLY!" |
| Statue | Only two boots: "OUR HONEST FOUNDER", "BACK IN 5 MINUTES" |
| Giant flower | "PLASTIC. BUT IT LIKES WATER" |
| Rolled-up lawn | "REAL GRASS. PLEASE UNROLL" |
| Stone cake | "PLEASE DO NOT EAT THE ROCKS" |

![[27 Gardens.jpg]]

### The people
| Who | Where |
|---|---|
| Rabbit, mole, raccoon, owl, penguin, fox | behind the six stalls |
| Rooster | hosts the auction on the round stage. He takes a break when a player hosts |
| Chameleon | works in the paint shop, changes color all the time |
| 8 visitors | stroll around, look at goods. Four of them run to the stage when the bell rings, the others stay in the streets |
| 6 cardboard guests | sit on the benches. Fake audience, with "GUEST 1 OF 6" on the back |

![[18 Shopkeepers.jpg|400]] ![[19 Visitors at the auction.jpg|400]]

## 2. Three looks
| Look | When | Feel |
|---|---|---|
| **Day** | shop time | bright, blue sky, soft shadows |
| **Bell** | 15 seconds before the auction | golden light, purple arrows on the floor lead to the stage |
| **Night** | auction and results. The lights go out 2 seconds before it begins | deep blue sky, warm lamps, stage beams, the fake moon |

![[03 Bell time.jpg|400]] ![[04 Night from the arrival.jpg|400]]
![[05 Auction at night.jpg|400]]

**See the night quickly:** press Play, switch the view to the server, and type into the command bar `workspace:SetAttribute("Do", "next")`. It jumps to the next part of the day, so twice from shop time to the auction. Only works in Studio.

## 3. What moves
- **Always:** market clock (one turn per market day), bulbs around the auction sign, countdown on the stage and the signpost, waterfall, 3 balloons, the cat's tail, robots on the factory belt.
- **When you come close:** pigeons fly off, shopkeepers look at you, wave and say a line. **The items move a little:** watch hands glide, wheels roll, heads turn, lamps glow.
- **Bell:** the rooster crows, arrows roll out until you reach the stage, visitors run to the auction.
- **Night:** the moon comes down, visitors cheer, cardboard guests turn their paddles, the rooster swings his gavel.
- **Reveal:** the round sign behind the item is quiet purple. It lights up green or red when the game says what the item was.

## 4. Sizes and rules
- Streets and the gaps between shops are 26 wide, shop fronts are open. Into the Fake of the Day tent you walk between columns, about 6 wide.
- Nothing solid stands in the middle of a path, and no rope hangs across a street. About 15 studs before every shop door are free.
- A jump can bump into the cloth roofs of shops and stalls. They hang 9 to 12 studs up, and `Install` makes them solid so that the camera stops at them.
- 1 bump = 1 stud. Whole-number sizes show whole bumps.
- Invisible walls stop players at the edge. In front of them stands a hedge or a fence. Only in the south, behind the paint shop and the Fake of the Day tent, there is none: there you stop a few studs before the cliff.
- The game starts with the camera 16 studs away. Inside a shop it comes closer, so no shelf covers the picture.
- Players walk 24 studs a second (Roblox's normal is 16).

**Walking times,** measured with a real character. More space means longer ways, even with the faster walk:

| Way | Before | Now |
|---|---|---|
| Shop 2 to the nearest stall | not measured | 1.9 s |
| Shop 1 to its bid stand | not measured | 8.4 s |
| Shop 1 to the farthest bid stand (8) | not measured | 9.3 s |
| Spawn to bid stand 4 | 7.4 s | 9.7 s |
| Fake of the Day to bid stand 8 | 7.7 s | 9.8 s |
| Paint shop to bid stand 1 | 7.9 s | 10.6 s |
| Spawn to the farthest shop (4) | 8.9 s | 10.7 s |
| Fake of the Day to shop 4 | 9.1 s | 11.2 s |
| Shop 8 to the paint shop (longest) | 9.5 s | **11.5 s** |

**What counts in play is still short:** the bell rings 15 seconds before the auction, and every player reaches every bid stand in time, from any place on the map.

## 5. Speed
Draw calls and triangles in one picture, shadows included. **Our limits are 500 and 500,000**, so weak phones have room to breathe. Measured in the running game on 2026-12-26, with the new light copies for far away, automatic graphics level, on a computer screen.

| Where you stand | Draw calls day | night | Triangles day | night |
|---|---|---|---|---|
| Spawn | **346** | 334 | 295,000 | 338,000 |
| On the stage, looking back | 284 | 287 | 325,000 | 326,000 |
| Top corner, looking over the whole map | 327 | 328 | **448,000** | **448,000** |
| Shop street | 251 | 256 | 275,000 | 277,000 |
| Bid stand 5 | 126 | 129 | 130,000 | 131,000 |
| At the stalls | 290 | 282 | 350,000 | 350,000 |
| Inside a shop | 302 | 291 | 293,000 | 291,000 |

- Every run is a little different, because the visitors walk around.
- **Where people really stand** the market needs at most 350,000 triangles, that is 70% of the limit. Only the view over the whole map comes close to it (90%). New big things on the map should take the place of old ones, or be simple from far away.
- **Eight of the biggest shops with 160 things in them** (measured 2026-12-26): up to 356 draw calls, and at most 450,000 triangles where people stand. Only the view over the whole map is over our own limit then: 568,000. With the old copies it was 766,000. This PC still showed 60 pictures a second. When a weak phone gets slow, look here first.
- The giant collectibles on the roofs throw no shadow. Nobody sees it up there, and it cost 100,000 triangles.
- **From far away every collectible turns into one simple piece** without movement (a watch on a shelf from 35 studs, a car on a roof from 100). You don't see the change, and without it the market would be too heavy for phones.
- **What would only be a dot is not drawn at all** (new 2026-12-26). On a phone that begins at about 130 studs for things on a shelf, on a computer screen at about 340. Together with the lighter copies this saves a quarter: the view over the whole map needed 589,000 triangles before.
- This PC: a steady 60 pictures a second in all places of this table, day and night, and with the eight biggest shops by day. The slowest single picture took 19 thousandths of a second.
- 13,489 parts, 2,375 of them cast a shadow.
- **Looks right at every graphics level** (checked at 1, 4, 10 and 21 of 21).
- **A weak phone, simulated** (little memory, graphics level 3 of 21, 2026-12-26), in the normal market: at most 238 draw calls and 233,000 triangles, a bit less than half of the limit. Such a phone draws no shadows and leaves out small things far away. For this test our tool also told the game to forget what is further than 130 studs away, so a real phone may need a bit more. Eight of the biggest shops were not measured this way.
- **Not measured on a real phone.** On a simulated iPhone 17 Pro the signs at the spawn are about twice as big as before: the countdown is 37 pixels high, BUY 25, FAKE OF THE DAY 13, the smallest one (REAL OR FAKE?) 12. The touch buttons cover nothing important.

![[29 On a phone - arrival.jpg|400]] ![[21 On a phone - auction.jpg|400]]
![[22 On a phone - stall.jpg|400]]

## 6. Change something
**The easy way: tell Claude what you want** ("make the teddy shop green", "one more bench at the fountain"). Nothing is placed by hand. Every piece is a script in `Studio/Builder/`, so Claude changes the script and rebuilds that piece in seconds.

**Pieces that can be rebuilt one by one:** `Ground`, `Shops`, `Gardens`, `Stage`, `Yard`, `Landmark`, `Stalls`, `Arrival`, `Boards`, `StyleShop`, `FakeOfDay`, `Decor`, `Corners`, `Town`, `Nature`, `Moon`, `Arrows`, `Folk`, `Visitors`

- Shared parts are in `Kit`, positions and walking routes in `Layout`, collectibles in `Items...` (see `HOW TO BUILD ITEMS.md`). **Which item stands where** is one line per shop and stall in `Layout`.
- **Collectibles have curved shapes that must be uploaded once** after every change of a model (`HOW TO BUILD.md`, "Shapes"). Without that only the building mode shows them right. The running game shows the old shape, or it leaves the whole item out when a new shape is missing.
- `Install` puts back the outer walls, scripts, light and settings, and repairs flickering faces.
- The technical guide is `Studio/Builder/HOW TO BUILD.md`. It also has the checks: holes in the walls, traps, flicker, blocked ways, camera views and walking times.
- To try something first, `Studio/Tools/Lab.luau` builds a second market far away from the real one.

> **Moving a part by hand works too,** but the next rebuild of that piece puts it back. Change the script if it should stay.

## 7. For the game code
**Scripts already in the place**

| Script | Job |
|---|---|
| `ServerScriptService.Game` | The game itself, the server part. `Clock` runs the market day, `Shops` gives every player a shop and swaps the building at a new level |
| `StarterPlayerScripts.Game`, `ReplicatedStorage.Game` | The game itself: all windows, and the rules and items that both sides know. How it works: `Studio/Game/HOW THE GAME CODE WORKS.md` |
| `StarterPlayerScripts.MarketLife` | Light, clock, moon, arrows and everything that moves |
| `StarterPlayerScripts.MarketFolk` | Shopkeepers, visitors, cardboard guests |
| `StarterPlayerScripts.ShopCamera` | Camera distance at the start, and closer inside shops |
| `StarterPlayerScripts.ItemIdle`, `ReplicatedStorage.ItemMotion` | The small movements of the collectibles. Every model with the tag `Item` moves by itself, also new ones |
| `ReplicatedStorage.MarketLight` | The three looks |
| `ReplicatedStorage.MarketTools`, `MarketLayout` | Helpers and positions |
| `ReplicatedFirst.Loading` | The first picture while the game loads (at most 40 seconds) |

**The map follows these attributes on `Workspace`.** The game code (`Clock`, `Auction`, `Offers`, `Shops`) writes them.

| Attribute | Value |
|---|---|
| `Look` | `Day`, `Bell` or `Night` |
| `Phase` | `Shop`, `Bell`, `Auction` or `Results` |
| `NextAuction` | server time when the next auction starts: `workspace:GetServerTimeNow()` plus the seconds until then |
| `Waits` | true while only beginners are here: the clock stands still for them, and every sign says SOON! instead of a time |
| `DayLength` | planned length of one market day in seconds, 375 now. The big clock turns once in this time. The auction takes as long as its items take, so a real day can be a little longer or shorter |
| `Day` | number of the market day: 1, 2, 3 and so on |
| `Host` | name of the player who hosts, or empty (then the rooster hosts) |
| `HostLights` | the light colors this host has picked (a name from `Config.SHOW.lights`), or empty |
| `Special` | level of tonight's special item, for the board NEXT 5 ITEMS |
| `Reveal` | `REAL` or `FAKE` at the reveal, empty before the next item |
| `Shop1` to `Shop8` | level of that shop, 1 to 4 |

**Invisible markers** (tag `Marker`) show where things belong:

| Place | Names |
|---|---|
| Shop | `OwnerSpot`, `CustomerSpot`, `QueueSpot_1..2`, `InspectSpot`, `ShelfSlot_1..4`, `RoofSlot`, `OpenSpot` (the glowing OPEN sign of the Grand Opening Kit hangs there). From level 2 on: more `ShelfSlot_`, `PedestalSlot_` (2, 3, 4), `BrowseSpot_1..3`, `DoorBack` |
| Stall | `PickSlot_1..6`, `VendorSpot` |
| Stage | `ItemSlot`, `StampHit`, `StampHome_REAL`, `StampHome_FAKE`, `HostSpot`, `SellerSpot`, `BidSpot_1..8`, `WinnerSpot_1..3` |
| Cameras | `AuctionCam` (table, stamps and both screens), `CounterCam` (behind every counter, not used by the game) |
| Others | `GuideSpot`, `MapSpot`, `WantedSpot`, `ExtrasSpot`, `TonightSpot`, `GardenSpot` (one per garden, attribute `Garden`), `DailyItem`, `VoteReal`, `VoteFake`, `KeeperSpot`, `StyleSpot`, `DropSpot`, `PhotoSpot`, `CameraSpot`, `FactoryDoor`, `EventCave`, `LandmarkTop` (above the fountain) |

- **Camera:** who takes part in the auction sees the stage through `AuctionCam` (`Client/Stage.luau`). While an item floats in front of you, `Client/Inspector.luau` moves the camera.
- **Winners on the stage** (`WinnerSpot_1..3`) are not used yet, the winners stand in a window. If they get their places one day: hide the covered item then, or it is in front of the camera.
- **Stage screens:** `LotScreen` (left) and `BidScreen` (right). The big text is in `Body.SurfaceGui.Label`, the small line below it in `Title.SurfaceGui.Label`. About 7 characters fit in the big one, for example `$1,250`. `MarketLife` shows the countdown on `LotScreen`. During the auction `Client/Stage.luau` writes both screens: item number, seconds, calls, top bid and SOLD!
- **Only use markers inside `Workspace.Map`.** The spare shops in `ServerStorage.ShopLevels` have the same ones.
- **Price tags:** tag `PriceTag`, text in `Price.Gui.Label`. They show `$?` until the game writes a price.
- **Covered item on the show table:** tag `MysteryItem`. The game hides it as long as a real item stands there.
- **When a player takes a shop:** every device writes the name into `OwnerName.SurfaceGui.Label` (`Client/World.luau`), and the example goods (`Samples`) are hidden, not deleted: an empty shop shows them again. Three spare buildings per shop wait in `ServerStorage.ShopLevels`. Of these only the Stall has its own `Samples`.
- **A golden eye with a number** at the right end of a shop name = so many stamp cards of the Fake of the Day this player has filled (`Cards` in `ReplicatedStorage.Live.Shops`, written by `Client/World.luau`). Everybody sees it, and it can only be earned.
- **Stalls:** the goods on `PickSlot_1..6` are examples too, a real item beside its fake. They are the child models of `Front` and `Back` in each stall. The game hides them and puts out its own goods (`Server/Stalls.luau`).
- **Fake of the Day:** the game hides the model `Sample` and puts the item of the day on `DailyItem` (`Server/Daily.luau`). The 81% is in `FooledText.SurfaceGui.Label`, there the game writes the real number of all servers together: "3 OF 5" as long as only a few have guessed, later percent, and "?" when Roblox does not answer.
- **Colors on the stage:** a red and an orange robot eye can be told apart, at night and at every graphics level (tested).
- **Finished items to clone:** `ServerStorage.Collectibles`, folders `Full` (the big copy, for the table and the stage) and `Shelf` (light copy). Never delete this folder: from its part `Recipes` the running game builds all its items. Put one somewhere with `item:PivotTo(marker.CFrame)`, its front then looks the way the marker looks. Attributes: `Item`, `Family`, `Level`.
- **Real and fake versions** come from `Items.build(id, parent, cframe, size, { fake = { count = true, label = true } })` in `MapBuilder.Collection`. Kinds: `count`, `color`, `label`, `seams`.
- **How big an item is there:** the room for every place stands in `Config.ROOM` (width, height, depth), and the game makes the item fit. The attribute `Scale` of a spot is only a hint, nothing reads it.
- **Path finder:** leave `AgentCanJump` on (Roblox's normal). Without it, a computer walker finds no way up to the stage. Players walk up without jumping.
- **Shop colors for sale later:** tags `Theme_Wall`, `Theme_InnerWall`, `Theme_Floor`, `Theme_Counter`, `Theme_Sign`, `Theme_Awning`. Change `Color` only, the studs stay.
- **Leaderboards:** `List` holds `Row1..Row8`, each with `Rank`, `PlayerName`, `Value`.
- **THROW STUFF!** (model `Auction extras`): the three trays are the models `ThrowRose`, `ThrowConfetti`, `ThrowTomato` (attribute `Throw`). Texts: `HostOffer`, `NextHost`, `HostState`, `ThrowOffer`. `Client/World.luau` writes the live prices and the name of the next host there, or SOON!.
- **NEXT 5 ITEMS** (model `Next items`): the SurfaceGui `Lots` holds `Lot1..Lot5`. `Client/World.luau` writes into `Item` and `Seller` who has sent something in, or `free place` and `send yours!`. In `Lot5` it writes the level of the special item. The question mark (`Mark`) stays.
- **Newspaper:** the text `Headline`. The game writes the biggest news of this server there (`Server/Boards.luau`).

## 8. Item names
WINKLO, BLEEPO and SNAPPO gave no results in a quick web search. BOLTBOT only turned up a [dead 2015 US trademark for batteries](https://markinton.com/trademark/boltbot-86744722). This was a quick look, not a legal check.

## 9. Still open
- [ ] Look at it on your own phone. First press File, Publish in Studio: a phone shows the last published version, not the last saved one. The game stays private as long as you never press **Continue** in that window → [[Test Day]]
- [ ] **Server size: 60 now, must be 8,** because there are 8 shops and 8 bid stands. Only you can change it: Studio, File, Experience Settings, Places
- [ ] **Avatars: R15 only** (File, Avatar Settings, the button with the three dots). The [[Monetization Plan]] needs it for the higher 18+ rate
- [ ] **Roblox's new chat:** click *TextChatService* in the Explorer, then set *ChatVersion* to *TextChatService* in the Properties window. Do it before you publish. No script may change that
- [ ] The waterfall has no sound yet. You can hear the fountain, people and birds by day, crickets and a murmur at the stage during the auction, the bell, and the crowd after the stamp: it cheers, laughs, says "oh!" or is sad with you (step 13 of the [[Game Plan]]). Nobody has listened to all of it critically yet → [[Test Day]]
- [x] Shop levels 3 and 4 (Boutique, Gallery)
- [ ] Try SLIM on the houses and the bell tower. Weak phones then still see far buildings ([Roblox page](https://create.roblox.com/docs/workspace/streaming/slim)). It only works in the Roblox version, not in the local file
- [ ] A Christmas version, if you want one

## 10. More pictures
![[06 Auction stage.jpg|400]] ![[07 Shop street.jpg|400]]
![[08 Inside a shop.jpg|400]] ![[09 Market stalls.jpg|400]]
![[10 Fake of the Day.jpg|400]] ![[11 Paint shop.jpg|400]]
![[12 Photo spot.jpg|400]] ![[13 Fake factory.jpg|400]]
![[14 Waterfall.jpg|400]] ![[20 Cave.jpg|400]]
![[15 Gate.jpg|400]] ![[23 Whole map at night.jpg|400]]
![[24 Shop street at night.jpg|400]] ![[25 Fountain at night.jpg|400]]
![[30 Show windows with the Mythics.jpg|400]] ![[31 Real and fake at the stalls.jpg|400]]

The phone pictures 21, 22 and 29 are from the day before, with the first simple goods.
**Nearly all pictures show the look of 2026-12-24.** Since then all collectibles have studs, and signs and trims have studs that fit. Only 33 and 34 are newer.
