# How the game code works
The contract for everybody who writes code in `Studio/Game`. What the game is: `Game Plan.md`. What stands where: `Map.md`, section 7. How it looks: `Style Guide.md`. Numbers: `Shared/Config.luau`. Items: `Shared/Catalog.luau`.
If something here is wrong or missing, do not invent a second way: say so in your report.

**The game in five lines.** 8 players share one market. Everybody owns a small shop. Customers bring collectibles, some are fake. You look closely, compare with the Guidebook, use tools, haggle, buy, put things on your shelves and sell them to shoppers. Every 6 minutes the bell rings and all go to the auction: each player can send in one item, everybody secretly calls REAL or FAKE, bids, and then the big stamp shows the truth. At launch only players aged 16+ can join, younger ones follow later. Write everything so that a 9 year old understands it at once. Two thirds of the players are on a phone.

## 1. Files
| Folder | In the game | What |
|---|---|---|
| `Shared/X.luau` | `ReplicatedStorage.Game.X` | for server and players |
| `Server/X.luau` | `ServerScriptService.Game.X` | only the server. `Main.server.luau` starts everything |
| `Client/X.luau` | `StarterPlayerScripts.Game.X` | only on the player's device. `Main.client.luau` starts everything |
| `Tests/X_Test.luau` | never in the game | tests, see section 3 |
| `Tests/Stand/X.luau` | never in the game | simple stand-ins for server modules that are not finished yet |

Read first, they are short: `Config`, `Catalog`, `Rules`, `Net`, `Bus`, `Live`, `Tests/Fake`.
The models come from the map builder: `game.ServerStorage.MapBuilder` (`Kit`, `Collection`, `Shapes`, `Visitors`), see section 9.

## 2. House rules
1. **Luau, tabs, short.** Plain words, short comments in simple English that say why. No type annotations needed. Everything `local`. No global variables, no `_G`, no `shared`.
2. **A module does nothing when it is required.** It starts in `X.start()`. It has no loops of its own: Main calls every `X.step(now)` 5 times a second, one after the other, each in its own pcall. `now` = seconds, in the game `workspace:GetServerTimeNow()`, in a test any number. So a test can play a whole day in a second.
3. **Requires go down only**, never in a circle: Shared → Bus, Live, Store, Forge, Deal, AuctionRun, Bots, Clock, Lines → Profiles → Drops → Stock → Sales (has no `start`) → Boards, Stats, Notes → Progress → Models → Shops → Desk → Extras → Offers → Counter, Shoppers, Stalls, Auction, Daily → Tutorial → Badges → Door → Main. Main loads all of them first and then starts them in this order without a pause, only `Clock` and `Profiles` come last: so everybody hears the first `phase` and the first `ready`. Who has to know something from above listens to the **Bus**.
4. **Nothing waits** inside `X.step`, a Bus listener, a wish that changes something, or between taking coins and giving the item. What has to wait (`Profiles.save`, everything from `Store`) runs in `task.spawn`. Mark it first (`lot.selling = true`), because the next step comes 0.2 seconds later and must not start it again. After every wait look again whether the player is still there (`Profiles.get(player)`).
5. **Chance** only through `X.rng` (`X.rng = Random.new()`), so a test can set `X.rng = Random.new(1)`.
6. **The server decides everything** and checks every wish of a player: does the item belong to you, do you have the coins, is it your turn, are you allowed now. A player can send any message at any time, also twice in the same moment. **A word from a player is never used as a key and never saved** before you have looked whether it is one of the known words.
7. **A client never gets the truth about an item that the player does not know.** Not in a message, not in an attribute, not in the name of a part. What may be sent: `Stock.view(item)`, `deal:view()`. The full model itself shows the visible mistakes, that is fine: that is the game. The light copy shows only a wrong color.
8. **`player` can be a stand-in in tests** (`Tests/Fake.luau`): use only `Name`, `DisplayName`, `UserId`, `Parent`, `Character`, `:GetAttribute`, `:SetAttribute`. Everything about characters stands inside `if player.Character then`.
9. **Words:** never bet, gamble, jackpot, odds, casino, luck for money. Say bid, call, price. Never real brand names. Sentences a 9 year old reads in one second. Speech of figures comes from `Shared/Lines.luau`. Roblox translates everything for players from other countries, also when we do nothing. So a word whose letters count gets `raw = true` in `Ui.text` (the name on a thing, the name of a person, the number of a thing), and no window is measured by the number of letters: for these players every text may shrink (`Ui.foreign`).
10. **Coins are whole numbers.** Prices that people see go through `Rules.round`.
11. **Numbers belong into Config.** If you need a new one, put it into your report, do not edit Config yourself. Until then keep it as a named local at the top of your file.
12. **Nobody changes `workspace.Map`** except through `Models.hide` and `Models.tag`. Everything else the game builds lies in `workspace.GameWorld` (`Models.world`). What everybody may know goes into `Live`, the devices draw it.
13. Every file has one owner. Do not change files of others. Something you need from them that is not in this contract: write it into your report.

## 3. Testing
```
bash "Studio/Tools/lab.sh" check                    compiles all files, looks for unknown names and messages nobody answers
bash "Studio/Tools/lab.sh" check Server/Deal        only what concerns one file
bash "Studio/Tools/lab.sh" run Deal_Test 60         runs Tests/Deal_Test.luau in Studio, stops after 60 seconds
bash "Studio/Tools/lab.sh" run Desk_Test 60 Stock,Models   the same, but Stock and Models are the stand-ins from Tests/Stand, also when the real files exist
COPY=trial bash "Studio/Tools/lab.sh" run Deal_Test 60     the same with the files of the copy Studio/Export/trial (Game, Builder, Scripts, Tools): tries a repair while others still test the real files
```
**The monitor has to be on.** After 5 minutes without a hand on the mouse Windows turns it off, then Studio draws nothing: tweens stand still and every test with animations fails ("ATTENTION: Studio has drawn only 3 pictures"). `powershell -NoProfile -ExecutionPolicy Bypass -File Studio/Tools/awake.ps1 -Seconds 3600` keeps it on. It changes no setting and ends by itself.
Studio stands on the owner's PC. **Only these commands, never the Studio tools themselves.** Tests of several people wait in line, so keep a run under 20 seconds and do not start the same run again and again without a change. A test that always wants stand-ins says so in its first lines: `-- Stand-ins: Models,Shops`.
```lua
-- Tests/Deal_Test.luau
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game
return function(t)
	local Deal = require(Server.Deal)            -- every run starts fresh, modules remember nothing from the run before
	t.test("a low offer costs a heart", function()
		t.equal(value, wanted, "note")           -- also compares tables.   t.near(a, b, by)  t.ok(x)  t.no(x)  t.throws(fn)
	end)
	t.text(Client.Hud)                           -- the text of a file of the game. The scripts themselves are empty in a test, Source says nothing
	t.log("something to read", { a = 1 })
	t.breathe()                                  -- inside long loops, or Studio stands still
end
```
- The place is open in Edit mode, nobody is playing: no players, no characters. The map is there (`workspace.Map`). **A test must not change it.** Build only inside `workspace.GameTest`, the bench empties it after every run. `ReplicatedStorage.Live`, `GameNet` and `workspace.GameWorld` are cleaned up too.
- `Net.send` and `Net.all` write into `Net.log` as long as `Net.start()` was not called. `Net.call(name, player, data)` does what a player's wish does.
- `Models.off = true` at the start of a test: no real models, no waiting for shapes, the map stays as it is.
- Screens are tested with `Tests/Device.luau`: the real screen, the real server modules and the wire between them. Example: `Tests/ItemScreens_Test.luau`. What has to be different before the device asks the server for the first time goes into `before = function(d) ... end`. **Load no module of `Client` before `Device.new`:** `State` takes the functions of `Net` when it is loaded, and `Device` has its own ones. `Tests/Walls.luau` measures a window on three screens (phone, square, computer): nothing sticks out, nothing covers something else, no text too small, no button too small for a thumb. Example: `Tests/OffersScreens_Test.luau`. `Tests/BackScreen_Test.luau` measures all windows of the next day (`Back`, `Results`, `Settings`, `Tonight`, `Daily` with the card): run it too after a change in one of them.
- `Tests/World.luau` plays days with several players on the real server, without windows. `w:beginner("Cat", World.KID)` is somebody who is here for the first time (lesson, two arranged customers, everything after that), `w:night(10)`: everybody goes home and comes back after so many hours. `Tests/Economy_Test.luau` calculates coins per day and the day of every next shop for a careful and a careless player: **run it after every change of a price.** It fails when the careful one does not get the Corner Shop on day 3 to 7 and the Gallery on day 17 to 25.
- `Tests/Child.luau` is a child in front of `Device`: he reads every sentence as slowly as a 9 year old and presses only what the hand points at, or with `how.wild` anything he sees. `FirstDay_Test` plays the whole first visit with him, `FirstWild_Test` children who press around, leave, come back or skip, `Mixed_Test` a beginner and an old player on one server. **Run all three (6 to 7 minutes together) after every change of the lesson, the counter, the auction screen, the hints or the clock.** When one says "he is stuck. ...", a real child would be stuck there too: the message says what stands on the screen, where the hand is and which step it was.
- `Tests/Plate.luau` tells what the Coach shows (sentence, hand, side, frame, big arrow), and `plate.check(name, bad)` measures on the walls that the plate covers no button and nothing he shall look at, and that the hand lies on no word. `Coach_Test`, `Lesson_Test` and `Hints_Test` use it.
- `Tests/Market_Test.luau` looks at everything he sees while he walks around (bar, big buttons, goal, messages, the signs FOOLED and COMING SOON, the buttons over the things) on the real map: after a rebuild it tells you when a marker is missing. `Tests/Folk_Test.luau` does the same for the customers, but it moves the camera of Studio for a minute.
- **Safe for this PC:** the bench stops a test in the middle of its loop when the time is over, when a loop runs for 10 seconds without a pause (`t.breathe()`) or when Studio grows by 700 MB. The answer names the loop. No test begins when Studio has taken 9 GB or the PC has less than 600 MB of free RAM: then close the place, open it again, start the bench anew. Every loop needs an end that is sure to come (count the steps), also `while Clock.phase ~= "Bell"`. On 2026-12-25 one loop without an end took 13.7 GB, and the PC crashed.
- **Playing it through the Studio tools:** `Ready.play()` in `Studio/Tools/Ready.luau` puts the newest files in, switches every sound off and brings `PlayLab`, which reads the screen as text (`P.see`, `P.buttons`, `P.help`). Orders for testing go to the `Door` (coins, items, the next auction, a night). Afterwards `Ready.save()` takes everything out again. Many things can only be seen this way: the camera, what lies over what, and how long it all feels.
- **Several real players at once:** `Ready.play({ friends = 2 })` starts a server and 2 devices, each with the whole real game. These are three more Studio programs of about 2.6 GB each, so on this PC never more than 2 at once: save first, close and open the place again, and stop when less than 250 MB stay free. `Studio/Tools/FriendLab.luau` steers them from the server: `F.ask("Player2", "keys", "X", 1, "T")`, `F.ask("Player2", "see", "Hud")`, `F.ask("Player2", "rec")` (everything the server has told him about the auction), `auto` (plays every auction alone), `leave`, `F.more(1)` (somebody new comes, only after somebody has left), `F.logs()`, and orders for the Door also for only one of them: `F.door("learned", "Player2: item bleepo Good")`. `list_roblox_studios` shows the new programs, pictures come from the one of the player. The end: `F.stop()`, then `Ready.save()` as always. First done on 2026-12-26 with five market days, what it checked stands in the Change Log.
- Test the rules, not the inside: what must always be true (coins never below 0, no item twice, nothing lost), every edge (full, empty, too late, twice, wrong owner), and that nothing secret is in a message (`Fake.secret`).

