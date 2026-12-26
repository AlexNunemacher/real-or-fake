---
tags: [test, plan]
game: "Real or Fake"
date: 2026-12-26
status: ready, waiting for people
---
# Real or Fake: Test Day
Back to [[Game Plan]] · [[Change Log - Real or Fake]]

_Two tests with real people decide if this game is fun. No numbers and no computer player can answer that. You need about 2 and a half hours and 5 friends aged 16+. At least 4 of them have to be online at the same time for Test 2._

## Let them in (15 minutes, only you can do this)
The game stays private the whole time, as long as you never press **Continue** in step 2.
1. **Open the Roblox version in Studio** (not the file on the PC) and set three things:
   - **Server size 8:** File, Experience Settings, Places. The market has 8 shops, and now up to 60 people may come onto one server. Number nine would be sent away. The log warns you too (see *Where the numbers stand*)
   - **Avatars on R15 only:** File, Avatar Settings, the button with the three dots
   - **Roblox's new chat:** click *TextChatService* in the Explorer, then set *ChatVersion* to *TextChatService* in the Properties window
2. **File, Publish.** Friends and phones always play the last *published* version, not the last saved one
   - 🛑 A window may offer **Invite** and **Continue**. Press **Invite**. If a list of friends opens, invite nobody yet. Continue asks about age-restricted content, and the button Publish after that question opens the game for everybody aged 16+. If you see something else, close the window and show me a picture of it
3. **Try it on your own phone** before anybody else does
   - The very first start is the slowest, because the phone fetches every shape for the first time. I can't see that in Studio. Count the seconds until you can tap SERVE!, and look if something is still missing then: the shop, the customer, the thing on the counter
   - Leave the game and come back after a minute. Are your coins and things still there? In Studio nothing is ever saved, so this is the first time the game does it for real
4. **File, Invite early testers.** Up to 10 people. Invite 7, then 5 come
   - Tell them **two days before:** they need a finished *age check* at Roblox (you too), they have to be your friend there, and they need the Roblox *app*, not the browser
   - Are you 18 or older? Then you can invite friends from 16 on. With 16 or 17: friends from 13 on. Everybody else has to be a *trusted friend* first
   - *Can't invite* sometimes comes without a reason. That is what the two spare people are for
   - When 3 or more people are on the server, look on a computer: do the chat (upper left) or the list of players (upper right) lie on one of our buttons? They should not. My pictures from Studio never show Roblox's own windows

## Test 1: is spotting fakes fun?
One person at a time, 20 minutes each. Let them share their screen, and **don't help**. Every "what do I do now?" is a gift: write it down.

- They play the first visit, then 20 more items: customers and stalls
- You don't have to count: the game does it, see *Where the numbers stand* below. Watch their faces instead
- Join their server only for the last minutes. As long as everybody there is a beginner, the bell waits for them. With you there it does not
- **Watch these three moments closely,** no computer can answer them: the first customer after the two helped ones (do they know what to do without the hand?), the first bell (is it clear that the auction begins in a moment?), and the hand that slides over the scratched shoe (do they understand "turn me"?)
- Ask at the end: *What was the best moment? When was it boring? What did you not understand? Do you want to go on?*

| Who | Robot caught after | First 10 right | Last 10 right | Got stuck where? | Wants more? |
|---|---|---|---|---|---|
| 1 | | | | | |
| 2 | | | | | |
| 3 | | | | | |
| 4 | | | | | |
| 5 | | | | | |

**It works when** right calls rise from about 55% to 75%, and 4 of 5 want more.
**It does not work:** change items and tools once, test again. Still not fun? Then stop.

## Test 2: is fooling people fun?
4 or more people on one server, with voice or a group call. Two market days, that is 12 minutes.

- Everybody sends a fake to the auction. Fakes come from customers: stamp them and press KEEP, not SEND AWAY
- Listen: do they laugh, argue, accuse each other?

| Auction | Fakes sent by people | Of them sold | Did they laugh? | Another round? |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |

**It works when** 30 to 60% of the fakes get sold, and most people want another round.
**It does not work:** don't build the plain shop version. That is the one that keeps failing.

## Where the numbers stand
After every auction the game writes one line about each person, and one about the auction. When somebody leaves, it writes only their line. Press **F9** in the running game, then **Log** and **Server**. On a phone: the Roblox menu, **Settings**, **Developer Console**, or write `/console` into the chat. Only people who may edit the game can open that page. It looks like this:

> TEST DAY  Ann: here 14:10 | robot 0:41 | shop open 3:20 | slowest step: lot 1:05 | right: 6 of the first 10, 8 of the last 10, 17 of all 23 | own fakes: 2 shown, 1 sold
> TEST DAY  auction of day 3: 2 fakes of players shown, 1 sold | 9 of 14 calls were right

- **Right** is: bought something real, stamped a fake, the right call at the auction, or the right guess at the Fake of the Day. "No thanks" is neither right nor wrong. The lesson and the two customers after it do not count
- **Slowest step** tells you where they got stuck: `serve` find the first customer, `pointed` find the third eye, `robot` stamp it, `shelf` put a price on the card, `buy` sell it, `lot` and `auction` the small auction, `open` close the last window, `guest1` and `guest2` the two customers after that
- 🛑 **Be on the same server, let the tester leave first, then copy their line.** When the server is empty the lines are gone

## Listen (15 minutes, only you, on your phone)
I can measure how loud a sound is, but only a person can hear if it is good. Play one market day with headphones and one without. Then answer yes or no:

1. Close your eyes when an item gets its stamp in the auction. Is that the biggest moment of the whole day?
2. A customer talks. Would you still like that little voice after 20 customers?
3. Press WRONG! on something that is fine: a heart cracks, and three notes go up with the price. Make a wrong call in the auction: a small "oh no". Do both sound friendly?
4. Something from your shelf is sold while you are busy. Is the sound nice, also the tenth time?
5. Somebody bids more than you. Did you notice it without looking?
6. The crowd claps, laughs and sighs. Does that fit to animals made of bricks?
7. The phone shakes at the big stamp. Good, or too much?
8. Open another Roblox game, same phone, same volume. Is ours quieter? How loud everything is together is one number, so just tell me "louder" or "quieter"
9. Is there a song you never want to hear again? Tell me when it played: during the day, in the auction, or at the winners

Music, sounds, voices and the shaking can also be changed by every player in the settings.

## Afterwards
Give me both tables and everything they said, also the rude parts. Then we change prices, fakes and the first visit with real numbers. The rest of the list waits until then.
