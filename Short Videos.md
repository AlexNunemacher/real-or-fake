---
tags: [launch, marketing, video]
game: "Real or Fake"
date: 2026-12-26
status: ready, posted by nobody yet
---
# Real or Fake: Short Videos
Back to [[Launch Plan]] · [[Roblox Page]] · [[Game Plan]]

_"Which one is fake?" is our game in ten seconds: four things, a few seconds to think, then the answer. Small channels get tens of thousands of views with such simple videos. Nobody can promise that for ours, and views are not players: 1,000 views bring 0 to 10 visits._

## The videos
Folder `Art/Short Videos`. All are 1080 x 1920, for TikTok and YouTube Shorts. The four things have numbers, so people can answer with one letter.

| Day | File | What one sees | Your own first comment |
|---|---|---|---|
| 3 | `1 Robots.mp4` | Number 3 has **three eyes.** The easiest one, so it comes first | *Under 3 seconds?* |
| 4 | `2 Three levels.mp4` | Robot, disco duck, captain. The last round has **no answer** (for you: it is number 2) | *Which number? The answer comes tomorrow* |
| 5 | `3 Captain.mp4` | The answer to yesterday: the **anchor** on the hat of number 2 is tilted | *Who was right yesterday?* |
| 6 | `4 Handhelds.mp4` | Number 4 has **three buttons** | *The real one has two* |
| 7 | `5 Disco ducks.mp4` | Number 2 says **DISKO** | *Do you read the words, too?* |
| 8 | `6 Dinosaurs.mp4` | Number 3 has **gray toes** | *Which part did you look at first?* |
| 9 | `7 Three levels again.mp4` | Handheld, dinosaur, robot puppy. Again the last round has **no answer** (it is number 1) | *Which number? The answer comes tomorrow* |
| 10 | `8 Puppies.mp4` | The answer to yesterday: number 1 says **AIBRAK** | *Two letters. Nobody told you it is easy* |
| spare | `9 Cards.mp4` | Number 3 has a **black 40** | *The real one is red* |
| spare | `10 Ducks.mp4` | Number 2 has **crooked eyes** | *Did you see it?* |

- **Real or Fake? Auction Night** stands in every video. If you choose another name, tell me, then I make them again in ten minutes
- All sounds in them are made by me. The sounds of the game belong to Roblox's library and must not be used outside of Roblox
- For more music: only songs from TikTok's *Commercial Music Library* or from the *YouTube Audio Library*

## How to post (15 minutes a day, only you)
Not before the third day after the launch ([[Launch Plan]]). One video a day. A missed day costs nothing.
1. Take the file from the folder, never the download from the other app. Videos with somebody's watermark are shown to fewer people
2. **TikTok:** *More options*, *Disclose commercial content*, *Your brand*. It is a rule, and it does not cost you views
3. **YouTube:** answer the question about videos made for kids honestly for each video. With "yes" nobody can comment. If YouTube changes your answer, you can only object once
4. Text below it, for example: `Real or Fake? Auction Night on Roblox. Open for 16+ for now` and `#roblox #spotthefake`
5. Write your first comment from the table

**Rules that can cost you the account**
- Never write *fake sneakers* or *fake cars*: TikTok forbids advertising for fake goods. *Spot the fake* is fine
- No bids and no piles of coins on TikTok. It also forbids advertising for things that look like gambling, even with play money. That is why our videos only ask the question
- The account has to belong to somebody aged 16 or older, or TikTok does not show the videos to strangers

**Links:** nobody can click on a link below a Short, and TikTok allows one in the profile only from 1,000 followers on. So most people have to type the name into Roblox. That is why it stands in the picture all the time. On your YouTube *channel page* a link works: put your share link there.

## Did it work? (day 10, 20 minutes)
Don't count views, likes or followers. Count **new players**: Creator Hub, Analytics, Acquisition, the lines *Search* and *Other*, compared with your quiet days before the first video. Other things end up there too, so only a big jump tells you something. The link on your channel page has its own number.

To compare two videos on YouTube take *Engaged views*. The normal number counts every repeat.

| What you see | What to do |
|---|---|
| About 1,000 views each | That is normal. All videos together bring a handful up to 100 people |
| One has ten times the views of the others | Tell me which one. I make four more like it |
| None has more than 2,000 views | One new beginning for the two best, then leave it |
| Fewer than 25 new players in all | Stop. Only one video a week, with the *Fake of the Day* |
| Fewer than 65 of 100 new players stamp the first fake | Stop at once and repair the first visit. Every view is wasted until then |

## Later
- **Moments:** Roblox's own place for short videos, for players from 16 on, so far only in some countries (all of the USA). Clips up to 30 seconds, filmed with Roblox's capture button, and every clip has a Join button. Film the big stamp there
- **With the testers,** if they say yes, for YouTube: *They don't know it's fake.* You send a fake into the auction, the stamp falls, everybody shouts. Hide names and chat. Friends who praise the game have to say in the video that they belong to you: in the USA that is the law

## Make more (for Claude)
`Studio/Tools/clip_make.py` puts them together: a plan with four recordings, the place of the mistake and the words. The recordings come from the game (`PagePictures.luau`, scene `clip`), the words from `page_words.ps1`. How it works stands at the top of the script. The recordings and plans lie in `Studio/Export/clips`, only on this PC, because they are too big for GitHub.