## 4. Server modules
Only what others may use. Everything else stays local.

### Bus: who did what
```lua
Bus.on(event, fn) -> stop        Bus.fire(event, ...)     -- listeners run at once, in their own pcall, and must not wait
Bus.hello(key, fn)               -- what a player gets when his game starts: answer[key] = fn(player). "me.plot" puts one field into answer.me
Bus.helloFor(player) -> table
```
| Event | Arguments | When |
|---|---|---|
| `ready` | player, data | the saved game is there (or a new one). From now on `Profiles.get` answers |
| `leaving` | player, data | right before the last save. Give back everything you hold for this player, forget him. **The only event that runs backwards:** who started last hears it first. So Shops, Progress and Stock still know him when Counter, Shoppers or Auction clean up. Only an open sale stays (`data.auction.sale`, `data.buys`) |
| `phase` | phase, ends, day | `Shop`, `Bell`, `Auction`, `Results` begins |
| `stock` | player, item, from, to | an item came, moved or went. from/to: nil (outside), `"back"`, `"auction"`, slot number |
| `price` | player, item | new price on a shelf |
| `level` | player, level | the shop was built bigger |
| `bought` | player, item, price, from | from: `customer`, `stall`, `auction` |
| `sold` | player, item, price, by | by: `shopper`, `auction` |
| `returned` | player, item, price, away | an angry buyer brought a fake back. away = true: that was while he was offline, then it costs no reputation |
| `laughed` | player, item, price, away | a shopper saw at once that something on the shelf is fake. away as in `returned` |
| `claimed` | player, item, answer | `claim` was answered: `odd`, `fake` or `fine` |
| `caught` | player, item, where | a fake was proven and stamped. where: `customer`, `stall` |
| `serve` | player, item | a talk at his own counter began. Not when he only goes on with one that he had put aside |
| `pointed` | player, what | he pointed at a line and was right: a mistake, or `worn` |
| `over` | player, deal | a talk ended, however |
| `called` | player, right, item, what | a REAL/FAKE call was right or wrong. what: `lot`, `special`, `daily` |
| `fooled` | player, item, count | your fake fooled so many people at the big auction. Never for the one that the computers believed on purpose (`easy`, section 8) |
| `card` | player, right, n, full | one more stamp on his card of the Fake of the Day: n of 7, and how many cards are full |
| `open` | player | he has closed the window at the end of the lesson |
| `guest` | player, n | one of the two arranged guests after the lesson is over |
| `rank` | player, number | new Eye Rank |
| `coins` | player, by, why | his coins have changed (`by` is negative when he paid). Only Stock fires it |
| `night` | player, players | he was at an auction until the end. players = how many real players were there (Auction) |
| `stage` | player, item, sold | the stamp came down on his thing at the big auction. sold = somebody has paid for it. Only for counting (Notes) |
| `step1` | player, name | a step of the first visit is reached for the first time (Stats). Only for counting (Notes) |
| `barred` | player | Roblox does not let him trade with others (Offers). Only for the log of the test day (Notes) |
| `offer` | player, id, what | something about an offer for Robux. what: `asked` (he wants to buy it), `bought`, `trial` (a free trial of a pass begins), `used` (his show has begun), `card` (he has seen its card), and `list, "open"`: he has opened the window. Only for counting (Stats), nothing is given because of it |
| `drop` | family | a weekly drop has come right now, while people play (Drops) |
| `closing` | | the server closes. Right after it `leaving` comes for everybody who is still here |

### Live: what everybody may see (`ReplicatedStorage.Live`), see section 6
```lua
Live.start()
Live.shop(plot) -> Folder           Live.stall(name) -> Folder         Live.set(folder, { Id = "boltbot", Price = false })
local f = Live.figure(plot, { role = "seller" or "shopper", look = "bear_2", item = "boltbot" or nil })
f:go("counter")    f:say("Hello!", "happy")    f:item(id or nil)    f:leave("angry")     -- leave: walks away, the folder goes after 6 seconds
Live.looks -> { "bear_1", ... }     -- the figures that exist
Live.board("Eyes", { { "Mia", 812 }, ... })      Live.text("Headline", "...")            -- the signs of the market
Live.step(now)
```

### Store: saving that does not lose anything
```lua
local s = Store.open("Players_v1")
s:update(key, fn, userIds) -> ok, value    -- one after another per key, 5 tries with pauses of 1, 2, 4, 8 seconds
	-- fn(old) -> new, or nil to leave it. fn only calculates: Roblox may call it several times, it must not wait and must not change anything outside
	-- ok = true: value is what stands in the store now, also when fn left it (Roblox answers nil then, so Store remembers old)
	-- ok = false, reason: no answer. It may be written all the same! Never act as if it was not, ask again with the same update
s:read(key) -> ok, value                   -- past the 4 second cache (UseCache = false)
Store.ordered("Eyes_v1") -> { set = function(self, key, n) -> ok, top = function(self, count) -> ok, { { key, n } } }     -- one try, no repeat
Store.flush(seconds) -> bool               -- waits until everything is written (server closes)
Store.real -> bool                         -- false only in Studio without Config.SAVE.studio, in Edit and in tests: then everything lies in memory.
                                           -- On a real server always true, also when the first requests fail. In Studio every name gets "Test_" in front
Store.memory()                             -- tests: use memory, start empty. Every value is kept as JSON text (so a saved table is a copy), no pauses,
                                           -- names and keys over 50 letters are refused as Roblox does
Store.trouble = fn(what, key) -> text, written       -- tests: text = this request fails with it. written = true: it was written, only the answer got lost. fn may wait
```
### Profiles: one saved game per player. Its life: section 7
```lua
Profiles.start()                     Profiles.step(now)
Profiles.get(player) -> data or nil  -- the living table. nil = not loaded yet or already gone
Profiles.all() -> { [player] = data }
Profiles.save(player) -> ok          -- waits. true = this state or a newer one is in the store. Only for important moments
Profiles.tell(player, { coins = 5 }) -- small news for the player's screens (message "me")
Profiles.safe(player) -> bool        -- false: loading failed or no good save for a while. He may not send, stand or bid
Profiles.new() -> data               Profiles.learned(data) -> data      -- he counts as somebody who knows the game: lesson, first guests, all hints
Profiles.enter(player) , Profiles.leave(player)       -- the game calls them by itself, tests call them by hand. Both wait
Profiles.crash()                     -- only tests: forgets everybody without saving, as a dying server does
Profiles.time = os.time              Profiles.kick = function(player, text) player:Kick(text) end      -- a test can replace both
```
### Stock: the only place that changes coins and items
```lua
Stock.coins(player) -> n                         -- free coins, without what is held          Stock.all(player) -> n     -- with it: what the player sees
Stock.earn(player, n, why)
Stock.pay(player, n, why) -> bool                -- false: not enough free coins, nothing happened
Stock.fine(player, n, why) -> n                  -- takes at most n, never below 0
Stock.hold(player, key, n or nil) -> bool        -- keeps coins aside, for example for the highest bid. The same key again = new amount, nil = free again
Stock.held(player, key) -> n or nil
Stock.why(player, n) -> text                     -- why he cannot pay n: "Not enough coins!", or, when only the held coins are missing, "Some of your coins are busy. Try again in a moment!"
Stock.items(player) -> { [uid] = item }          Stock.get(player, uid) -> item or nil
Stock.free(player) -> n                          -- free places in the back room (0 = full)
Stock.slot(player) -> n or nil                   -- first empty shelf slot
Stock.add(player, item) -> item                  -- into the back room, also when it is full: look at Stock.free before you buy
Stock.remove(player, uid) -> item or nil
Stock.move(player, uid, to, price) -> true or false, reason
Stock.touch(player, item)                        -- you changed something inside the item, the player gets the new view
Stock.view(item) -> table                        -- what the owner may know
Stock.start()                                    -- wishes shelve, unshelve, price, sticker, scrap, claim
```
`why` is one word for the statistics: `customer, stall, shopper, auction, refund, tool, snack, upgrade, rank, daily, bounty, gift, scrap, row, expert`. After every change Stock fires `coins`.
### Progress: Eye Points, reputation, Guidebook, the next goal
```lua
Progress.start()                     Progress.step(now)
Progress.eye(player, points)         Progress.rep(player, by)
Progress.found(player, id)           -- this item is now in the player's book. Tells him so: "New in your Guidebook: Boltbot!", or "All Robots found! They sell for 5% more!"
Progress.fair(player, id) -> 1 or 1.05                -- family bonus
Progress.pull(player) -> 0.8 .. 1.25                  -- how fast people come
Progress.rich(player) -> 0.7 .. 1.5                   -- how much more often customers bring something Rare or better
Progress.rank(player) -> 1 .. 5
Progress.stat(player, name, by)
Progress.goal(player) -> { text, icon, have, need, go }
Progress.trades = fn                                  -- Offers sets it: may he trade with others? false = no, then nobody asks him to send something
```
It listens and does everything that belongs to it, so **nobody else gives Eye Points or reputation**: `over` → `deal.over.eye` and `deal.over.rep`. `sold` by a shopper and not fake → reputation. `sold` (to a shopper or at the auction) and `bought` at the auction, not fake → `found`. **Never `bought` from a customer or at a stall:** the book would tell him that it is real. `returned`, `laughed` → reputation, but not with away = true. `called` and right → Eye Points (`lot` → `Config.EYE.call`, `special`, `daily`). `claimed` with `odd` → `Config.EYE.odd`. `caught`, `called`, `fooled`, `sold` → `stats`.
**The goal** is the first that fits: his two arranged customers as long as `first.guests` < 2 ("Serve your customers!", go = `shop`), in his first 3 market days a proven fake that he can send, as long as he has never seen an auction to the end ("Send your fake to the auction!", go = `tonight`), something in the back room and an empty shelf ("Put your Boltbot on the shelf!"), no guess today ("New Fake of the Day!", go = `daily`), the next tool, the next shop, the special item of tonight (not in his first 3 market days) as long as he has less than 2 x V of its level (`workspace.Special`: "Tonight: a Legendary! Bring $12,000", have = `Stock.all`, need = 2 x V, go = `tonight`. From the Corner Shop on it comes even before the next shop, when he has at least half of the sum already), the next Eye Rank, and at last the collection ("Find all collectibles!", go = `book`, need = `#Catalog.launch`). Only who has found them all has no goal (nil), until a weekly drop brings new ones. `have` and `need` are numbers for a bar or missing. `go` = what a tap on it opens: `stock`, `daily`, `tools`, `upgrade`, `tonight`, `book`, or `shop` ("Serve your customers!": it serves when somebody waits and he is near his counter, otherwise it brings him home). As long as his first real auction can be reached the device shows "Go to the auction!" instead. Sent as `me.goal` whenever it changes (looked at once a second).

