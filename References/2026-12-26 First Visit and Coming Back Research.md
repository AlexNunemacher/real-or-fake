---
tags: [reference, research]
type: link
source: Roblox docs, studies, industry reports and guides, read 2026-12-26
date: 2026-12-26
---
# First Visit and Coming Back: Research
Back to [[Game Plan]] · What we made from it → [[Change Log - Real or Fake]] · Where to see it later → [[Numbers to Watch]] · Market → [[2026-12-23 Market Research (copy)]]

> **Short version:** 90 of 100 new players never come back, also in good games. So the first ten minutes count more than any reward system. Show the special thing early, help in the moment, and never punish somebody for staying away.

_The web pages were read with a tool that shortens them. Open the source once before you use a number in public._

## The numbers to compare with
Big Roblox games with over a million players a month:

| | Middle | Best 1% |
|---|---|---|
| Back after 1 day | 10.3% | 22.2% |
| Back after 7 days | 1.6% | 9.1% |
| Back after 30 days | 0.5% | 4.7% |

A visit there lasts about 7 to 10 minutes. (Two readings of the same report differ.) ([source](https://gamedevreports.substack.com/p/gameanalytics-key-roblox-and-roblox))

**Longer visits go together with coming back:** games with visits of 7 to 12 minutes get 7.9% back after a day, with 13 to 18 minutes 10.2%. That is a link, not a proof. ([source](https://www.gameanalytics.com/reports/2025-roblox-report))

**Nobody publishes** good numbers by genre, for leaving while loading, or for "still there after 5 minutes".

## The first minutes
| Rule | Why | Ours |
|---|---|---|
| Show the special thing within 5 minutes | Roblox says so ([source](https://create.roblox.com/docs/production/analytics/engagement)) | the small auction is step 3 of the lesson |
| Help in the moment, not all at the start | 45,000 players in three games: 16% more playing time in the hard game ([source](https://grail.cs.washington.edu/projects/game-abtesting/chi2012/chi2012.pdf)) | seven hints, each one when it is needed |
| At most 8 words at once | old, but still good advice ([source](https://www.gamedeveloper.com/design/gdc-2012-10-tutorial-tips-from-i-plants-vs-zombies-i-creator-george-fan)) | a test counts the words |
| Let them try first, then show the hand | timed hints ([source](https://create.roblox.com/docs/production/game-design/onboarding-techniques)) | the hand waits 1 to 2 seconds, more help after 8 |
| A big effect for a success, none for every tap | 1,699 players: only what belongs to a success made them curious ([source](https://publikationen.bibliothek.kit.edu/1000171104/152952099)) | stamp, crowd and confetti only there |
| Skipping is allowed | many skip a lesson, so the hints must come later too | SKIP, and the hints stay |
| Teach in the real place | a separate lesson place cost one game many players ([source](https://devforum.roblox.com/t/3323657)) | in their own shop |

## Coming back
**What has some proof**
- **One riddle a day, the same for everybody.** The daily puzzles of LinkedIn: 86% of the people who play come back the next day. Their own number, and adults who are there anyway. ([source](https://news.linkedin.com/2025/linkedin-announces-minisudoku-)) → our Fake of the Day
- **A count that is easy to keep.** Duolingo made its streak easier: 3.3% more people after 14 days. ([source](https://blog.duolingo.com/improving-the-streak)) → our card with 7 stamps never loses one
- **Friends.** Visits with friends last 1.9 times as long. ([source](https://devforum.roblox.com/t/announcing-the-new-friend-referral-system-for-your-experiences/3623795)) → later
- **Something new every one or two weeks.** Nearly all games that stay big do it. → our four drops

**What has none**
- **Login calendars.** One developer tested it on Roblox: people did not play more. ([source](https://devforum.roblox.com/t/do-daily-rewards-actually-keep-players-retention/3556728))
- **Gifts for playing long.** Roblox counts only 60 minutes per player and day. ([source](https://create.roblox.com/docs/en-us/discovery.md))
- **Things that never come back.** They make people angry.

## Rules and laws
- **Europe rates it.** Rewards for coming back = PEGI 7. Losing something by staying away = PEGI 12, and 12 would shut out younger children. ([source](https://pegi.info/what-do-the-labels-mean)) So here nothing is ever taken from somebody who stays away.
- **Two EU laws are only proposed** (September and November 2026). They aim at notifications, false hurry and reasons to play at fixed times. The coins for the daily guess are numbers in `Config.DAILY`, so they can be changed in one place.
- **Paid random things** need shown chances and are blocked in some countries. We have none.

## What Roblox looks at when it shows games
([source](https://create.roblox.com/docs/en-us/discovery.md))
1. Who sees the game and plays it: icon, pictures, video
2. Who leaves in the first 60 seconds, and in the next two minutes
3. On how many days somebody plays, over 28 days
4. Playing with friends

## How others teach and keep people
Seen through guides, nobody of us has played them.

| Game | Learn from it |
|---|---|
| Fake an Egg | the special thing (fooling a real player) comes within one minute |
| Storage Hunters | the lesson is the whole loop once, with an auction against computer rivals |
| Animal Hospital | the first shift is practice without pressure |
| Papers, Please | one new rule a day |
| Steal An Egg | says hello with what you have earned while you were away. No daily reward |
| Flip for Profit, the closest to us | nothing daily found. It grew with its core loop |

## Two switches at Roblox we found on the way
- **Translation:** Roblox can translate the whole game by itself, for free. But a letter on an item can be the clue, so our code keeps those letters out of it. ([source](https://create.roblox.com/docs/production/localization/automatic-translations))
- **Board of friends:** Roblox's own player list can show how friends stand. Our store `Eyes_v1` fits already. ([source](https://create.roblox.com/docs/players/leaderboards.md))

## Takeaways for Real or Fake
- **Built:** lesson of three steps, small auction, hints in the moment, two arranged guests, WELCOME BACK, card with 7 stamps, counting of 13 steps.
- **Later, after the tests with real people:** Fake Files, Wanted board, the forger of the week, boards for this week, inviting friends.
- **Never:** login calendar, a streak that breaks, energy, wheels, coins for likes.
