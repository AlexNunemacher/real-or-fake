# How to build a map piece (for helpers)

Read first: `../../Style Guide.md`, then `Kit.luau` (the header explains the API), then `Shop.luau` (the quality bar). For small props and figures look at `Goods.luau`.

## Files here
| File | What it is |
|---|---|
| `Kit` | Building blocks: boxes, text, letters, awnings, lamps, trees |
| `Layout` | Where everything stands, and the ways the visitors walk (`WALK`) |
| `Goods` | The 22 items on shelves and stalls |
| `Shop`, `ShopStall` | The player shop at level 2 (Corner Shop) and level 1 (Stall). Same plot, same marker names |
| `ShopProps` | One big thing in front of every shop: wind-up key, card boxes, duck tub, crown, shoe boxes, toy chest, camera, arcade |
| `Folk` | The eight shopkeepers |
| `Visitors` | Animals that stroll around, and the cardboard audience |
| `Arrows` | Purple floor arrows for the bell |
| `Ground`, `Stage`, `Landmark`, `Stall`, `Arrival`, `Boards`, `StyleShop`, `FakeOfDay`, `Decor`, `Corners`, `Town`, `Nature`, `Moon` | The other pieces |
| `Light` | The three looks: Day, Bell, Night |
| `Build` | Puts the pieces into `Workspace.Map` |
| `Install` | Outer walls, scripts, streaming, light, camera-proof plates (`solids`), fewer shadows (`shadows`), then the flicker repair |
| `Check` | Finds flickering faces and cut studs, repairs flicker, finds holes in the outer walls and places where players get stuck, measures walking times |
| `Reload` | Loads all files from disk into Studio and rebuilds the pieces you name |

**Rebuild (lead only), with the Studio tool `execute_luau` (Edit):**
```lua
task.wait(2) -- the files on disk must be finished first
local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Builder/Reload.luau", true)
local r = require(m)({ "Stalls" })   -- nil instead of the list = rebuild everything
return r .. "\n" .. require(game.ServerStorage.MapBuilder.Install).run()
```
- Always run `Install` after rebuilding pieces: it repairs flicker and sets up things that move.
- Start the file server first: `Studio/Tools/serve.ps1`, port 8766. One is enough.
- Not in the command bar: Studio shows a paste warning there that only a person may confirm.

## Two copies of the place, keep them the same
| Copy | Rebuild |
|---|---|
| Local file `Studio/Real or Fake.rbxl` (it is in the GitHub repo) | As above, then `save_place` |
| Roblox version (private game, Team Create) | The tool may not read `localhost` there. Put the changed text straight into the scripts in `ServerStorage.MapBuilder` (new ModuleScripts, because Studio remembers old ones), then `require(Build).run(names)`, `require(Install).run()`, `save_place` |

- Order: file on disk, local place, Roblox place, then GitHub: `git add -A`, `git commit`, `git -c credential.helper=manager push` in the folder `Real or Fake`.
- `Install` cannot load the game scripts without the server. It then keeps the ones in the place and says so. Changed a file in `Studio/Scripts`? Put it into the Roblox version by hand too.
- Changing only looks? Never publish by accident: saving is enough while the game is private.

## Scripts (`Studio/Scripts`)
| File | Lands in | Job |
|---|---|---|
| `MarketClock.server` | ServerScriptService | Runs the market day |
| `ShopLevels.server` | ServerScriptService | Swaps a shop when `Workspace.Shop1` to `Shop8` changes |
| `MarketLife.client` | StarterPlayerScripts | Light, clock, moon, arrows, water, pigeons, balloons, shops that build themselves |
| `MarketFolk.client` | StarterPlayerScripts | Shopkeepers, visitors, cardboard audience |
| `ShopCamera.client` | StarterPlayerScripts | The camera comes closer inside shops (rooms are listed in `Layout.ROOMS`) |
| `MarketTools` | ReplicatedStorage | Small helpers for both client scripts |