### Models: items you can see
```lua
Models.start()                                      -- loads the shapes in the background, Boltbot first, all together about 15 seconds
Models.light(item, parent, cf, w, h, d) -> Model    -- few parts: shelves, stalls, counter. cf = bottom centre, the front looks to where cf looks (like a marker)
Models.full(item, parent, cf, w, h, d) -> Model     -- every detail and the wear: stage, Fake of the Day
Models.give(player, item) -> key                    -- full copy that only this player gets: PlayerGui.Looks.<key>. For everything somebody inspects
Models.drop(player, key)
Models.world("Shelves", 3) -> Folder                -- workspace.GameWorld.Shelves.3, made when it is missing
Models.hide(thing, bool)                            -- takes something of the map away (example goods) or puts it back
Models.tag(part, price or word or nil)              -- writes a price tag of the map: 120, "SOLD", nil = nothing on it
Models.ready(id) -> bool                            -- all shapes of this item are loaded. In the first 15 seconds of a server Counter brings only such items, as long as there are some (looks at up to 20 before it takes one that is not ready)
Models.step()                                       -- builds what waits, a little in every frame
Models.off = true                                   -- tests: all of this answers, but nothing is built or changed. Outside of the running game it starts like that
```
**All of them answer at once.** While the shapes of an item are still loading its model is empty and fills itself later; destroying it before is fine. When the last part is in, the model gets the attribute `Parts` = number of its BaseParts. **A screen shows a model only when `Parts` is there and so many BaseParts have arrived:** a rivet that is still on its way looks exactly like a fake. `PlayerGui.Looks` is a ScreenGui (Enabled = false, ResetOnSpawn = false), so it survives a new character. Models in the world get `ModelStreamingMode = Atomic`. Every part of a finished item is called `Part`, only `Root` and `Far` keep their names (`ItemIdle` needs them): the builder's own names give fakes away.
### Sales: one player buys from another. Safe, also when the server dies in the middle (section 7)
```lua
Sales.start(seller, buyer, { item =, pays =, gets =, refund = bool }, done)      -- the thing lies in data.auction.item of the seller. done(sold, item) when it is decided
```
### Shops: who owns which shop, and how it looks
```lua
Shops.start()                        Shops.step(now)
Shops.plot(player) -> 1..8 or nil    Shops.owner(plot) -> player or nil
Shops.spot(plot, "InspectSpot") -> CFrame or nil      -- always asks the building that stands there now (the building changes with the level)
Shops.level(player) -> 1 to 4        Shops.info(player) -> Config.SHOP[level]
Shops.near(player) -> bool           -- in his own shop. Without a character (tests): Shops.nearInTests, normally true
Shops.go(player, where) -> bool      -- brings him to "shop", "auction", "stalls", "tools", "daily"
Shops.build(plot, level)             -- swaps the building at once (writes BuiltAt). Nothing happens when Models.off is set. All markers are new ones afterwards
Shops.put(player, cf)                -- brings him exactly there. Loads the place first (RequestStreamAroundAsync in a task.spawn)
```
Everybody arrives at the gate. Only who is still learning (`data.tut` below `Config.LEARNED`) starts at his own counter.
No free shop at `ready` (a ninth player): `Profiles.kick(player, "This market is full. Please join another one!")`.
Listens to `stock`, `price`, `level`, `ready`, `leaving`. Wishes `upgrade`, `go`, `look`, `lookTest`, `lookDone`. Writes `Owner, Name, Level, Stars, Fooled1 .. Fooled4` into `Live`.

### Forge: makes items. Deal: the rules of one talk. Both only calculate
```lua
Forge.customer(rng, { level = 1, tools = { scale = true }, rich = 1, rank = 1, last = "boltbot" }) -> item       -- keeps the fair rule
Forge.stall(rng, special, taken) -> item  Forge.house(rng) -> item         Forge.special(rng, taken) -> item     -- taken = { [id] = true }: not these, as long as something is left
Forge.daily(day) -> item                  -- the same on every server
Forge.make(rng, { id =, level =, fake = true/false/nil, tier =, seen = { "count" }, tools =, wear = "scratched"/false/nil, odd = "count", eyes = true, dark = true }) -> item        -- dark: the UV mark does not have to be wrong when only one mistake is visible
Forge.uid(rng) -> text
Forge.read(item, what) -> value, wrong    -- what a tool shows. weight -> "80 g",  uv -> { mark = "star", at = "left foot" } or {} (nothing glows),  serial -> "8-48213" or "" (no number)
Forge.tests(item, { weight = true }) -> { weight = "80 g" }                                    -- for the views
Forge.flaws(item) -> { count = "Only 5 rivets", weight = "80 g instead of 120 g" }             -- for the explanation afterwards

local deal = Deal.new({ kind = "counter" or "stall", item =, tools = data.tools, hearts = 3, now = now, rng = rng, ask =, low =, fixed = bool, who =, book =, only =, patient = bool, short = bool, soft = bool, hide =, tip = })
deal:act("wrong", { what = "count" }, now) -> true or false, reason
deal:cost("offer", 62) -> n               -- what he would have to pay for this step right now (buy, offer, cheap). 0 = nothing
deal:pause(now)   deal:go(now)            -- the clock stands still while the talk is put aside
deal:view() -> table                      deal.over -> nil or table                deal:step(now)
```
### Desk: one talk per player
```lua
Desk.start()   Desk.step(now)
Desk.open(player, deal, { over = fn(player, deal), may = fn(player, deal) -> bool, reason }) -> true or false, reason     -- "busy" when he is talking already
Desk.deal(player) -> deal or nil
Desk.close(player)                   -- puts the talk aside, nothing has happened. Desk.open with the same deal goes on where it was
```
**Only Desk trades.** Before `buy`, `offer` and `cheap` it looks at `deal:cost`: not enough free coins, no free place or `may` says no → `false, reason`, the talk goes on and no heart is lost. Otherwise in one go: `deal:act`, `Stock.pay`, `Stock.add` (with `paid`, `from`), `Bus.fire("bought")`. It also pays the reward and fires `caught`. Then `Bus.fire("over")`, then `over(player, deal)`. Counter and Stalls only move the figure or mark the place as sold. They never touch coins or items.
Desk gives the player the full model (`Models.give`) while the talk is open and sends the message `deal` after every step. It closes a talk at the counter as soon as the owner is not in his shop any more.
### People and trade
```lua
Counter.start()   Counter.step(now)
Counter.bring(player, item, { look =, ask =, low =, hearts =, book =, only =, patient = true, short = true, soft = true, hide =, tip = })    -- tutorial: this customer comes next. What these mean stands in the head of Deal
Counter.pause(player, bool)                                                                         -- no normal customers
Counter.clear(player)                -- tutorial was skipped: his talk at the counter ends without anything happening, and everybody in the line goes away
Shoppers.start()  Shoppers.step(now)     Shoppers.comeNow(player, uid)                              -- tutorial: one comes and surely buys this
Shoppers.absent(player, 8) -> news or nil                                                          -- only for the Door: as if he had been away for so many hours
Stalls.start()    Stalls.step(now)       -- goods of the four stalls, new every day
Extras.start()    Extras.has(player, "cup") -> bool                                                 -- tools and snacks
```
### Offers: what costs Robux
```lua
Offers.start()    Offers.step(now)
Offers.has(player, "gold") -> bool               -- does he have it now? Ask again every time: a pass can be a free trial or be paid back
Offers.look(player, "stamp") -> id or nil        -- what he wears: "stamp" -> "kit" or "gold", "fx" -> "stars", "thunder", "fireworks". What he tries out goes first
Offers.throw(player) -> bool                     -- takes one of his throws          Offers.trades(player) -> true, false or nil    -- may he trade paid things? (Roblox decides that by country.) nil = no answer yet, so not now
Offers.throws(player, 3)                         -- a present: so many throws more. No toast, whoever gives them says so
Offers.first(player) -> bool                     -- he hosts the next auction         Offers.begin(here) -> { player, music, lights } or nil    -- the auction begins, who is the host?
Offers.receipt(info) -> bool                     -- every receipt of Roblox comes here (Offers.start connects it). true only when the gift is saved
```
The list is `Config.OFFERS`, the numbers of the show `Config.SHOW`, the why `Monetization Plan.md`. **It sells looks and show, never coins, things, answers, tools, luck or shelves.** An offer with `asset = 0` has no number at Roblox yet: everybody sees it with SOON!, nobody can buy it.
- **Exactly once.** Roblox repeats a receipt until we say "Processed". The gift and the number of the receipt (`extra.paid`) go into the saved game together, and only when that is saved we say yes. So nothing is lost and nothing comes twice. The device never says that something was paid, it only opens the window of Roblox.
- **A pass is never saved as his.** Only Roblox knows (`UserOwnsGamePassAsync`). We ask when he comes, when he opens the window, when a new part of the day begins and after a purchase. A trial can end at any time, so a pass never gives something that stays. During a trial (`GetPassOwnershipAsync`: not `Owned`) the price stays on the button, so he can keep it.
- **Roblox has a shop of its own** in the menu of every game. It may sell what our window would refuse. A second Kit brings 10 throws, and whoever has a show always sees the row where he takes his turn.
- **Nobody is asked for Robux during the auction.** Who has no throws sees no buttons there. A card comes at most once per offer (`Config.SHOW.cards`), by itself only right after an auction that was good for him: he has seen it to the end, has not bought a fake, and his own fake was not busted (`OffersScreen.watch`, kind `card` in `Line`).
- **The host.** Everybody who has a show stands in a line. When the auction begins, the first one in line who stands at the stage is the host: his name, his music and his lights are on, his place is the desk (`spot = 9`). He calls and bids like everybody else. A show that was not used stays his. Everybody hears about every change of the line, so the place beside the price is always the real one. A turn that is not paid yet is kept for 2 minutes (once), and when the bell rings it goes behind the paid ones. Who hosts is remembered by `UserId`: after a lost connection it is still his evening. While he hosts, `extra.on` stands in his saved game: when the server closes or dies in the middle of his show, he gets it back.
### Day and auction
```lua
Clock.start(now)  Clock.step(now)        Clock.phase, Clock.ends, Clock.day
Clock.skip()                             -- only for testing (Door): the part of the day that runs now ends with the next step. In the phase "Auction" it does nothing
Clock.busy = nil or fn() -> bool         -- Auction sets it: as long as it says true the phase "Auction" goes on. Without it the phase takes 60 seconds
Clock.still = nil or fn() -> bool        -- Tutorial sets it: true = somebody is here and everybody is a beginner. Then the phase "Shop" does not get shorter
Clock.soon(now)                          -- only Tutorial calls it, when the time goes on because the last beginner is done: at most Config.DAY.SOON seconds of the phase "Shop" are left
Auction.start()   Auction.step(now)      Auction.busy() -> bool       Auction.run -> the AuctionRun of the big show or nil. Only tests look at it
Auction.practice(player, { { item =, mine = bool, bots = "real", "fake" or nil }, ... }, number of computer bidders, over, stamped) -> stop
	-- tutorial: a small one only for him, wherever he stands. Coins and items are as real as in the big one. bots = what the computer bidders call in this lot.
	-- Every stage there lasts up to Config.LOT.PRACTICE seconds, nobody is hurried. Only what he has begun himself goes on alone: 2 seconds after his sentence the bids begin, his first
	-- bid leaves at most Config.LOT.BID seconds. On his own thing the bots bid every Config.BOTS.quick seconds, and it is over Config.LOT.QUIET seconds after the last bid.
	-- The stamp comes after Config.LOT.STAMP seconds, then it waits for NEXT
	-- over(player) when it has ended by itself. stop() ends it at once, as if he had left: his own thing goes into the back room, over is not called
	-- stamped(player, n): lot n has had its stamp, and in the same moment coins and things have changed hands. Whoever stops it before that has changed nothing
```
**AuctionRun: only the rules of the show.** It knows no coins, no Stock and no players, only people. Auction is built on top of it.
```lua
AuctionRun.new({ id = "big" or "practice", of = 5, people = { person, ... }, rng =, now =, finish = Bots.finish,
	next = fn(n) -> { item =, seller = person id or nil, sellerName = "Ann" or nil, special = bool, line = "..." or nil, bots = "real" or "fake" or nil },      -- asked right before lot n begins. bots = what all computer bidders call (the lesson, and his first own fake), kept in run.lot.bots
	on = fn(what, data) }) -> run
-- next can also give: fx = "stars" (the effect of the seller). Everybody sees fx only together with the truth
--                     easy = true: all computer bidders believe the seller's fake on purpose (his first one on the big stage), and he hears so after the stamp
-- person = { id = UserId or "bot1", name =, bot = true or nil, look = "bear_2" or nil, spot = 1..8 (9 = the desk of the host) or nil, purse = 450, tests = 2, gold = true or nil (Gold Card: golden sign) }
-- purse = what he may spend in all lots together. The run takes what he pays off it
run:step(now)            run.n, run.stage, run.began, run.ends (when this stage began and when it ends), run.people, run.lot (run.lot.item: only for Bots and the server)
run:join(person)         -- somebody comes, he plays from the next lot on (or the one in inspect). The same id again: old purse, tests, call and row
run:leave(id)            -- goes away from the stage, a bid of his stays          run:gone(id)       -- left the server
run:call(id, fake)   run:bid(id, price)   run:test(id, tool)   run:line(id, n)   run:skip(id, n, stage, lead)        -> true, answer  or  false, reason
run:next(id) -> small, big or nil          -- what he may bid now. Own lot, leading, purse and 2 x V are looked at
run:view() -> lot        run:mine(id) -> lotMe without key or nil          -- the tables of section 8, never the truth before the stamp
run:results() -> results                   -- section 5
-- on:  "lot" a lot begins    "change" view or mine is different    "stamp" (data = result)    "over" all lots are done
-- result = { n =, item =, special =, seller =, truth = "real" / "fake" / "odd", busted =, price = n or nil, winner = id or nil, right = { [id] = bool }, coins = { [id] = for his row }, fooled = 3, ran = "seller" / "bidder" or nil }
Bots.make(rng, count, taken names) -> people       Bots.step(run, rng, now)       Bots.finish(run, rng, now)      -- all calls and bids they still want to make, at once
```
"odd" counts as REAL, for the calls and for the sale. The seller's own lot counts for his row: `coins[id]` is there, `right[id]` is nil (no call, no Eye Points, no `called`). Auction holds the coins first (`Stock.hold(player, "auction", price)`), then `run:bid`, and puts the old amount back when it says no.
### The rest
`Drops` (a new family of collectibles on its day, `Config.DROPS`. `Rules.drops(day)` opens it, on the devices too), `Daily` (Fake of the Day. `Daily.card(player, 6)` is only for the Door), `Boards` (4 leaderboards, newspaper: what a fake has brought is no news, only how many people it has fooled, and no name ever stands beside something that was lost), `Stats` (numbers for the creator page. `NeverWrong` tells the owner once that somebody has called very often on one visit and was nearly never wrong, `Config.NEVER_WRONG`: there may be cheats. Nobody is punished. The first visit is a funnel of 13 steps: joined, ready, serve, pointed, robot, shelf, buy, lot, auction, open, guest1, guest2, night. Other events of it: Skip, Loaded, Gone, Left, Back, Card, Hint. `Stats.step1(player, name)`, `Stats.skip(player, step)`, `Stats.hint(player, id)`: Tutorial calls them), `Notes` (the log of the server gets one line for each person after every auction, and when somebody leaves: how long until the robot, how many right calls, how many of his fakes were sold. For the test day, it only listens), `Tutorial` (the lesson, the two arranged customers, and which hints he knows. `Tutorial.again(player, 1 to 3)` is only for the Door), `Badges` (the badges on his Roblox profile, `Config.BADGES`. While their numbers are 0 nothing happens), `Door` (orders for testing, only in Studio: `coins`, `item`, `tools`, `shop`, `learned`, `lesson 2`, `hints`, `next`, `night`, `away 8`, `daily 6`, `offer`, `wish`, see the head of the file), `Main`.

