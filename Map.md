---
tags: [design, map]
game: "Real or Fake"
date: 2026-12-23
status: built, first version
---
# Real or Fake: Map
Back to [[Game Plan]] · Look and colors → [[Style Guide]] · Research → [[2026-12-23 Studded Maps Research]]

> **One line:** a sunny studded market town for 8 players. You arrive high up at the gate, look down over the whole square, and the auction stage closes the view.

![[01 Arrival view - day.jpg]]

**Open it:** on Roblox it is your private game **Real or Fake** (Studio, start page). The same map is in the file `Real or Fake/Studio/Real or Fake.rbxl`. It has nothing to do with the Yoink place.

**What changed and what is left** → [[Change Log - Real or Fake]]

## 1. Layout
Numbers are studs. North is the stage, south is the gate.

![[02 Whole map from above.jpg]]

| Place | Where | What it is for |
|---|---|---|
| **Arrival terrace** | south, 4 studs up | Spawn. The gate has two towers, one is a fake with **5 mistakes** |
| **How to play board, signpost** | left and right of the stairs | BUY, CHECK, BLUFF in three pictures. The signpost shows the time to the next auction |
| **Leaderboards** (4) | on the terrace | Richest and Best Bluff face the spawn. Collectors and Sharp Eyes face the style shop and Fake of the Day |
| **Guidebook and Wanted board** | foot of the stairs | What a real one looks like, and what pays extra. You can read both from the front and the back. The Wanted board is only for show until after launch ([[Game Plan]], section 13) |
| **Shops** (8) | 4 on each side | One per player. Each has its own color, giant item and a big prop in front. There are 4 roof shapes and 3 awning shapes |
| **Market stalls** (6) | the square | Pick your own stock: 6 item spots per stall |
| **Wishing fountain** | middle | "Solid gold" robot, stamped FAKE. From behind, through the magnifier, you see it is made of paint |
| **Auction yard** | north | 8 bid stands in shop colors, 12 benches |
| **Auction stage** | north end | Show table, two screens, REAL and FAKE stamps, bell tower with a working clock |
| **Fake moon** | north-east sky, right of the stage | Comes down on ropes at night. Price tag: $5 |
| **Fake of the Day** | south-east | Round tent with the daily item and two big buttons |
| **Style shop** | south-west | Paint your shop |
| **Weekly drop truck, old tree with a cat** | south corners | New items, a place to sit |
| **Photo spot** | north-west corner | Golden frame, stand inside: "THE REAL YOU" |
| **"NOT A" Fake Factory** | north-east corner | Three robots on a belt, one has its eyes swapped |
| **Cave and waterfall** | cliffs | Boarded up, "coming soon", for later events |

### Shops
| # | Side | Name | Color | On the roof | In front |
|---|---|---|---|---|---|
| 1 | west | ROBO | red | robot | wind-up key |
| 2 | west | CARDS | orange | card | card boxes |
| 3 | west | DUCKY | teal | duck | ducks in a tub |
| 4 | west | CROWN | purple | crown | crown on a cushion |
| 5 | east | KICKS | blue | sneaker | shoe boxes |
| 6 | east | TEDDY | pink | teddy | toy chest |
| 7 | east | SNAP | yellow | camera | camera on legs |
| 8 | east | PIXEL | green | handheld game | arcade machine |

**Every shop has two buildings, so players see it grow:**

| Level | Building | Has |
|---|---|---|
| 1 | **Stall** | Small kiosk on grass, 4 shelf spots, a blueprint of the next shop |
| 2 | **Corner Shop** | Counter, 8 shelf spots, 2 show pedestals, a Back Room door |

![[16 Shop level 1.jpg|400]] ![[17 Shop level 2.jpg|400]]

The map shows level 2 everywhere. **Try it:** press Play, switch to the server view, select `Workspace`, add an attribute `Shop3` of type `number` with the value 1. Then change it to 2: the shop builds itself brick by brick.

