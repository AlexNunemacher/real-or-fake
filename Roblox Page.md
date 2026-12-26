---
tags: [marketing, launch]
game: "Real or Fake"
date: 2026-12-25
status: draft, nothing uploaded
---
# Real or Fake: Roblox Page
Back to [[Game Plan]] · [[Monetization Plan]] · The days around the launch: [[Launch Plan]] · Rules for pictures → [[Marketing - Thumbnail and Icon]]

_Everything a visitor sees before pressing Play. Ready to paste on the day the game goes public._

## Name
**Real or Fake? Auction Night**

The second half is needed now. Two public games already use the first half (looked up on 2026-12-26):
- *[💎] Real or Fake?*, since 2026-11-10: a pawn shop where you inspect things and call them real or fake. 23,000 visits, nobody playing any more
- *Real Or Fake?*, since 2026-12-24: also ducks and fakes, 8 players per server, 150 visits

Whoever types only the first half finds them too. Roblox also recommends a game less when name, pictures and files look like those of an older one ([its page](https://create.roblox.com/docs/en-us/discovery)). Ours are all our own, so a name of our own is enough. **You decide.** Another second half is fine too, as long as it is easy to say and to type.

## Genre
**Simulation**, subgenre **Tycoon** (a game about running a business). Creator Hub, **Publish Settings**, **Game Details**. Choose both in the same save: after that they are locked for 30 days.

## Text for the page
```text
Can you spot the fake?

🔍 A customer puts a collectible on your counter. Look closely, check the Guidebook and use your tools. Real? Buy it. Fake? Stamp it!
🏪 Run your own shop in a studded market town. Buy low, sell high, build it bigger.
🤖 Find 30 collectibles: robots, cards, sneakers, cars, ducks and handheld games. Can you find all four Mythics?
🔨 Every 6 minutes the bell rings. Everybody meets at the stage, calls REAL or FAKE in secret and bids. Then the big stamp comes down!
🤫 Got a good fake? Send it in and try to fool the whole market.
📅 Fake of the Day: one item, one guess, the same for every player in the world. Seven guesses fill your stamp card!

Good eyes win here. Coins are earned, never sold, and nothing for Robux helps you win.

For parents: this is a guessing game about looking closely. Everybody knows that some things are fake, and nobody can lose anything real.
```
About 890 characters. If the page says it is too long, take out the line about the Fake of the Day first.

## Pictures
| | What it shows | Words |
|---|---|---|
| **Icon** | one big collectible, half real, half fake, with the big stamp | none, Roblox writes the name below |
| **1. The question** | a player at the counter, a huge item, REAL and FAKE stamps left and right | REAL OR FAKE? |
| **2. The stamp** | the stage at night, the stamp has just hit a car, the crowd shouts | BUSTED! |
| **3. Spot it** | two items side by side, a magnifier on the mistake | SPOT IT! |
| **4. Your shop** | a full shop with an OPEN sign, shoppers in front | YOUR SHOP! |
| **5. The market** | the whole studded town at the bell | none |

- One idea per picture, readable as big as a stamp, 1920 x 1080. The icon is 512 x 512
- Only things that are really in the game. Nothing important at the bottom, the player count covers it
- No dice, chips, playing cards or slot machines: Roblox does not allow gambling pictures, and our game has none

**How they get onto the page** (Creator Hub, looked up on [Roblox's page](https://create.roblox.com/docs/production/publishing/thumbnails) on 2026-12-26). In the left menu of the game: **Configurations**, **Places**, then the place itself.
1. **Icon** → **Change** → choose the icon → **Save Changes**
2. **Thumbnails**, tab **Home Page** → **Edit active thumbnails** → upload all five, leave 2 to 5 of them on **Active** → **Save changes** → **Start**. Roblox then tries them out and shows everybody the one that works best for them. In Roblox's own test games won 8.5% on average with it. Leave several switched on, also later
3. Tab **Experience Detail Page** → the same five, in the order of the table
- Roblox looks at every picture first. That can take a while, so do it before the launch day
- **On the launch day: the film.** It is ready: `Art/Roblox Page/Page video.mp4`, 22 seconds of the real game (stamp, market, a robot with three eyes, your shop, the auction). It has no sound, because I can't record the sound of the game. Same place as the thumbnails, but **Videos** in the left menu. Roblox shows it before all pictures and also on its front page. Two known games in Roblox's own test got 30% and 41% more plays there with one
- Roblox takes it only **once the game is public**, and every try counts as one of the 3 free uploads a month. It keeps all the rules I found: 1920 x 1080 (your first game had a smaller copy refused), only the real game, no voices, no advertising words

## Badges
A badge stands on the player's own Roblox profile, where friends can see it. It costs nothing and gives nothing in the game. These five are a road through the first weeks:

| Badge | Text | When, about |
|---|---|---|
| **My Own Shop** | Open your own shop. | minute 5 |
| **Sharp Eyes** | Catch 10 fakes. | first day |
| **Fooled You!** | Somebody at the auction believes your fake. | first or second day |
| **Golden Eye** | Fill a stamp card at the Fake of the Day. | after a week |
| **The Gallery** | Own the biggest shop of the market. | after three weeks |

- The pictures are ready: `Art/Roblox Page/Badges`
- **Only you can make them** (5 minutes, 5 a day are free): Creator Hub, hover over the game, **⋯**, **Create Badge**. Then **Copy Asset ID** of each one and tell Claude the five numbers. They belong into `Config.BADGES`. Until then nothing happens
- Whoever has earned one before it existed gets it on the next visit
- Roblox shows how many players have each badge. So you also see where people stop playing

## Questionnaire: what I would answer
_Creator Hub, the game, **Publish settings**, **Content ratings**. Checked against the code and [Roblox's page](https://create.roblox.com/docs/production/promotion/content-ratings) on 2026-12-26. Read it once yourself: a wrong answer can cost you the game._

**On launch day it is one question.** Is there age-restricted content? **No.** Then everybody from 16 on can play.

**Later, for players from 9 on, the whole form.** One of Roblox's pages says that its own reviewers fill it in and you only check it, another one still asks you. So here are the answers for both cases:

| It asks about | Answer | Because |
|---|---|---|
| Kind of app | Game | |
| Violence, blood, scary things, love, bad language, alcohol, crude humor | No | tomatoes only fly at a busted item, never at a person |
| Gambling themes | 🛑 **Wait for Roblox's answer** | [[Monetization Plan]], section 6. A yes makes the game 13+ |
| Things for Robux | Yes, as soon as something is on sale | 4 passes, 4 products |
| Random things for Robux | No | every offer says exactly what you get |
| Can players talk to each other? | Yes | Roblox's own chat |
| Block, report, moderated chat | Yes, all three | Roblox has them built in |
| Only with invited friends? | No | private servers are switched off |
| Real crimes or tricks for them | No | our fakes are toys with silly mistakes |
| Real place of a player, forbidden symbols, terror | No | |
| Hangout, hot topics in the news | No | |
| Can players draw or write something others see? | No | the signs are ready-made, and a seller only chooses one of 12 sentences ([rules of Roblox](https://create.roblox.com/docs/chat/preset-system-guidelines)) |
| AI to talk to, clips from other games, sharing pictures, endless feeds | No | the game has none |

- New features can change an answer. Then fill it in again
- What else younger players need (100 good plays, the fee) stands in [[Release Checklist]]

## Before the page goes live
- [ ] The five pictures and the icon, made from the finished game
- [ ] **You:** choose the second half of the name, and say yes or no to the pictures
- [ ] **You:** make the five badges (see *Badges*), then give Claude their numbers
- [ ] **You:** the answer of Roblox about the auction ([[Monetization Plan]], section 6)
- [ ] **You:** content questionnaire (answers above), server size 8, avatars on R15 only, new chat switched on
- [ ] **You:** all other switches, day by day → [[Launch Plan]]