## 5. Messages
All go through `Net` and through one RemoteEvent, the answers too. So everything arrives in the order in which it was sent, and a window may count on it: when its answer comes, `State` knows already what the server has changed. A wish answers `true, answer` or `false, reason`. No answer in 30 seconds is `false, "offline"`. The reason is a short sentence the player can read ("Your back room is full!") or one word without a space for the code (`late`, `gone`, `busy`, `again`, `proof`, `unknown`, `only`, `nobody`, `loading`). Everything with a space in it is shown to the player.

### From the player
| Wish | Fields | What | Who |
|---|---|---|---|
| `hello` | | everything a starting game needs: `{ me, items = { [uid] = view }, deal, lot, lotMe, daily, tut, news = { toasts }, away }`. `false, "loading"` while the saved game is not there yet | Main |
| `serve` | | start talking to the customer at my counter (goes on where a talk was put aside). `false, "nobody"`: nobody is there or on his way. `false, "wait"`: he is still walking up | Counter |
| `deal` | `act: word, what: word?, price: int?` | one step in the running talk, section 8. `act = "aside"`: the cross in the window, puts the talk aside (not in the tutorial) | Desk |
| `stall` | `stall: word, slot: int` | look at a thing on a stall, starts a talk. Not during the lesson | Stalls |
| `look` | `uid: word` | inspect my own item: `{ key, item = view }` | Shops |
| `lookTest` | `uid: word, tool: word` | use my tool on my item: the new view | Shops |
| `lookDone` | | put it back | Shops |
| `shelve` | `uid: word, slot: int?, price: int?` | onto a shelf (no slot: the first free one) or onto a stand (101 to 104, no price) | Stock |
| `unshelve` | `uid: word` | into the back room | Stock |
| `price` | `uid: word, price: int` | new price | Stock |
| `sticker` | `uid: word, mark: word` | my own note: only `REAL`, `FAKE` or an empty text, everything else is `false` | Stock |
| `scrap` | `uid: word` | throw away for 5% | Stock |
| `claim` | `uid: word, what: word` | "This is a Factory Error!" with the visible mistake he means. Once per item. Answer `odd` (right: `state = "odd"`), `fake` (the mistake is there, but it is a fake: `state = "fake"`) or `fine` (nothing is wrong there). A wrong claim (`fake` or `fine`) costs `Config.ODD.fee` of V: `Stock.fine(player, n, "expert")`, it never fails because of too few coins. The button says so before | Stock |
| `send` | `uid: word?` | this item goes to tonight's auction, nothing = none | Auction |
| `stand` | | bring me to my bid stand, I take part. Ends a running talk without anything happening | Auction |
| `leave` | | I go away from the auction: back to my shop, `lotMe` = `false` | Auction |
| `call` | `fake: bool` | my secret call | Auction |
| `lotTest` | `tool: word` | one of my tests | Auction |
| `bid` | `price: int` | section 8. Otherwise `false, "late"` | Auction |
| `line` | `n: int` | the seller's sentence, 1 to 12 (`lotMe.lines` has all of them, the first three are others every time. Small auction: only three). The filter of Roblox reads it first (`Auction.passes`): no answer or a no = `false, "Try another one!"` | Auction |
| `throw` | `what: word` | `rose`, `confetti` or `tomato` flies to the item. Only after the stamp, only who takes part, at most `Config.SHOW.most` per item, tomatoes only at a busted fake | Auction |
| `offer` | `act: word, id: word?, music: word?, lights: word?` | `open` he looks at the offers, `seen` he has seen the card, `wear` puts it on or takes it off, `buy` may he buy it now (then the device opens the window of Roblox), `stop` he has closed that window, `host` he takes his turn with a show he has. Answer of `buy` and `host`: his place in the line | Offers |
| `skip` | `n: int?, stage: word?, lead: bool?` | go on when all agree. The three say what he saw when he pressed. When it is not so any more, the answer is `late`: he meant something else | Auction |
| `tool`, `snack` | `id: word` | buy it | Extras |
| `upgrade` | | next shop level | Shops |
| `go` | `to: word` | bring me there: `shop, auction, stalls, tools, daily` | Shops |
| `daily` | | look at the Fake of the Day: `{ key }` | Daily |
| `vote` | `fake: bool` | my one guess of today: `{ right, truth, tier, flaws, coins, eye, fooled = { n, wrong } or false, card = { marks, full } }` | Daily |
| `tut` | `act: word` | the lesson: `next` (into the small auction), `skip`, `open` (he has closed the window at its end) | Tutorial |
| `hint` | `id: word?` | he knows this one now (`Config.HINTS`). Without id: show all of them again | Tutorial |
| `settings` | `music: int, sound: int, voice: int?, buzz: bool?` | 0 to 10, buzz = phones shake | Progress |

### From the server
| Message | To | Content |
|---|---|---|
| `me` | one | changed parts of `me` (section 7). `false` = gone |
| `item` | one | view of an item that is new or changed |
| `gone` | one | `{ uid }` |
| `deal` | one | `deal:view()`, after every step. After the end once more with `over`. `false` = the talk was put aside |
| `lot` | all who are not `Learning`, or one in the practice auction | state of the lot, section 8 |
| `lotMe` | one | my own part of the lot. `false` = I do not take part any more |
| `results` | everybody who took part | `{ day, eyes = { name, by, n, also }, bluff = { name, by, id, n, also }, bargain = { name, by, id, price, worth, also } }`, by = UserId, parts can be missing. also = `{ { by, id } }` (bargain: with price and worth) when others were just as good, they have won too |
| `toast` | one | `{ text, kind = "good", "bad", "info", icon = word?, coins = n?, long = true? (it stays longer), later = true? (it waits until nothing else is shown and the stamp of the auction has come down) }` |
| `sold` | one | `{ uid, id, price, slot, paid = what he has paid for it himself }`: coins fly |
| `open` | one | `{ gift = 100?, party = bool }`: the lesson is over, the window YOUR SHOP IS OPEN comes. Also in `hello` until he has closed it once, there as an empty table |
| `away` | one | WELCOME BACK: `{ hours, coins, sold = { { id, price, new = true? } }, back = { id }, empty = free places on his shelves }`. In `hello`. As a message only from the Door |
| `back` | one | `{ uid, id, price, text, flaws }`: a fake of mine was noticed or brought back. price = 0: he only laughed. The screen shows the item with rings around the mistakes |
| `rank` | one | `{ n, gift }` |
| `throw` | all | `{ by = UserId, what, n }`: something flies to the item on the stage. Every device draws it |
| `daily` | all | `{ fooled = { n = guesses of today, wrong } }` new numbers, `false` as long as the store has not answered (`Rules.fooled` makes the words). In `hello` and after my guess the whole table: `{ day, id, done, fake (my guess), right, truth, tier, flaws, fooled, card = { marks = { true, false }, full = 2 } }`, truth and flaws only when done |
| `tut` | one | `{ step = "robot", n = 1, of = 3, again = true? (he has come back in the middle of it) }`, `false` = finished. The same in `hello.tut`. What to press the device finds out by itself |

## 6. Live: what every device may know
Folders with attributes in `ReplicatedStorage.Live`. They describe a state, not an event: somebody who joins later sees the same.
- `Live.Shops.<1..8>`: `Owner` (UserId or 0), `Name`, `Level`, `Stars` (0 to 5), `Fooled1` .. `Fooled4` (so many people believed the fake on this show stand. Only there when it is a proven fake or a trophy and the number is above 0, so it tells no secret), `Open` (Grand Opening Kit: the glowing OPEN sign), `Gold` (Gold Card: his name in gold). Only Offers writes these two. `Cards` (golden eyes: so many cards of the Fake of the Day are full, only Daily writes it).
  - `Folk.<id>`: one figure. `Look` (`bear_2` = figure in `ReplicatedStorage.GameAssets.Figures`), `Role` (`seller`, `shopper`), `Spot`, `At` (server time when he started walking there, the walk takes `Config.CUSTOMERS.walk` seconds), `Item` (id he carries, or nothing), `Mood` (`normal`, `happy`, `angry`, `panic`, `love`), `Say`, `SayAt`.
  - `Spot`: `counter`, `line1`, `line2`, `slot1` .. `slot16` (looks at this shelf), `out` (walks away to the street).
