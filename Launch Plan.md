---
tags: [launch, plan]
game: "Real or Fake"
date: 2026-12-26
status: ready, waits for the two tests
---
# Real or Fake: Launch Plan
Back to [[Game Plan]] · [[Change Log - Real or Fake]] · Before it: [[Test Day]] · Beside it: [[Roblox Page]] · [[Short Videos]] · After it: [[Numbers to Watch]]

_From the two tests to the first 100 real players. Looked up on 2026-12-26 and checked a second time, the sources stand at the end. Everything is free, only the ads in part 6 and the fee in part 7 cost something._

> 🛑 **Start only when both are done:**
> - Both tests went well. Every visitor is wasted while the first visit loses people
> - Roblox has answered the question about the auction ([[Monetization Plan]], section 6). No answer? Then we build the softer auction first. It stands in the table below that question

## 1. The week before (2 hours, only you)
All of it in the Creator Hub, on the page of the game. Nothing here makes the game public.

| What | Where | What to choose |
|---|---|---|
| **Name** | Publish Settings, Game Details | **Real or Fake? Auction Night.** Two public games already use the first half → [[Roblox Page]] |
| **Genre** | the same page, in the same save | *Simulation*, subgenre *Tycoon*. Locked for 30 days afterwards |
| **Text, icon, five pictures** | [[Roblox Page]] | At least 3 days before: Roblox looks at every picture first. Without a picture of its own a game gets no place on the front page (Home). Leave several switched on: if one is refused later, the next takes its place |
| **Devices** | Publish Settings | Computer, phone, tablet. Console and VR stay off until somebody has played it with a controller |
| **Security** | Studio: File, Experience Settings, Security | Everything off: web requests, sales and teleports of other people's games. The game needs none of them |
| **Who meets whom** | Configurations, Custom matchmaking | *Occupancy* from 2 to 6, *Friends* from 15 to 20. Then the first few players land in one market, not in three empty ones |
| **Deleting a player's data** | Configurations, Data stores manager, tab RTBF Deletion, Create Template | The five below |
| **Quick Words** | Configure, Chat | Ready-made words for players who may not chat, each under 25 letters. *Look at the seams* · *Count the buttons* · *Check the name* · *Come to my shop* · *See you at the stage*. Roblox checks them first |
| **Passes, products, badges** | [[Monetization Plan]], section 9 · [[Roblox Page]] | Only with your yes: passes and products can never be deleted |

**The five templates.** Players may ask Roblox to delete their data, and then you have to do it. With these, Roblox does it by itself. The scope is always `global`. Write `{UserId}` exactly like this, or nothing gets deleted.

| Kind | Store | Key |
|---|---|---|
| Standard Key | `Players_v1` | `User_{UserId}` |
| Ordered Key | `Richest_v1` | `{UserId}` |
| Ordered Key | `Bluff_v1` | `{UserId}` |
| Ordered Key | `Collectors_v1` | `{UserId}` |
| Ordered Key | `Eyes_v1` | `{UserId}` |

## 2. The day (1 hour, only you)
Best on a Wednesday: then you have two calm days for repairs before the first Saturday.
1. Studio: **File, Publish, Continue.** Is there age-restricted content? **No.** Then **Publish**. From this moment everybody from 16 on can play, in most countries. A few want the long form first, that can wait. Write down the version number
2. **Activate Analytics** ([[Numbers to Watch]])
3. Upload the **film for the page** (`Art/Roblox Page/Page video.mp4`, part 4)
4. Make **three share links**: for friends, for your YouTube channel, for TikTok (Creator Hub, Creations, *Share Links*, *Experience Links*, *Create link*). Each link counts its own visitors
5. After the first 10 visits: **Monitoring, Observability, Sessions.** Does it show red errors or crashes? Send me a picture

**Then tell nobody for two days.** Write down how many new players come from *Search* and *Other* each day (Analytics, Acquisition). This is your quiet number, to compare with later.