## Figures that move
- A figure is one Model with its pivot between the feet, looking to the front.
- Limbs are child Models: `Head`, `ArmL`, `ArmR`, `LegL`, `LegR`, `Tail`, `Spin`. Each has its pivot in the joint.
- L and R are as seen by somebody who stands in front of the figure.
- Tag it `Folk` (shopkeeper), `Visitor` or `Cutout`, and `MarketFolk` moves it.
- Texts that change by themselves: tag `AuctionWord` (the word above the countdown), `AuctionCountdown`, `AuctionTime`, `AuctionTitle`, `AuctionLine`. `MarketLife` writes them.

## Your module
- One file in this folder, for example `Stage.luau`. It returns a table with a `build(parent, originCF, opts)` function.
- Start with `local Kit = require(script.Parent.Kit)`.
- Local space: **x = right, y = up, z = towards the viewer. The front faces +Z.** y = 0 is the ground.
- Positions and sizes are whole numbers wherever a studded material shows. Only trims use 0.5.
- `b:box(cx, y0, cz, sx, sy, sz, ...)` uses the centre in x/z and the BOTTOM in y. With an odd size, a whole-number centre puts the edges on .5: that is fine for free-standing things.
- Never set physics by hand. `solid = false` for decoration, `solid = true` for things players bump into. Walk-through props are bad: give every prop one solid core.
- Two faces must never lie in exactly the same plane (they flicker). Offset one by at least 0.05.
- Use `b:sub("Name", cf)` to group parts, `b:marker(...)` for places the game code needs, `b:camera(name, from, to)` for camera places. A marker for an item gets the attribute `Scale`: how big the item is there (shelf 0.2, inspection 0.3, stage 0.6).
- **Letters:** `b:text(cf, w, h, str, {...})` picks its own sharpness. For a painted word give at least 1.1 studs of height, for a street sign 2 or more. Block letters: `b:letters`.
- Price tags: `Kit.priceTag(b, x, y0, z, w, h, size)`. Awnings: option `edge = "round"`, `"square"` or `"point"`. `tips` = round tips per stripe, `flap` = how far the cloth hangs down before the tips. Check that it does not cover the face of whoever stands behind it.
- **Big plates (over about 2 x 2.5 studs) become solid** in `Install`, because the camera only stops at solid parts. Put the attribute `Soft` on a part or model that must stay soft.
- **Backs count.** If players can walk behind it, it needs a finished back.
- Lines players look along stay free: spawn to stage, bid stands to host, screens and item.
- Things that move: put them in their own `b:sub(...)`, add a tag, and let `Studio/Scripts/MarketLife.client.luau` move them on every player's own device.

## Checks (after every bigger change)
```lua
local Check = require(game.ServerStorage.MapBuilder.Check)
print(Check.leaks())                            -- ways out of the market, traps, and the bare lane behind the shops. All must say 0
print(Check.small())                            -- the same with the small shops of level 1 standing there
print(Check.views())                            -- does something hide the player from the normal camera? About 2 of 100 views is fine
print(Check.walkways())                         -- does anything stand in the visitors' way? Must say 0
print(Check.flicker(workspace.Map, 0.12, 25, true))  -- must say 0 after Install
print(Check.count(workspace.Map))               -- parts and shadows per piece
print(Check.ways())                             -- walking times. Only in a running playtest, on the server side
```
- **Path finder:** `AgentCanJump` must stay on (the default). Without it, it finds no way up to the stage, although real players walk up both stairs without jumping.
- **Light: look at it at graphics levels 21, 10, 4 and 1** in a running playtest: `settings().Rendering.QualityLevel = Enum.QualityLevel.Level04`. Weak phones add all lamps up, so white parts burn out there first. The values that hold: `Kit.LIGHT` 0.53, bloom threshold 1.5 by day, 1.6 at the bell, 2 at night. Set the level back to `Automatic` afterwards.
- **Check every place where a player stands with the player's own camera**: 12.5 studs behind the head, 3 studs above it. A wall, a shelf or a sign must not stand there.
- **A solid wall right behind the player is better than an open one with posts.** The camera stops at the wall and the view is free. Thin posts do not stop it, they stand in the picture (that is why two stalls have a closed side towards the street).
- **Never remove the invisible block over the shop roofs** (`Install.walls`, "Roofs"). Players could climb up and fall into the closed lane behind the shops.
- **The gaps beside the shops** are closed by a hedge you can see and an invisible wall in it. Both must stay, also when the small level 1 shop stands there.