- `Live.Stalls.<Toys, Lost, Antiques, Gadgets>.<1..6>`: `Id`, `Price`, `Special`, `Sold`.
- `Live.Boards`: `<Richest, Bluff, Collectors, Eyes>` with `Name1`, `Value1` .. `Name8`, `Value8`. `Next` with `Name1` .. `Name4`: who has sent something in (never what). Attributes `Headline` and `Host` (who hosts the next auction, Offers).
- Attributes of `workspace`: `Phase`, `PhaseEnds`, `Day`, `DayLength`, `NextAuction`, `Look` (`Day`, `Bell`, `Night`) and `Waits` (true: the shop time stands still, see section 8), only Clock writes them. `Special` (level of the special item of today) and `Reveal` (`REAL`, `FAKE`, nil before the next item), only Auction writes them. `Host` (name), `HostMusic`, `HostLights` (ids from `Config.SHOW`): the host of the show that runs now, nil without one, only Offers writes them. `Drops` (number of the UTC day, only Drops writes it): the devices open the same families with it. `Shop1` .. `Shop8` (level of the building on this plot, only Shops writes them). `Reveal` comes `Config.LOT.FALL` seconds after the truth in `lot`: so long the big stamp needs to fall.
- Attributes of the player: `Plot`, `Rank`, `Learning` (true until his tutorial is over or skipped). Folder `leaderstats`: `Coins`, `Eye Points`.
- Models the game makes in the world lie in `workspace.GameWorld`: `Shelves.<plot>.<slot>`, `Counters.<plot>`, `Stalls.<name>.<slot>`, `Stage.Lot` (attribute `N` = number of the lot), `Daily.Item`.

## 7. Data
**Item** (only on the server)
```lua
{ uid = "k3f9x2ab71", id = "boltbot", serial = "B-48213",
  fake = nil or { tier = "Good", count = true, color =, label =, seams =, weight = true, uv = 1 or 2 (which of Catalog uv.wrong), serial = true, eyes = true (only the first robot of the tutorial) },
  odd = nil or "count",                          -- Factory Error: real, but with this visible mistake
  wear = nil or { kind = "scratched", k = 0.8, seed = 4711 },
  at = "back", 1..16, 101..104 or "auction",  price = 100 (on a shelf),
  paid = 76, from = "customer", "stall", "auction", "gift",  sticker = "FAKE",
  tested = { weight = true },                    -- what the owner measured
  state = nil, "real", "fake" or "odd",          -- what is proven. nil = nobody knows
  claimed = true, bonus = true, ran = jobId, fooled = 12, trophy = true }   -- trophy: never for sale again, only for the show stands. ran = game.JobId of the server where it was on the stage last
```
**View** (what the owner gets): `uid, id, at, price, paid, from, sticker, state, worth` (`Rules.worth`), `wear = { kind }`, `tests` (`Forge.tests`, only what is in `tested`), `flaws` (only when state is `fake` or `odd`), `trophy, fooled, claimed`, `ran` (true: it was on the stage of this server already, so it cannot go there again. Otherwise nil). Never: `fake`, `odd`, `serial` as such.

**Profile** (saved)
```lua
{ v = 1, lock = { id = ..., at = ... }, coins = 300, rep = 40, eye = 0, shop = 1, tools = {}, items = { [uid] = item }, found = {},
  refunds = 0 (bad buys at the auction paid back), saved = 0 (returned fakes paid by the market), waited = 0, gift = "server/day" (last gift),
  stats = { days =, sold =, caught =, fooled =, calls =, right =, best = }, settings = { music = 5, sound = 8, voice = 8, buzz = true },
  daily = { day = 20812, fake = true, right = true }, card = { marks = { true, false } (every guess of this card, right or wrong), full = 2 (cards that are full) },
  tut = 0, first = { lot = 0..2 (things of the small auction whose stamp has fallen), gift = bool (has the $100), open = bool (has closed the window at the end), guests = 0..2 (arranged guests that are over), believed = bool (his first own fake in a real auction is over) },
  hints = { offer = true } (what he knows already), snacks = { day = "server/day", cup = true }, joined = os.time(), left = os.time(),
  auction = nil or { item = item, sale = nil or id }, buys = { [sale] = true }, news = { { text, kind, icon } }, lost = {},
  extra = { throws = 3, hosts = 0 (shows he has not used yet), visits = 2, nights = 5 (auctions he saw to the end), sales = 1 (things he sold there), kit = true or nil,
    look = { stamp = "kit", fx = "stars" } (what he has chosen. false: he wants none. What he tries out in a free trial is not saved), seen = { gold = true } (cards), paid = { [receipt] = time }, week = 2952 or nil (week of his last free show), on = "hosts", "week" or nil (he hosts right now, with a show he has bought or with the free one) } }
```
"server/day" = `game.JobId .. "/" .. Clock.day`: every server starts with day 1.
**`me`** (what the screens get): `coins` (`Stock.all`), `rep, eye, shop, tools, found, stats, settings, tut, first, hints, snacks, safe` (Profiles), `plot` (Shops), `goal` (Progress), `send` = uid for tonight (Auction), `extra` = `{ throws, hosts, owns = { [id] = true }, show = { the offers he sees }, look = { stamp, fx }, turn = his place in the line of hosts, waits = how many stand in it before him, trial = { [id] = true }: passes he only tries out, card = the offer whose card he should see, nights = auctions he saw to the end, trades = false when Roblox does not let him trade with others }` (Offers makes this from the saved `extra`, that itself is never sent). For `hello` Profiles gives all fields that stand in the profile. **Afterwards whoever changes a field sends it in the same moment** with `Profiles.tell`: `coins` Stock, `rep, eye, found, stats, settings` Progress, `shop` Shops, `tools, snacks` Extras, `tut, first, hints` Tutorial (`first` also Auction), `safe` Profiles, `extra` Offers.
**Who writes what everybody sees of a player:** `leaderstats` and `Rank` Progress, `Plot` Shops, `Learning` Tutorial. **`stats`:** `days` = market days he was there, `sold` = things sold, `caught` = fakes caught, `fooled` = people fooled at auctions, `calls` and `right` = REAL/FAKE calls, `best` = the highest price he ever got for one thing.
**`news`**: what the player could not see because he was away or in a talk (a refund while he left, how his sale ended). Comes once with `hello`, then it is emptied. At most 6.

### Life of a saved game (only Profiles touches it)
Store `Players_v1`, key `"User_" .. UserId`.
1. **Lock.** The saved table has `lock = { id = GUID of this visit, at = os.time() }`. Loading is always `update`, never `read`. If a lock of another visit is younger than `Config.SAVE.lock`: change nothing, ask again every 5 seconds. Meanwhile `hello` answers `false, "loading"`. After 120 seconds kick him: "Your shop is still open on another server. Please join again in a minute." A lock is never a reason to start a new game. No lock or an old one: write your own lock and take what stands there, or `Profiles.new()` if there is nothing.
2. **Saving.** Every `Config.SAVE.every` seconds per player, everybody at his own random moment. Inside the `update`: only if `old.lock.id` is still mine, write the living table with a new `at`. Not mine any more: change nothing, answer false, kick him with the same sentence. At most one save per player waits in line, a new wish joins one that has not started yet.
3. **Leaving**, in this order: `leaving` (listeners give back, nobody waits), from this moment `Profiles.get` = nil, then the last save with `lock = nil` and `left = os.time()`. It does not give up: after 5 failed tries again every 15 seconds, until it is written, another lock stands there or the server closes. A second `leave` for the same player changes nothing and only waits for the first.
4. **Left while loading.** `Profiles.leave` during `enter` waits for `enter`. After every answer of the store `enter` looks at `player.Parent`. He is gone: one more `update` that sets `lock = nil` and changes nothing else. No `ready`, no `leaving`, and he never comes into `Profiles.all()`.
5. **The server closes** (Main): `game:BindToClose` → `task.spawn(Profiles.leave, p)` for all players at the same time, then `Store.flush(25)`. No leaderboards at this moment. Only the last guesses at the Fake of the Day are still counted (Daily).
6. **Old and new saves.** Inside the loading `update`: `old.v` bigger than `Config.VERSION`: change nothing, no lock, kick him: "The game was updated. Please join again!" After it, before `ready`, in this order: `Profiles.steps[v](data)` makes version v + 1 out of v, one after the other. Missing fields come from `Profiles.new()`, also inside `stats` and `settings`. Items with `at = "auction"`, on a shelf the shop does not have, or the second one on the same shelf: `at = "back"`. An item whose `id` is not in Catalog goes into `data.lost[uid]` and is never deleted. Then the open sales (below).
7. **Not loaded** (the store gives no answer after all tries): he plays with `Profiles.new()` and a finished tutorial, `Profiles.safe` = false, he is told so, never saved and touches nobody else: `send`, `stand` and `bid` answer `false, "Your saved game is not here right now. Please join again later."`, Boards never writes his numbers. The same no as long as somebody's last good save is older than `Config.SAVE.lock` seconds.

### Selling to another player (Auction and Profiles)
If only one saved game changes (Busted, no bid, a computer bidder buys, items of the game), change it in one go and that is all. If a player buys the item of another player, two saved games change. That is a job of its own (`task.spawn`, the show goes on). The result is fixed at the stamp:
1. **Notes:** `sale = HttpService:GenerateGUID(false)`, seller `data.auction.sale = sale`, buyer `data.buys[sale] = true`, or `"refund"` when the market pays a part of it (`refunds` goes up at once, and down again if the sale is called off). The price is held under the key `sale`, not under the key of the bids.
2. `Profiles.save` both. One answers false: notes and hold away, item back to the seller, nobody pays, both get a toast. Finished.
3. `Store.open("Sales_v1"):update(sale, function(old) return old or { pays = pays, gets = gets, item = item } end)`. pays = price minus refund, gets = price plus bonus, item = the way the buyer gets it. False: the same again every 10 seconds. **Until the answer is there no coin and no item moves.**
4. What stands in the record now counts. `off`: the same end as in 2. Otherwise in one go, for each of the two whose `Profiles.get` still answers: seller + gets, `data.auction = nil`. Buyer: hold away, - pays, item into the back room, `data.buys[sale] = nil`. The Bus events come now, not at the stamp. Then save both.
- **Loading** (Profiles does it, before `ready`, directly in the table): `data.auction` without `sale`: item into the back room. For `data.auction.sale` and every key in `data.buys`: `update(sale, function(old) return old or { off = true } end)`, then step 4 for this player. Whoever writes the record first decides, so an old server that is still running cannot finish the sale later. False: the loading has failed. What happened goes into `news`.
- Records are never changed and never deleted. While `data.auction` is there, `send` says no.

## 8. The rules of play
Numbers: Config. V = `Rules.price(id)`.