- Nobody comes from Home in the first days? That is no punishment. Roblox shows a new game to a few people every day, again and again, and to more of them when they stay
- Does the Creator Hub show a banner about **reduced exposure**? Then Roblox thinks our game looks too much like another one. Send me a picture of it, name and pictures can be changed
- **Better never set the game back to private** to test an update. One developer's game fell from 20 players to 5 after it. Nobody knows if that was the reason, but Studio is the better place for tests anyway

## 3. The first Saturday: auction evening
An auction with 4 real people is the heart of this game, and strangers come one by one. So give them one fixed hour.
- **Saturday, 19:00 UTC** (2 pm in New York, 8 pm in Berlin). Around that hour the most people are on Roblox
- Make an **event** on the page of the game: "Auction evening" (Creator Hub, the game, *Engagement*, *Events & Updates*, *Create Event or Update*, *public*). Make it some days before: visitors press *Notify Me* and get a message when it starts. Give it a picture of its own, that works better
- Ask every tester to bring two friends aged 16+. Aim: 10 to 15 people at once. Fewer than 6? Ask people yourself for the next Saturday, don't buy ads for it
- **The same hour every week,** each time with a reason to come: four weekly drops with 17 new collectibles are built and waiting → [[Item List]]

## 4. Videos (from day 3 on, 15 minutes a day)
**One film for the page,** on the first day. It is ready: `Art/Roblox Page/Page video.mp4`, 22 seconds of the real game. Creator Hub, the game, **Configurations**, **Places**, the place, **Videos**. It also plays on Home. In Roblox's own test two known games got 30% and 41% more plays there, which is no promise for a new one.
- Roblox checks it first, usually within a day, sometimes much longer. Three uploads a month are free, refused ones count
- Refused without a good reason? Ask Roblox's support, then write in its developer forum. There somebody got their film through

**Short videos** for TikTok and YouTube: "which one is fake?" → [[Short Videos]]. What to expect: 1,000 views bring 0 to 10 visits. So they bring the first handful of people, not a crowd.

## 5. When to go on, when to stop
Friends don't count here. The marks are mine, made from the numbers of other games.

| When | What you see | Then |
|---|---|---|
| 10 visits | no red errors | go on |
| 50 new players | half are still there after 3 minutes, 65 of 100 stamp the first fake | videos and Saturdays go on. Not reached? Stop the videos and repair the first visit |
| Day 14, 150 new players | 8 or more of 100 come back the next day, a visit lasts 10 minutes | as good as the middle of the simulation games. New pictures, then part 6 |
| | 4 to 8 of 100 | rebuild the first ten minutes, no ads |
| | under 4, or visits under 5 minutes | the core has to change. Don't pay for players |

The best tenth of the simulation games reaches 15 of 100. With so few players a number can be wrong by 4 in 100: it is a direction, not a grade.

## 6. Ads: one small test, or none
- **Nobody can tell you the price before.** Games for 16+ paid between $0.01 and $0.14 for one play (five developers, autumn 2026). So $10 buy 70 to 1,300 visits. The cheap ones were short, 1 to 3 minutes
- An ad never earns its money back here. But it can find the 100 players of part 7. Roblox itself says that many games get there without ads
- Only when part 5 is good: goal **Roblox Kids and Select**, **$5 a day for 7 days**, 4 pictures, and change nothing meanwhile. It stops by itself when the game has enough players
- Look after 5 days: what did one *counted* player cost? Others paid between $0.34 and $13. **More than $1? Stop** and repair the first minutes
- $35 are about 9,200 Robux, and turning Robux into ads can't be undone. Fine for earned Robux. Bought ones make an ad about three times as dear as paying by card
- Ads don't move your place on Home up or down. In one game visits were half as long while its ads ran, so don't mix these numbers with part 5