### The people
| Who | Where |
|---|---|
| Rabbit, mole, raccoon, owl, penguin, fox | behind the six stalls |
| Rooster | hosts the auction on the round stage. He takes a break when a player hosts |
| Chameleon | paints shops in the style shop, changes color all the time |
| 8 visitors | stroll around, look at goods, run to the stage when the bell rings |
| 6 cardboard guests | sit on the benches. Fake audience |

![[18 Shopkeepers.jpg|400]] ![[19 Visitors at the auction.jpg|400]]

## 2. Three looks
| Look | When | Feel |
|---|---|---|
| **Day** | shop time | bright, blue sky, soft shadows |
| **Bell** | 15 seconds before the auction | golden light, purple arrows on the floor lead to the stage |
| **Night** | auction | deep blue sky, warm lamps, stage beams, the fake moon |

![[03 Bell time.jpg|400]] ![[04 Night from the arrival.jpg|400]]
![[05 Auction at night.jpg|400]]

**See the night quickly:** in `ServerScriptService`, click `MarketClock`, add an attribute `Speed` of type `number` with the value 10, press Play. Delete it afterwards: it is saved with the place, and then a market day lasts 36 seconds instead of 6 minutes.

## 3. What moves
- **Always:** market clock (one turn per market day), bulbs around the auction sign, countdown on the stage and the signpost, waterfall, 3 balloons, the cat's tail, robots on the factory belt.
- **When you come close:** pigeons fly off, shopkeepers look at you, wave and say a line.
- **Bell:** the rooster crows, arrows roll out until you reach the stage, visitors run to the auction.
- **Night:** the moon comes down, visitors cheer, cardboard guests turn their paddles, the rooster swings his gavel.
- **Reveal:** the round sign behind the item is quiet purple. It lights up green or red when the game says what the item was.