### A talk at the counter
1. The item looks like any other. `ask` = V x 0.68..0.82, `low` (secret) = V x 0.50..0.62. The same for real and fake, so the price tells nothing. 3 hearts (4 with lemonade). 90 seconds.
2. The Guidebook shows five rows: count, color, label, seams, worn (this row is called LIKE NEW?, its text is "Like new"). Every row has a WRONG! button. Tools add rows: weight, uv, serial. A tap on a row turns its place to the player. LIKE NEW? has no place of its own: as long as he has found no scratches, the thing turns slowly once around.
3. `act = "wrong", what = ...`. `what` must stand in `Config.SEEN`, in `Config.HIDDEN` or be `worn`, everything else is `false, "unknown"`: look before you use it as a key, because `item.fake` also holds `tier`.
   - `count, color, label, seams`: the item has this mistake → `found[what]`, the seller gets nervous, at the first find ask and low fall to 55%.
   - `worn`: scratched or dirty → `found.worn`, ask and low x k.
   - `weight, uv, serial`: only after the test. Wrong value → like a visible mistake.
   - Nothing is wrong there → `tried[what]`, one heart less, and ask and low x `Config.HAGGLE.miss` ("That is perfectly fine! Now it costs more."). So tapping blindly costs more than it finds. The same row twice: `false, "again"`, no heart.
4. `act = "test", what = "scale" / "lamp" / "book"`: only with an own tool, as often as you like. Shows what the tool sees, the player has to compare it himself.
5. `act = "stamp"`: FAKE! Needs at least one find that is not `worn`, otherwise `false, "proof"` and nothing happens.
   - A fake: the seller panics. Now only `send` or `cheap` are left. `send`: reputation, Eye Points, reward 10% of V (at least $10). `cheap`: you buy the fake for 5% of V, Eye Points too, but no reward. It is proven (`state = "fake"`).
   - A Factory Error: "It came like that from the factory!" He leaves offended, reputation falls.
6. `act = "offer", price`: at least ask → bought for ask. At least low → bought for the offer. Less → one heart, and ask comes 30 to 50% of the way towards low (not at all when the offer is below 60% of low).
7. `act = "buy"`: for ask. `act = "refuse"`: NO THANKS.
8. No hearts left → he leaves, reputation -1. Time over → he leaves, nothing happens.
9. **Afterwards:** everybody who did not buy learns the truth (`over.truth`, `over.flaws`, there also `worn = "dirty"`), that is how you learn. Who bought it unproven learns nothing.
10. **On the receipt of a fake that he keeps** stands SEND TO AUCTION! (wish `send`), in Shop and Bell, as long as he has sent in nothing and `Rules.sendable` says yes. Who may not trade (`me.extra.trades` = false) never sees KEEP, only SEND AWAY: a fake would be of no use to him.
- `only = { "count", "fake", "send" }` (tutorial): only these steps work, everything else is `false, "only"` and takes no heart. The names are those of the buttons: `count, color, label, seams, worn, weight, uv, serial` (`wrong` at this place), `tools` (`test`), `fake` (`stamp`), `no` (`refuse`), `offer`, `buy`, `send`, `cheap`. The view carries `only`, the screen shows no other buttons. `patient`: neither the 45 nor the 90 seconds run.
- For the two arranged customers after the lesson: `soft` = a wrong tap costs no heart and no coins. `short` = he says only one or two words, because the game talks as well. `hide = { "offer", "tools", "hearts" }` = these are not on the screen, but the server refuses nothing because of it. `tip = "worn"` or `"fake"` = what this talk is there for, the help on the device goes by it. `hide` and `tip` go along in the view.

`deal:view()` = `{ kind, id, key, ask, hearts, most, ends (nil when patient), found = { count = "Only 5 rivets", worn = "scratched" }, tests = { weight = "80 g" }, tried = { color = true }, stamped, reward, cheap, fixed, full = true (back room), who = "Rusty" (the keeper of the stall) or nil, book = { count = "2 eyes" } or nil, only, hide, tip, say, mood, over = nil or { how, price, truth = "real" / "fake" / "odd" / nil (nobody tells), tier, flaws, eye, rep, coins, uid, slot } }`. `over.uid` and `over.slot` (`Stock.slot`) come from Desk, only when it was bought.
`over.how`: `bought, cheap, sent, refused, left, time, offended`.

### A talk at a stall
The same with a fixed price: no offers, the price never moves. 2 hearts per stall, day and player (kept by UserId): after them this keeper sells you nothing until tomorrow. `stamp` on a fake ends it at once (`sent`): the keeper throws it away and you get a finder's reward of 8%. `refuse` only closes, the thing stays there. **`over` never has `truth`, `tier` or `flaws` as long as the thing stays there:** only after `stamp`. Two people may look at the same thing, who buys first has it, for the other one `may` says "Sold!" and his talk is closed. No Factory Errors, no Perfect ones.

### Customers
- One at the counter, two in line. A new one every 13 to 19 seconds divided by `Progress.pull`, five times slower during the auction (`Config.CUSTOMERS.night`). While the owner is away only one comes and waits without end.
- He puts a light copy of the item on the mat. The owner presses SERVE (`serve`). 45 seconds without service: he goes, nothing else happens.
- When a talk is over he walks off, the line moves up.
- **One customer has one Deal for his whole visit.** A talk that was put aside (auction, `go`) goes on with the same hearts, price, finds and the time that was left. Meanwhile he waits without end.
- **Fair rule:** what a customer brings can always be recognized with the tools this player owns. A Perfect fake has a mistake that one of them finds. Without tools a Perfect becomes a Good. **A Common or Rare fake with exactly one visible mistake always has a wrong UV mark**, so there exactly one visible mistake and a right mark is a Factory Error. Not promised for things a customer brings to a player without the UV lamp (`dark`: he cannot see the mark, and they may fool people at the auction) and for Epic or higher (never Factory Errors, their mark follows `hidden`).
- The item of a fresh customer is never the same as the last one. Reputation brings better things (`rich`), a higher Eye Rank brings better fakes (`Config.HARDER`).

### Shelves and shoppers
- A shelf price lies between 50% and 140% of what the item looks worth. The screen offers FAST 90%, NORMAL 100%, SLOW 125% (`Config.PRICE.choices`) and a fine setting.
- A shopper comes every 30 to 44 seconds divided by `Progress.pull` and by 1 + `Config.SHOPPERS.more` x (things for sale - 1), day and night, also when the owner is away. **Precious things stand longer** (from the Corner Shop on): each thing counts only as much as `Config.SHOPPERS.wanted` says for its level, in this sum and when he picks one. So the shelves of a big shop fill up, and the auction is the fast way to sell something dear. A lonely Legendary waits very long. He picks one of the things for sale, looks at it, decides with `Config.SHOPPERS.chance` (price divided by `Rules.worth` x `Progress.fair`), says why he does not buy ("Too expensive!"). After three in a row who found the same thing too expensive the owner gets a toast: "Nobody pays $140 for Boltbot. Try $100."
- **He takes a fake:** sometimes he notices at once (`notice`) and laughs: no money, reputation -1. Otherwise he pays and comes back 14 to 24 seconds later: refund, reputation -6. **Both times** the item goes into the back room (also when it is full), is proven fake, and the owner gets `back`. `Stock.earn` and `Stock.hold(player, "back " .. uid, price)` happen in one go, so this money cannot be spent until he is back (also when the owner leaves). The first 3 returned fakes are paid by the market (`Config.RESCUE.back`).
- A proven fake cannot be put on a shelf. It can go to the auction, on a stand or into the bin (`scrap`).
- **Found** (`Progress.found`, the Guidebook and the leaderboard Collectors): a real one that he sells in his shop, and a real one that he sells or wins at the auction, also a Factory Error or a Mythic. What he only owns does not count, nobody may tell him that it is real. A family is complete when everything in it is found, the Mythic is extra (`Rules.familyDone`): then shoppers find 5% more fair for it (`Config.FAMILY_BONUS`).
- **Show stands** (from the Corner Shop on): everything may stand there, also a real thing or one that nobody has proven yet. It is not for sale. Over a proven fake every visitor reads how many it has fooled, people and bots together: FOOLED 7 BIDDERS!
- **While he is offline:** at `ready` one shopper per 10 minutes of absence (`data.left`), at most 30, looks at the shelves with the usual chances (with only precious things there, most of them do not come in). A fake can come back meanwhile, but nobody gets angry: `returned` and `laughed` fire with `away` = true and take no reputation. **Staying away never costs anything.** `hello` brings `away` (section 5) when something was sold or came back, or when he was away for `Config.AWAY.hours` or longer. Not for somebody who is still learning.

### Auction
- **Sending in.** `send` works in Shop and Bell, one item per player. It gets `at = "auction"` and is locked: `shelve`, `unshelve`, `price`, `scrap` and `claim` answer `false, "It waits for the auction."` Only `send` (another item or nothing) gets it back. Never: trophies, proven Factory Errors (`state = "odd"`: `false, "Too precious for the auction. Put it on your shelf!"`, people bid at most 2 x V), the same item twice in one server (`ran`: `false, "Everybody here has seen it. Try it on your next visit!"`, the sentence is `Lines.seen`. The windows know it from the view, the button is gray at once). The names of the senders are on the board NEXT 5 ITEMS at once, its fifth place is the special item.
- **Taking part.** `stand` works from the bell until the last lot begins. It ends a running talk, brings him to his stand, and from the next lot on (or the one in `inspect`) he is in. When the show begins, everybody who takes part is brought to his stand once more: he may have gone home during the bell. His purse for all bids of this auction together: half of his free coins at this moment. `leave`: he goes away, a bid of his stays. `stand` again gives the same purse, tests, call and row.
- **Computer bidders** fill up to 5 people and are always at least 2. What they pay (`Config.BOTS` believes, doubts) counts from `Rules.looks(item)`, not from V: scratched things are worth less. Without a free stand they have no `spot`.
- **Nobody there:** when the bell ends and nobody takes part, the stage waits up to 30 seconds (`stage = "wait"`). Then there is no auction tonight: everything goes back and the new day begins.
- **Lots.** The item of a lot is chosen right before it begins: first things from people who take part and had no turn tonight, who was left out most often first (`waited`), then by chance. None: the game puts something in (`Forge.house`). The last lot is the special item, its level is known all day (`workspace.Special`). Look once more whether the item is still there. The chosen item leaves `items` and lies in `data.auction = { item = item }`. At the end everybody gets back what had no turn, who took part with `waited` + 1. A seller cannot call or bid on his own lot.
- **`inspect`** 16 s: look, 2 tests with any tool (3 with popcorn), also tools you do not own. The seller picks one of his sentences. **Rules of Roblox for ready-made sentences:** at most 12 in the whole game, no . ! ? at the end, about the game, through the text filter, 10 seconds between two. They stand at the top of `Shared/Lines.luau`, and `Shared_Test` checks them. Everybody calls REAL or FAKE, secretly. A call can be changed until the stamp.
- **`bid`** 12 s: `small` and `big` from `Rules.nextBids`. Good is every price from `small` to `big` of this moment that `Rules.round` gives, otherwise `false, "late"`. **Who bids says REAL:** the bid sets his call. While he leads he cannot bid again and cannot call FAKE (`false, "You are the highest bidder!"`). The highest bid is held (`Stock.hold`). In the last 3 seconds a bid adds 3 seconds, together at most 6. A bid stops at 2 x V. Computer bidders wait 2 to 3.5 seconds between two bids.
- **`reveal`** 11 s: drum roll, after 3 seconds the stamp, after 5 the paper with what it means for him. The rest is time to read, NEXT ends it. **Only after the stamp** the truth and the result, which is fixed then.
  - **Real:** the highest bidder pays and owns it, `state = "real"`. The seller gets the price, and the game doubles it up to 1.3 x `Rules.looks(item)` (a higher price stays as it is), once per item (`bonus`) and only for things that came from a customer or a stall. No bid: it goes back.
  - **Fake and more FAKE than REAL calls:** Busted! Nobody pays. The seller gets it back as a trophy. An item of the game is gone.
  - **Fake, otherwise:** it fooled them. The highest bidder pays and owns the fake (`state = "fake"`), the seller gets the price without a bonus, `fooled` grows by everybody who called REAL. If a computer bidder bought it, the fake comes back to the seller too, as a trophy with its number. No bid: it goes back, but now it is known (`trophy`).
  - **Which calls count:** on an item of a real player only the calls of real players. Is it a tie or did none of them call, the calls of the computer bidders are added. Still a tie: it fooled them. On items of the game all calls count.
  - Everybody with a right call gets Eye Points and coins for his row (`Config.AUCTION.row`: the 1st, 2nd ... right call in a row tonight. A wrong or missing call starts again. The own lot counts as a right call for the row and its coins, but brings no Eye Points: who sends something in loses nothing). A player who bought a fake gets up to $300 back from the game, the first three times.