## Try a change without touching the real map
```lua
local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/Lab.luau", true); print(require(m)())
```
- Builds a second market at (1400, 0, 900) from the files on disk, in 2 seconds. `require(m)({ "Stalls" })` rebuilds one piece.
- `require(m)("remove")` takes it away. **Do that before you press play or save.**

## Try it in Studio
1. The local file server is already running on `http://localhost:8766/` (folder `Real or Fake`). Do not start another one.
2. Studio tools: load with ToolSearch `select:mcp__Roblox_Studio__execute_luau,mcp__Roblox_Studio__screen_capture`. Always pass the studio_id you were given and `datamodel_type = "Edit"`.
3. Build ONLY inside your own plot (you get a plot centre). Put everything in one Folder in Workspace named `Plot_<YourName>`. Clear that folder before each rebuild. Never touch anything else in the place.

```lua
local H = game:GetService("HttpService")
local folder = game:GetService("ServerStorage"):FindFirstChild("Lab_<YourName>") or Instance.new("Folder")
folder.Name = "Lab_<YourName>"; folder.Parent = game:GetService("ServerStorage"); folder:ClearAllChildren()
for _, n in { "Kit", "<YourModule>" } do
	local m = Instance.new("ModuleScript"); m.Name = n
	m.Source = H:GetAsync("http://localhost:8766/Studio/Builder/" .. n .. ".luau", true); m.Parent = folder
end
local Kit = require(folder.Kit)
local plot = workspace:FindFirstChild("Plot_<YourName>") or Instance.new("Folder")
plot.Name = "Plot_<YourName>"; plot.Parent = workspace; plot:ClearAllChildren()
local O = CFrame.new(PLOT_X, 0, PLOT_Z)
Kit.new("Ground", plot, O):box(0, -1, 0, 100, 1, 100, Kit.C.plaza, "Plaza")
local before = Kit.made
require(folder.<YourModule>).build(plot, O, {})
return "parts: " .. (Kit.made - before)
```

4. Take screenshots with `screen_capture` (give every capture its own capture_id, pass camera_position and look_at_position). Look from: far away (90 studs), player height (camera 6-9 studs up, 15-25 studs away), close up, both sides, and from behind if players can see the back.
5. "did not complete within 15000 ms" means another helper is taking a picture. Try again. The first picture right after a rebuild can miss painted texts: take it again.
   In a running playtest a capture with a camera position jumps there for one frame, so signs can be empty or old. For a true picture hold the camera there and capture without a position:
   `_G.view = CFrame.lookAt(from, to); game:GetService("RunService"):BindToRenderStep("HoldView", Enum.RenderPriority.Last.Value, function() workspace.CurrentCamera.CFrame = _G.view end)`, wait 2 seconds, capture.
6. Fix what looks wrong and repeat. At least three rounds. Be your own harshest critic.
7. Do not save the place, do not press play, do not change Lighting, MaterialService or other people's files. The lead does that.

## What a finished piece looks like
- Readable from 100 studs away, and rewarding from 10 studs away.
- Layers: base, body, trim, cap. Main colour, darker tone, one accent.
- No floating parts, no gaps, no flicker, no cut-off studs on big visible faces.
- Nothing you could copy from a real brand. Nothing that looks like a casino.
- Inside its part budget.