## 4. Sizes and rules
- Streets are 14 wide, shop fronts are open. Into the Fake of the Day tent you walk between columns, about 6 wide.
- Nothing solid stands in the middle of a path.
- A jump can bump into the cloth roofs of shops and stalls. They hang 9 to 12 studs up, and `Install` makes them solid so that the camera stops at them.
- 1 bump = 1 stud. Whole-number sizes show whole bumps.
- Invisible walls stop players at the edge. In front of them stands a hedge or a fence. Only in the south, behind the style shop and the Fake of the Day tent, there is none: there you stop a few studs before the cliff.
- Inside a shop the camera comes closer, so no shelf covers the picture.
- Players walk 20 studs a second (Roblox's normal is 16).

**Walking times,** measured with a real character. The goal was under 10 seconds:

| Way | Seconds |
|---|---|
| Spawn to bid stand 4 | 7.4 |
| Fake of the Day to bid stand 8 | 7.7 |
| Style shop to bid stand 1 | 7.9 |
| Spawn to the farthest shop (4) | 8.9 |
| Fake of the Day to shop 4 | 9.1 |
| Shop 8 to the style shop (longest) | **9.5** |

## 5. Speed
Draw calls and triangles in one picture, shadows included. **Our limits are 500 and 500,000**, so weak phones have room to breathe.

| Where you stand | Day | Night |
|---|---|---|
| Spawn | 259 / 279,000 | 264 / 277,000 |
| Spawn, zoomed out | 244 / 313,000 | 245 / 308,000 |
| On the stage, looking back | 239 / 253,000 | 244 / 269,000 |
| Top corner of the map | 223 / 285,000 | 223 / 278,000 |
| Shop street | 147 / 174,000 | not measured |
| Bid stand 5 | not measured | 123 / 142,000 |

- This PC: 60 pictures a second. The graphics card needs 6-8 ms per picture at the highest level.
- 10,826 parts, 1,986 of them cast a shadow.
- **Looks right at every graphics level** (checked at 1, 4, 8, 10 and 21 of 21). Before the last fix, white parts on the stage burned out at the lower levels.
- **Not measured on a real phone.** On a simulated iPhone 17 Pro every sign was readable: the countdown is 37 pixels high, the smallest sign (STYLE SHOP) 12. The touch buttons cover nothing important.

![[21 On a phone - auction.jpg|400]] ![[22 On a phone - stall.jpg|400]]

## 6. Change something
**The easy way: tell Claude what you want** ("make the teddy shop green", "one more bench at the fountain"). Nothing is placed by hand. Every piece is a script in `Studio/Builder/`, so Claude changes the script and rebuilds that piece in seconds.

**Pieces that can be rebuilt one by one:** `Ground`, `Shops`, `Stage`, `Yard`, `Landmark`, `Stalls`, `Arrival`, `Boards`, `StyleShop`, `FakeOfDay`, `Decor`, `Corners`, `Town`, `Nature`, `Moon`, `Arrows`, `Folk`, `Visitors`

- Shared parts are in `Kit`, positions and walking routes in `Layout`, items in `Goods`.
- `Install` puts back the outer walls, scripts, light and settings, and repairs flickering faces.
- The technical guide is `Studio/Builder/HOW TO BUILD.md`. It also has the checks: holes in the walls, traps, flicker, blocked ways, camera views and walking times.
- To try something first, `Studio/Tools/Lab.luau` builds a second market far away from the real one.

> **Moving a part by hand works too,** but the next rebuild of that piece puts it back. Change the script if it should stay.

## 7. For the game code
**Scripts already in the place**

| Script | Job |
|---|---|
| `ServerScriptService.MarketClock` | Runs the market day |
| `ServerScriptService.ShopLevels` | Swaps a shop when its level changes |
| `StarterPlayerScripts.MarketLife` | Light, clock, moon, arrows and everything that moves |
| `StarterPlayerScripts.MarketFolk` | Shopkeepers, visitors, cardboard guests |
| `StarterPlayerScripts.ShopCamera` | Brings the camera closer inside shops |
| `ReplicatedStorage.MarketLight` | The three looks |
| `ReplicatedStorage.MarketTools`, `MarketLayout` | Helpers and positions |

**The game code only has to write these attributes on `Workspace`.** Today the script `MarketClock` writes `Look`, `NextAuction`, `DayLength` and `Day`. Take it out when your auction code does that, also from the list in `Install.luau`, or the next rebuild brings it back.

| Attribute | Value |
|---|---|
| `Look` | `Day`, `Bell` or `Night` |
| `NextAuction` | server time when the next auction starts: `workspace:GetServerTimeNow()` plus the seconds until then |
| `DayLength` | length of one market day in seconds, 360 now |
| `Day` | number of the market day: 1, 2, 3 and so on |
| `Host` | name of the player who hosts, or empty (then the rooster hosts) |
| `Reveal` | `REAL` or `FAKE` at the reveal, empty before the next item |
| `Shop1` to `Shop8` | level of that shop, 1 or 2 |

**Invisible markers** (tag `Marker`) show where things belong:

| Place | Names |
|---|---|
| Shop | `OwnerSpot`, `CustomerSpot`, `QueueSpot_1..2`, `InspectSpot`, `ShelfSlot_1..4`, `RoofSlot`. Only at level 2: `ShelfSlot_5..8`, `PedestalSlot_1..2`, `BrowseSpot_1..3`, `DoorBack` |
| Stall | `PickSlot_1..6`, `VendorSpot` |
| Stage | `ItemSlot`, `StampHit`, `StampHome_REAL`, `StampHome_FAKE`, `HostSpot`, `SellerSpot`, `BidSpot_1..8`, `WinnerSpot_1..3` |
| Cameras | `CounterCam` (every shop, while the owner serves), `AuctionCam` (table, stamps and both screens) |
| Others | `GuideSpot`, `WantedSpot`, `DailyItem`, `VoteReal`, `VoteFake`, `KeeperSpot`, `StyleSpot`, `DropSpot`, `PhotoSpot`, `CameraSpot`, `FactoryDoor`, `EventCave`, `LandmarkTop` (above the fountain) |

- **Camera:** behind your own counter use `CounterCam` (`CameraType = Scriptable`, camera = the marker's `CFrame`). The normal camera has little room there.
- **Winners on the stage:** use `AuctionCam`, or hide the covered item while they stand there. Otherwise it is in front of the camera.
- **Stage screens:** `LotScreen` (left) and `BidScreen` (right). The big text is in `Body.SurfaceGui.Label`, the small line below it in `Title.SurfaceGui.Label`. About 7 characters fit in the big one, for example `$1,250`. On `LotScreen` the countdown runs until the auction opens and then writes OPEN! once. Wait 2 seconds after `Look` is `Night`, then the game can write there. `BidScreen` is always free.
- **Only use markers inside `Workspace.Map`.** The spare shops in `ServerStorage.ShopLevels` have the same ones.
- **Price tags:** tag `PriceTag`, text in `Price.Gui.Label`. They show `$?` until the game writes a price.
- **Covered item on the show table:** tag `MysteryItem`. Hide it when the first lot comes.
- **When a player takes a shop:** write the name into `OwnerName.SurfaceGui.Label` (it says FOR RENT) and delete the model `Samples`, the example goods. At a new level the name moves along by itself. The spare building in `ServerStorage.ShopLevels` has its own `Samples`, delete them too.
- **Stalls:** the goods on `PickSlot_1..6` are examples too. They are the child models of `Front` and `Back` in each stall.
- **Fake of the Day:** delete the model `Sample` before you put your own item on `DailyItem`. The 81% is in `FooledText.SurfaceGui.Label`.
- **Colors on the stage:** a red and an orange robot eye can be told apart, at night and at every graphics level (tested).
- **How big an item is there:** every item spot has the attribute `Scale` (shelf 0.2, inspection 0.3, stage 0.6).
- **Path finder:** leave `AgentCanJump` on (Roblox's normal). Without it, a computer walker finds no way up to the stage. Players walk up without jumping.
- **Shop colors for sale later:** tags `Theme_Wall`, `Theme_InnerWall`, `Theme_Floor`, `Theme_Counter`, `Theme_Sign`, `Theme_Awning`. Change `Color` only, the studs stay.
- **Leaderboards:** `List` holds `Row1..Row8`, each with `Rank`, `PlayerName`, `Value`.

## 8. Item names
WINKLO, BLEEPO and SNAPPO gave no results in a quick web search. BOLTBOT only turned up a [dead 2015 US trademark for batteries](https://markinton.com/trademark/boltbot-86744722). This was a quick look, not a legal check.

## 9. Still open
- [ ] Look at it on your own phone. First press File, Publish to Roblox in Studio: a phone shows the last published version, not the last saved one. The game stays private
- [ ] **Server size: 50 now, must be 8,** because there are 8 shops and 8 bid stands. Only you can change it: Studio, File, Experience Settings, Places
- [ ] **Avatars: R15 only** (File, Experience Settings, Avatar). The [[Monetization Plan]] needs it for the higher 18+ rate
- [ ] A spot for the **auction board** near the stage, where Crowd Throws and Host the Next Auction are sold ([[Monetization Plan]])
- [ ] Sounds: bell, crowd, water (step 13 of the [[Game Plan]])
- [ ] Shop levels 3 and 4 (Boutique, Gallery)
- [ ] Try SLIM on the houses and the bell tower. Weak phones then still see far buildings ([Roblox page](https://create.roblox.com/docs/workspace/streaming/slim)). It only works in the Roblox version, not in the local file
- [ ] A Christmas version, if you want one

## 10. More pictures
![[06 Auction stage.jpg|400]] ![[07 Shop street.jpg|400]]
![[08 Inside a shop.jpg|400]] ![[09 Market stalls.jpg|400]]
![[10 Fake of the Day.jpg|400]] ![[11 Style shop.jpg|400]]
![[12 Photo spot.jpg|400]] ![[13 Fake factory.jpg|400]]
![[14 Waterfall.jpg|400]] ![[20 Cave.jpg|400]]
![[15 Gate.jpg|400]] ![[23 Whole map at night.jpg|400]]
![[24 Shop street at night.jpg|400]] ![[25 Fountain at night.jpg|400]]