- **Somebody leaves the server before the stamp:** the seller → the lot ends, he gets his item back. The highest bidder → the lot ends too: nobody else gets it for a smaller bid, the item goes back to its seller (nobody has seen the truth, so he may send it in again), an item of the game is gone. When the seller is on his way out himself, he reads it on his next visit (`news`). After the stamp leaving changes nothing (section 7, Selling).
- **`skip`:** when every player who takes part has pressed it, the stage ends early (`inspect`: only after his call. In `bid` who presses it does not bid any more in this lot, but whoever leads only says that he goes on: when somebody bids higher, his `skip` is gone and he may answer). The seller has no button: `inspect` waits for his sentence, `bid` does not wait for him at all. Nothing is cut off: before `inspect` or `bid` ends early the computer bidders finish at once (`Bots.finish`): all calls and all bids they still want to make. `bid` only ends early when at least one player has pressed it and every other player has pressed it too or leads. If `Bots.finish` then outbids a player who has not pressed it, the stage does not end but goes on for at least 5 seconds, so he can answer. In `reveal` the stamp falls first, then everybody has the button NEXT, the seller too.
  - The device does not listen to a button of the auction for the first 0.6 seconds of a new stage (`CALM` in AuctionScreen): BID lies where REAL was, I'M OUT where READY was. A call is never lost by that: when the bids have just begun, the keys for REAL and FAKE count at once, and the finger of somebody who has not called yet means what lay there a moment ago (`lay`), also when it lands in a gap between the small buttons (`missed`). A finger that comes down on the small REAL or FAKE 0.45 seconds after the change or later (`FOUND`) has seen the new places and means that button. With a controller A means the button it stood on. A finger that still lies on REAL or FAKE when the bids begin or end counts too (`touched`). A finger counts from the moment it comes down, not when it is lifted (`at`, also at the counter): a slow tap at the end of these 0.6 seconds would be a bid otherwise. A finger that only slides over a button never presses it. I'M OUT listens only after 1.5 seconds (`OUT`): alone with computer bidders it ends the bids at once. The same after somebody has gone higher than he, because there lay GO ON (`shown.out`). All other buttons listen at once then, so he can answer quickly. BID and BIG BID never send a price he has not seen: when it has changed after his finger came down, or less than 0.2 seconds before (`QUICK`), he reads "Somebody was faster! Bid again." After the stamp FAKE! up to two of its mistakes stand under the big word (`flaws`).
  - With a slow connection: until the answer is there both bid buttons are gray (`shown.sent`), so two taps are one bid. A new price wakes them at once. His last word is his call, also when the answer to the first one is still on its way (`shown.wish`). "You are the highest bidder!" goes as soon as somebody bids more (`stays` in `State.say`). The cross asks "LEAVE?" first, and a second tap within half a second is no answer.
- **Results:** most right calls, the fake that fooled the most people, the best price compared to the worth.
- **Less for beginners:** `AuctionScreen.simple()` is true in the small auction and until his first real one is over (`me.extra.nights` = 0): no tests, no purse, no BIG BID, no row, no sentence of the host. The small one is called PRACTICE 1 OF 2 and shows no time, because nothing runs there.
- **Names:** whose thing it is stands over it from the start ("This one is from Ben!", then his sentence), as on the sign NEXT 5 ITEMS. After the stamp the paper only has numbers ("5 of 6 saw through it!"), never who was wrong. Only players decide about the thing of a player: when the number of all would look wrong, it counts only them ("3 of 5 players saw through it!"). A computer bidder has a text as id (`bot1`), a player a number. Where the name of a computer bidder stands, BOT stands before it.

`lot` = `{ run = "big" / "practice", n, of, stage = "wait" / "inspect" / "bid" / "reveal" / "over", ends, id, level, special, seller, sellerId, line, top, topName, topId, bids, small, big, calls (how many have called), callers (how many may call), people = { { id, name, look or nil, spot = 1..9 or nil, gold = true or nil } } }`, and after the stamp `truth = "real" / "fake" / "odd", worth (what a real one like this is worth, with its scratches), tier, flaws, busted, caught, fooled, price (nil = not sold), winner, winnerId, fx = the effect of the seller or nil, said = { [tostring(id)] = "real" / "fake" } (a number that is a key becomes a text on its way)`, or `ran = "seller" / "bidder"` when somebody left.
`lotMe` = `{ run, n, call = "real" / "fake" / nil, tests = { weight = "80 g" }, left = 2, purse, lead = true, skip = true when he has pressed it, row = 1, next = 20 (coins for the next right call), mine = true when it is my own, key = model in my drawer (only practice), lines = his 12 sentences, in the small auction three (only seller) }`, after the stamp `right = true / false / nil (no call, or my own lot), eye, coins, refund, won = true, saves = so often the market still pays back a bought fake after this time (only when it just did), easy = true when the computers believed my first own fake on purpose`. `coins` = everything this lot brought him or cost him together (price, bonus, row, refund).

### Fake of the Day
The same thing for the whole world: made from the number of the UTC day (`Forge.daily`). Never a Perfect one, never a Factory Error, never worn: what is wrong can always be seen. One guess per player and day, then the truth. Right: $150 and Eye Points, wrong: $40.
- **The numbers are real.** `fooled = { n, wrong }` = guesses of all servers together: one key per day, this server's votes are written once per `Config.SAVE.daily` seconds with one `update`. As long as the store has not answered it is `false`, and the sign says "?". `Rules.fooled` makes the words: under `Config.DAILY.few` guesses "3 OF 5", then percent. Nobody invents a number.
- **The card.** Every guess, right or wrong, is one mark on his card. With the 7th the card is full: a golden eye on his shop sign (`Cards` in `Live.Shops`) and `Config.DAILY.throws` free throws. The next guess begins a new card. A day without a guess costs nothing.

### Money that is left over, and none at all
Tools, snacks, bigger shop. Progress looks once a second: who has less than $85 and nothing that could stand on a shelf or is in the auction (proven fakes and trophies do not count) gets $100 after 5 seconds, at most once per market day: "A gift from the market: $100. Look twice!"

### The first visit
**1. The lesson** (Server/Tutorial, on the device Tutorial and Coach). `data.tut` = how many of the three steps are done, `Config.LEARNED` = all of them, or skipped.
- `robot`: three eyes. WRONG!, stamp, send away. `buy`: a real one, buy it, choose a price, somebody buys it at once. `auction`: `Auction.practice` with two lots: first a real thing that all bots call FAKE, then his own fake duck that all bots believe in. This small auction waits for him: only what he has begun himself goes on alone (section 4, `Auction.practice`). A card that lies in the back room for 20 seconds goes onto the shelf by itself. With a full back room nobody brings a card, and with a full shelf it stays where it is: then this step counts as done.
- He has the attribute `Learning`, no customers of his own, no `lot` of the big auction, and `send`, `stand` and `stall` answer `false, "Finish your first day first!"`.
- **Leaving is allowed at any moment.** The step begins again. In the small auction `first.lot` counts the lots whose stamp has come down, so only what is left comes again and nothing pays twice. At the end `$100` once (`first.gift`), and the window YOUR SHOP IS OPEN until he has closed it (`first.open`).

**2. Two arranged customers** (also Server/Tutorial, on the device Hints). One brings a scratched shoe, the other one a Good fake with one visible mistake. They wait without end, a wrong tap costs nothing. Their view has `tip` (`worn`, `fake`) and `hide` (parts of the screen that are not there yet). `first.guests` counts them. After the second his normal customers come.

**3. The clock waits for beginners.** `Clock.still`: everybody on this server is learning or has open arranged customers that began less than `Config.DAY.GUESTS` seconds ago. Then the shop time stands still (`Clock.step` moves `ends` and `NextAuction` along), and `workspace` has the attribute `Waits`: every sign and window that shows the time until the auction says SOON! instead (`Hud.soon()`, `MarketLife`), because the time that is left will jump. When all of them are done while it still stands (so nearly always: somebody who is alone), or have taken longer than that, `Clock.soon` leaves at most `Config.DAY.SOON` seconds until the bell. When it goes on because only one of several is done, or because somebody who knows the game has joined, nothing is cut.

**4. His first own fake in a real auction goes well,** when no other real player takes part: the bots believe in it (`easy`). Only for Common and Rare, only once (`first.believed`, set by the stamp of any own fake there), and he hears so honestly after the stamp, never before: that would tell him what nobody has proven yet. An easy lot fires no `fooled`: it brings no rank, no board, no news.

**5. Seven hints** (`Config.HINTS`, Client/Hints) help in the moment he needs them. One at a time, never over something else (Client/Line). `data.hints[id]` = he knows it. The wish `hint` without id forgets them all again (settings, TIPS AGAIN).

Help never changes what is true: no hint says whether a thing is real, except for the two arranged customers.

### The four stalls
Toys, Lost, Antiques and Gadgets have six places each. New goods at every `phase` = `Shop` (and at the start). What fits where: `Config.STALL.families`. Never more than two of the same thing on one stall. One place of all 24 holds the special thing of the day (`Special` = true), never the same place of the same stall as the day before.
After a sale or a FAKE! stamp the place is empty until the next day (`Sold` = true, the model is gone, the tag says SOLD).

## 9. The world for code
- The shape of everything: `Map.md` section 7. Markers are invisible parts with the tag `Marker`, use `CFrame` and look only inside `workspace.Map`. A marker looks with its front (-Z) to where the front of the item should look.
- Shops stand under `workspace.Map.Shops` as `Shop 1` .. `Shop 8`, attributes `Plot`, `Level`. `Shops.build` swaps the building, so ask for it anew every time. The other three buildings of every shop wait in `ServerStorage.ShopLevels`.
- `Studio/Builder/ShopStall.luau`, `Shop.luau`, `ShopBoutique.luau` and `ShopGallery.luau` (level 1 to 4) show what is inside a shop, `Stall.luau` the stalls, `Stage.luau` the stage, `FakeOfDay.luau`, `Boards.luau` the boards.
- Items: `Studio/Builder/ItemKit.luau` and `Collection.luau`. `Items.place(builder, id, cf, w, h, d, { full = true, fake = { count = true } })` builds one, `Shapes.warm()` first. A full item is melted into about 20 parts, a light one into 4 to 20 (`Bake.luau`).
- How much room an item has at each place stands in `Config.ROOM`.
- Where something is on an item (a mistake, the hidden mark, scratches and dirt) stands in `Shared/Spots.luau`. It is measured from the shapes with `Studio/Tools/MakeSpots.luau`: for every place of a scratch also how long it can be and in which direction, and how wide a stain can be. **After a change of an item measure it again,** or its scratches hang in the air.
- From far away `ItemIdle` shows only the part `Far` of an item, and what would be a mere dot on this screen not at all. It writes `Away` on `Far` so that others know.
- The things of the show lie in `ReplicatedStorage.GameAssets.Show` (`Studio/Builder/ShowThings.luau`): `rose`, `confetti`, `tomato`, `splat` for the throws, `OpenSign` (hangs at the marker `OpenSpot` of a shop), `GoldName1` (golden frame around `OwnerName` of a Stall) and `GoldName2` (the same for all bigger shops). Every device hangs them up by itself.
- The words on the signs are written by every device too (`Client/World`, once a second): the names over the shops, the boards, SPECIAL on the stalls (`PickSlot_n`), FOOLED 7 BIDDERS! on the show stands (`PedestalSlot_n`, from `Live.Shops`), the golden eyes at the name of a shop (`Cards` in `Live.Shops`, `World.eyes`), how many were fooled at the tent of the Fake of the Day (`Rules.fooled`, `World.score`: a big word and a small one), and the name plates in the show windows of the Mythics: parts with the tag `MythicName` and the attribute `Item` (id). They say COMING SOON as long as `Catalog.items[id].launch` is false.
- A phone draws at most 500 different things at once and the map already needs 400. **There is only one model on each place:** goods of the game replace the example goods (`Models.hide`), they never stand beside them. Never leave a model lying around.