## 7. The second launch: players under 16
- Needs **100 different players from 16 on who are "highly engaged"** within 60 days: an old enough account, a long enough visit, and something bought anywhere on Roblox. The count stands under Publish Settings, Manage Audience. Look once a week. One game needed three weeks and about $70 of ads
- Then you fill in the **long form** ([[Roblox Page]]). *Mild* opens the game for everybody, *Moderate* only from 9 on
- Roblox checks the game. That took others from one evening to several weeks, so never promise a date
- Your account needs 2-step login and a proven age: under 18 with a video of your face, from 18 on with an ID
- It costs **1,000 Robux, once.** Take this and not the subscription (Roblox Plus): with that you can only update the game while it runs. Roblox gives the 1,000 back, but two of its pages disagree about when. So plan as if they were gone, and pay when the count is close to 100. If Roblox ever removes the game, they are lost. The shortcut for 50,000 Robux is not for us
- Afterwards 25 such players have to come within 60 days, or the game drops out again
- This is the bigger launch: pictures and first minutes have to be finished by then

**What depends on your age**

| From | You can |
|---|---|
| 13 | turn Robux into ads |
| 16 | put links to YouTube or Discord on the page of the game. TikTok shows your videos to strangers |
| 18 | pay for ads by card |

## 8. After every update
1. File, Publish
2. Creator Hub, **Restart Servers**, only the outdated ones, 10 minutes delay. That is one full market day
3. Don't go back to an old version without asking me: when the saves have changed, the old game would send players away

**Free things for quiet days**
- **Standout Games:** a row on Home that people at Roblox fill by hand with unusual games. Apply with the free form as soon as the film is approved
- **A second line under the name** (*promotional text*, 25 letters): only a test of Roblox so far. `Auction every 6 minutes`

## Sources
All read on 2026-12-26.
- **Roblox's pages for creators:** [publishing](https://create.roblox.com/docs/en-us/production/publishing/publish-games-and-places) · [players under 16](https://create.roblox.com/docs/en-us/production/publishing/kids-and-select) · [genre](https://create.roblox.com/docs/en-us/production/publishing/experience-genres) · [pictures and film](https://create.roblox.com/docs/en-us/production/publishing/thumbnails) · [how Home chooses](https://create.roblox.com/docs/en-us/discovery) and [questions about it](https://create.roblox.com/docs/en-us/discovery-faq) · [who meets whom](https://create.roblox.com/docs/en-us/matchmaking/customize-matchmaking) · [deleting data](https://create.roblox.com/docs/en-us/cloud-services/data-stores/right-to-be-forgotten) · [events](https://create.roblox.com/docs/en-us/production/promotion/experience-events) · [share links](https://create.roblox.com/docs/en-us/production/promotion/share-links) · [ads](https://create.roblox.com/docs/en-us/production/promotion/ads-manager) · [Quick Words](https://create.roblox.com/docs/en-us/chat/quick-words) · [Standout Games](https://create.roblox.com/docs/en-us/creator-programs/standout-games)
- **Roblox staff in the forum:** [100 players instead of 250](https://devforum.roblox.com/t/4930524) · [25 have to stay](https://devforum.roblox.com/t/4685717) · [no place on Home without an own picture](https://devforum.roblox.com/t/4945086) · [films on Home](https://devforum.roblox.com/t/4842601)
- **Other developers,** each one a single case: price of ads [$0.14](https://devforum.roblox.com/t/4993062), [$0.135](https://devforum.roblox.com/t/5001080), [$0.05 and $0.34 to $13 for a counted player](https://devforum.roblox.com/t/4929776), [$0.04](https://devforum.roblox.com/t/4930524), [under $0.01](https://www.youtube.com/watch?v=RvM2b_djlCE) · [with and without ads](https://devforum.roblox.com/t/4838351) · [private for 4 hours](https://devforum.roblox.com/t/4127165) · [simulation games in numbers](https://www.youtube.com/watch?v=DpH7geIUecA)
- **Best hour:** [measured for 89 days](https://rowatcher.com/news/when-is-roblox-busiest-we-mapped-every-hour-of-the-week), in spring and for all ages
