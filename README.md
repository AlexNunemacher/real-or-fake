# Real or Fake

A Roblox game for 8 players. Run a collectibles shop, inspect every item, catch the fakes, haggle and sell. Got fooled? Sell the fake to another player at the auction.

![Arrival view](Map%20Pictures/01%20Arrival%20view%20-%20day.jpg)

**Status (2026-12-23):** plans, style and the whole map are finished. The game code is not started.

## What is in here
| Path | What it is |
|---|---|
| [Change Log - Real or Fake.md](Change%20Log%20-%20Real%20or%20Fake.md) | Everything that is done, and what is left |
| [Game Plan.md](Game%20Plan.md) | Rules, auction, building steps |
| [Map.md](Map.md) | The map: places, looks, sizes, speed, what game code needs to know |
| [Style Guide.md](Style%20Guide.md) | How everything has to look: map, models, UI |
| [Monetization Plan.md](Monetization%20Plan.md) | What is sold and what never is |
| `Studio/Real or Fake.rbxl` | The Roblox place with the finished map |
| `Studio/Builder` | The scripts that build the map, and [how to use them](Studio/Builder/HOW%20TO%20BUILD.md) |
| `Studio/Scripts` | The scripts that run in the game: clock, light, people, shop levels |
| `Studio/Tools` | Local file server for Studio, test copy of the map |
| `Art` | Our own textures, skies and the scripts that draw them |
| `Map Pictures` | 25 pictures of the map |
| `References` | Research: which markets grow, and how the best studded maps are built |

## Open it
- Open `Studio/Real or Fake.rbxl` in Roblox Studio and press Play.
- **See the night quickly:** before you press Play, give `ServerScriptService.MarketClock` the attribute `Speed` = 10 (type number). Delete it afterwards, it is saved with the place.

## Good to know
- The notes are written for Obsidian, so links look like `[[Map]]`.
- **Keep this repo private.** `References/Studded Maps` and the picture `References/2026-12-23 Studded Style Target.png` show other people's games. They are only for study and must never end up in the game.