## 10. The player's device
The heads of the files explain how to use them. `Ui` = the kit everything is made of, `State` = all we know (and `State.ask`), `Screens` = one window at a time, `Line` = who comes first, `Hud`, `Toasts`, `Coach` (the plate and the hand), `Hints` (help in the moment), `Prompts` (buttons that float in the market), `Folk` (customers), `Bench` + `Inspector` + `Guide` (look closely at a thing), `CounterScreen`, `AuctionScreen`, `Stage` (the show on the big stage), `Throws` (roses, confetti, tomatoes), `Fx` (stars, thunder, fireworks when an item is revealed), `OffersScreen` (what costs Robux), `View` (turns the camera after a jump, and softly to a point of the world: `View.show`), `World` (signs), `Tutorial` (the lesson), `Arrow` (only `Coach` calls it), `OpenScreen` (YOUR SHOP IS OPEN, the window at the end of the lesson), `Sounds` + `SoundList` (names of the sounds), `Icons` (names of the pictures).
- **The server decides, the device shows.** A screen never calculates what only the server may know, and never waits for an answer without showing it: a pressed button is gray until the answer is there. `State.ask` already shows every sentence of a "no" as a small message.
- **A window** has `name`, `mode = false`, `build(root)`, `open(args)`, `close()` and builds `Ui.panel(root, { name = "Panel" ... })`. A **mode** (`mode = true`) fills the screen, nobody walks around meanwhile, and it gives the camera back when it closes.
- **What comes by itself asks `Line`:** messages, a new rank, windows that nobody has opened, hints. So there are never two things in the same moment, the important one goes first, and nothing covers a stamp. The answer to a press never asks, it comes at once.
- **How the help and the windows know each other.** `Coach` shows one plate, one hand and one arrow. What to say is decided by `Tutorial` (the lesson) and `Hints` (afterwards), the lesson goes first. They look at `Counter.parts`, `Auction.parts` and `Hud.parts` (buttons with `.gui` and `.on`), and at the thing in front of him: `bench.asked[what]` = so often he has tapped this line of the Guidebook, `bench:idle()` = seconds without a tap, `bench:turned()` = he has turned it. `Counter.wait({ "buy" })` and `Auction.wait({ "skip" })` = these buttons are not there yet, `nil` = all of them: only the lesson and the hints call them. `Auction.low(false)` puts the plate with the secret calls away while the Coach stands there. `Auction.simple()` = he has never seen a real auction to the end, so this screen shows only what he needs. `State.learning()` = he is in the lesson.
- **A beginner gets the screen piece by piece** (`Hud`): in the lesson only his coins, then ITEMS, gear and the goal, AUCTION and BOOK after his first two customers, EXTRAS after his first real auction (`me.first.guests`, `me.extra.nights`).
- **Every button that leads to the auction calls `Hud.stand()`,** not `State.ask("stand")`: while the bell rings only the answer to this wish tells the device that he has his place (`Hud.waits()`), and then neither the goal nor the hand sends him there again.
- **Who needs room below the item asks for it:** `bench:room("coach", 120)`, `nil` = not any more. Several can ask, the largest counts.
- **What the game says to a beginner** stands in `Lines.lesson` and `Lines.hints`: at most 8 words and 40 letters. A slow reader of 9 needs 0.7 seconds for a word, so every sentence stays at least 2 + 0.7 x words seconds, or until he does it.
- **Sounds:** `Ui.sound(name, o)`, the names stand in `SoundList`, how loud each one is was measured with `Tools/SoundLab.luau` and `Tools/sound_lab.py`. Three loudnesses: `sound`, `voice` (whoever speaks), `music`. Everything together: `Config.LOUD`. The music makes room for a stamp. Only recordings of APMOfficial, ProSoundEffects or Roblox itself. Never a happy sound when he has lost coins on the whole, never a longer one because it was more money.
- A phone shows about 960 x 540 design units, a computer more (`Ui.size`). In the game the bar with the Roblox buttons pushes every window down by 58 pixels, in Edit it does not: `Tests/Screens_Look.luau` calculates with it.
- **The chat and the list of all players lie over everything of ours**, in the two upper corners, and no picture that Studio takes shows them. On a computer the chat is 480 x 260 pixels big, and the list grows with every player: with one it ends above AUCTION, with three it lies on it. So the big buttons stand in the lower corners there (`Hud.corners`), and `Corners` folds both away while one of our windows or an item is open. They come back when no window has come for 1.5 seconds: the winners come 1.2 seconds after the auction, and nothing shall jump in between. As long as he writes in the chat it stays. Whoever puts something new into the upper corners of the street measures it with `Corners_Test`. While he writes in the chat no key presses a button (`Ui.keys`).
- **Around an item everything is smaller.** The windows of a mode (`Counter`, `Auction`, `Look`, `Daily`) lie in small layers: `Ui.layer(name, order, edge, true)`, `Screens` does it by itself. On a computer they are drawn 15% smaller than all others (`Ui.small`), on a phone as big as before, because there nobody could read them. Their own screen is `Ui.size / Ui.small` big: calculate with that, not with `Ui.size`.
- **The item always fits.** `Bench` tells the `Inspector` which part of the screen is free: between Guidebook and buttons (`LEFT`, `RIGHT`), under the words of the seller (`bench.top`) and over what stands below (`bench.low`). Both can change at any time, the camera then moves softly. `Inspector.fit` calculates how far away the camera has to be, so that the item stays inside while it is turned and tipped. `Tests/Inspector_Test.luau` tries it with all items on eight screens. A new row or bubble in such a window must change `bench.top` or call `bench:room`, or it covers the item. `look:home(true)` shows the whole thing and turns it slowly once around, until he takes it into his own hands.
- **Friends in the picture:** whoever stands less than 14 studs from the camera of the close look cannot be seen until he has gone 16 studs away (`Look:hide`), and no names stand over the heads while a thing is open (`Player.NameDisplayDistance` of this device, `names`).
- **A wall behind him:** in the close look at the counter the camera may stand only `Counter.DEEP` = 8 studs behind the item (`deep` in `Inspector.open`), because in the first small shop a beam lies over the open back. When it would have to go further, the picture gets wider instead, and the item stays as big. A test measures the room behind the counter in all houses.
- **Whoever turns the camera while it is his** (`CameraType` Custom) has to take it for that moment (`Scriptable`) and give it back one step later. On a phone the camera of Roblox follows him: it remembers its own last place and undoes every other direction in the next picture. `View` does it that way, so ask `View.show(point)` or `View.again()`. And whoever gets a new body (Reset Character) while the camera is ours: Roblox does not tell the camera, `View.follow` does.
- **`StudsOffsetWorldSpace` of a BillboardGui counts along the edges of its Adornee,** not along the axes of the world, whatever its name says. The shops look to the street from two sides, so a sum with the CFrame of the sign puts the plate on the wrong side of half of them.
- A list of Instances must hold them (`{}`, and clean up in `Destroying`). A weak table (`__mode = "k"`) forgets an Instance as soon as no script uses it, even while it is on the screen. What belongs to one Instance is written on it as an attribute.
- **Bigger letters:** every player can choose them in the settings of Roblox. Then the engine draws each text of a fixed size bigger, and only texts with `TextScaled` stay as they are. Our boxes cannot grow, so for these players every text of ours shrinks into its box (`Ui.large`, `Ui.tame`). So make texts with `Ui.text`, never by hand with a fixed size.
- **Reduce Motion** is the other switch there (`Ui.calm`). For these players nothing shakes, spins, pops in or flies over the screen. What has to be seen stays: a stamp comes down, a number runs. Whoever adds a movement that is only for fun asks `Ui.calm()` first.
- Listeners (`State.on`) of a screen are made once in `build`, and draw only while the screen is open.
- `State.say(text, kind, icon, long, stays)` = a small message that this device makes itself, long = true: it stays longer. stays = a function: when it says no, the message goes at once, because it is not true any more. `State.stage()` = may I go to the auction now. `Rules.uv(uv)` = the hidden mark in words. `Ui.measure(size)` = as if the screen were so big, only for previews and tests.
- `Bench.slam(root, word, bench)` lets the big stamp come down, with the stamp and the effect the player wears (`State.me.extra.look`). `Ui.stamp(p, word, { look = "kit" or "gold" })` draws only the stamp: also a bought one shows the word large, in green or red. Who wears no bought one gets a frame in the color of his Eye Rank for it, for free (`stamp` in `Config.RANKS`, `Ui.stamp` takes it as `frame`). Only the frame: green and red belong to REAL and FAKE.
- With a controller, A presses the button that is chosen (`Ui.choose`). So no button has `pad = ButtonA`: both would be pressed.
- `StockScreen.shelf()` -> free, all, could = how many places are empty and what FILL MY SHELF could do now. `StockScreen.trades()` = may he trade? `StockScreen.sends(v)` = can this thing go to an auction at all? The other windows ask there; about the thing itself decides `Rules.sendable`.

| Screen | `open(args)` | Opened by | Wishes |
|---|---|---|---|
| `Counter` (mode) | | message `deal` | `serve`, `deal`, `shelve`, `send`, `stand` |
| `Auction` (mode) | | message `lotMe` | `call`, `lotTest`, `bid`, `line`, `skip`, `leave`, `throw` |
| `Look` (mode) | `{ uid, back }` | `Item` | `look`, `lookTest`, `lookDone`, `sticker`, `claim` |
| `Stock` | | HUD, the shelf, `Results`, `Back` | `shelve`, `unshelve` |
| `Item` | `{ uid, look, back }` | `Stock`, a message | `shelve`, `unshelve`, `price`, `sticker`, `scrap`, `send` |
| `Tonight` | | HUD, the board NEXT 5 ITEMS | `send`, `stand` |
| `Upgrade` | | the blueprint at the shop | `upgrade` |
| `Book` | `{ id }` or nothing | HUD, the big Guidebook in the market | |
| `Tools` | `"tools"` or `"snacks"` | the two stalls | `tool`, `snack` |
| `Travel` | | the map in the market | `go`, `stand` |
| `Daily` (mode) | | the Fake of the Day | `daily`, `vote` |
| `Results` | | message `results`. Stays until a button or the next bell, also into the new day. Opens `Stock` | |
| `Offers` | `"looks"`, `"show"` or the id of an offer (`"host"`: the page of the host) | HUD (EXTRAS), the stand THROW STUFF! | `offer` |
| `Card` | id of an offer | by itself, once, after a good auction (`OffersScreen.watch`) | `offer` |
| `Settings` | | HUD | `settings`, `hint` |
| `Open` | `{ gift, party }`, both can be missing | message `open` | `tut`, `stand`, `go` |
| `Back` | | message `away`. Opens `Stock` | `stand`, `go` |
