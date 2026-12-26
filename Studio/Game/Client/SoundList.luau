-- REAL OR FAKE - which sounds and which music the game uses. Sounds.luau plays them, this file is only the list.
-- All of them come from Roblox's licensed libraries: Roblox itself, APM Music (APMOfficial) and Pro Sound Effects (ProSoundEffects). Never put in an upload of somebody else, and nothing from a casino.
-- The numbers are measured, not guessed: Tools/SoundLab.luau reads the recordings, `Tools/sound_lab.py <folder> mix` says how loud each one is for a new player and how loud it should be.
--   volume  0 to 10        speed  1 = normal        vary  every time a little higher or lower
--   from    where it starts, in seconds of the recording: without the silence that many recordings begin with, or it comes too late        long  fades out after so many seconds of the recording (nothing: plays to its end)
--   parts   several recordings at once, after = this one comes so many seconds later
--   takes   several ways to say the same: every time another one, never the same twice in a row
--   gap     the same sound not again within so many seconds (0.06)        steps  notes going up: { step = 3 } is the third one
--   dip     so many seconds the music makes room for it        buzz  phones and controllers shake: "tap", "soft", "hard"
--   loop    starts again and again        low  nothing deeper than this (Hz): wind and rumble are gone
--   near    for a sound that comes from a place in the market: full loud up to the first number of studs, silent from the second one on. Without it the first one is not heard: only these are loaded before they are needed
--   at      where a loop stands (x, y, z)
--   every   only the voices: so many seconds between two syllables
-- Behind each one: its title and who made it. The rule for loudness: the more often, the quieter and the shorter
local UP = { 0, 2, 4, 7, 9 } -- half tones: a happy row of notes. Higher than that it hurts the ears
local STAGE, SHOP = { 45, 210 }, { 16, 95 } -- studs. Who takes part in the auction sees the table from 36 studs away
return {
	---------------------------------------------------------------- buttons
	tap = { id = 17208396156, volume = 0.54, speed = 1, vary = 0.05 }, -- Roblox GUI - Select, Roblox
	no = { id = 17208353912, volume = 0.78, speed = 1, vary = 0.03, gap = 0.15 }, -- Roblox GUI - Negative, Roblox
	open = { id = 17208408337, volume = 0.78, speed = 1, vary = 0.03, long = 0.8 }, -- Roblox GUI - Tab, Roblox
	close = { id = 17208186900, volume = 0.95, speed = 1, vary = 0.03, long = 0.7 }, -- Roblox GUI - Back, Roblox
	page = { id = 15675037413, volume = 0.88, speed = 1, vary = 0.08, long = 1.2 }, -- Roblox_UI_Paper_Swipe, Roblox
	pop = { near = STAGE, id = 9112751731, volume = 1.1, speed = 1.15, vary = 0.1 }, -- Bubble Bloop High Pitched Cute 6, ProSoundEffects
	news = { id = 17208361335, volume = 0.27, speed = 1, long = 1.2, gap = 0.4 }, -- Roblox GUI - Notification High, Roblox. A message
	careful = { id = 9120917438, volume = 1.3, speed = 0.8, long = 0.4, gap = 0.4 }, -- Wood Impacts Soft Impacts On Temple Blocks 1, ProSoundEffects. A message that something is wrong: one low knock
	tick = { id = 9120917438, volume = 1.8, speed = 1.3, vary = 0.03, long = 0.4 }, -- the same
	hurry = { id = 9120917438, volume = 1.9, speed = 1.7, long = 0.4, steps = UP }, -- the same: the last seconds
	done = { parts = { -- a step of the first lesson is done
		{ id = 9126073026, volume = 1.1, speed = 1, from = 0.105 }, -- Synth Sparkle Tone High Pitch Bell Tone Ding 1, ProSoundEffects
		{ id = 9126073026, volume = 1.2, speed = 1.335, from = 0.105, after = 0.12 },
	} },
	---------------------------------------------------------------- the counter
	lay = { id = 9117478382, volume = 1.9, speed = 0.8, vary = 0.06, long = 0.35 }, -- Plastic Cup, put down on wood, ProSoundEffects. The thing lies on the counter
	stamp = { vary = 0.03, buzz = "soft", parts = { -- a dull knock of the table, the slap of the paper, the click of the stamp
		{ id = 9114460583, volume = 1.1, speed = 0.95, from = 0.158 }, -- Fist Pounds Table Wooden Impacts 14, ProSoundEffects
		{ id = 9114348279, volume = 1.2 }, -- Envelope Slam Down 4, ProSoundEffects
		{ id = 9125482087, volume = 0.7, speed = 1.1, from = 0.2, long = 0.7 }, -- Rubber Stamp Date Stamp (office), ProSoundEffects
	} },
	find = { near = STAGE, id = 9126073026, volume = 1.9, speed = 1, from = 0.105, steps = UP }, -- Synth Sparkle Tone High Pitch Bell Tone Ding 1, ProSoundEffects
	heart = { id = 9113959343, volume = 0.98, speed = 1, vary = 0.05, from = 0.175, long = 0.8, buzz = "tap" }, -- Crack Egg Crunchy 11, ProSoundEffects
	cheaper = { parts = { -- the price goes down: three notes down
		{ id = 9126162087, volume = 0.7, speed = 0.94 }, -- Violin String Pluck Single Notes Some Muted 12, ProSoundEffects
		{ id = 9126162087, volume = 0.7, speed = 0.79, after = 0.09 },
		{ id = 9126162087, volume = 0.78, speed = 0.63, after = 0.18 },
	} },
	dearer = { parts = { -- and up
		{ id = 9126162087, volume = 0.78, speed = 0.63 },
		{ id = 9126162087, volume = 0.7, speed = 0.71, after = 0.09 },
		{ id = 9126162087, volume = 0.7, speed = 0.84, after = 0.18 },
	} },
	shelf = { id = 9117479635, volume = 2, speed = 1, vary = 0.06 }, -- Plastic Cup, put down, ProSoundEffects
	door = { near = SHOP, id = 9119081659, volume = 0.77, speed = 1.1, vary = 0.04, from = 0.945, long = 1.3, gap = 1 }, -- Shop Door Bell Small Ceramic Teapot 1, ProSoundEffects
	coin = { id = 9113848418, volume = 0.82, speed = 1, vary = 0.08, from = 0.028 }, -- Coin Bounce 2, ProSoundEffects
	coins = { id = 9113848943, volume = 1.66, speed = 1, vary = 0.04 }, -- Coins Drop Wood Table Hits Brass Gear 4, ProSoundEffects
	pay = { id = 17208380755, volume = 0.96, speed = 1, vary = 0.03 }, -- Roblox GUI - Purchase, Roblox
	sale = { gap = 1.2, vary = 0.04, parts = { -- something was sold: the drawer of a till, and one coin. It comes all the time, so it is small
		{ id = 9113728049, volume = 0.74, speed = 1.15, from = 0.6, long = 0.4 }, -- Cash Register 2, ProSoundEffects
		{ id = 9113848418, volume = 0.44, speed = 1.19, from = 0.028, after = 0.13 }, -- Coin Bounce 2, ProSoundEffects
	} },
	bin = { id = 9116779986, volume = 1.14, speed = 1, vary = 0.04, long = 1.2 }, -- Metal Pot Set Down On Counter 18, ProSoundEffects. Thrown away
	scale = { id = 9125783032, volume = 1.1, speed = 1.15, vary = 0.06, long = 0.95 }, -- Pot Clank Put Down Metal Lid On Pot Handle 13, ProSoundEffects
	lamp = { id = 9117885276, volume = 1.16, speed = 1.1, vary = 0.04, from = 0.03, long = 1.1 }, -- Power Up Sweeteners 14, ProSoundEffects
	book = { id = 9118835414, volume = 1.64, speed = 0.92, vary = 0.05, from = 0.72 }, -- Scrapbook Open And Turn Pages 2, ProSoundEffects
	talk = { every = 0.075, vary = 0.05, takes = { -- the voices of the customers and sellers: a muted string, high or low like the figure (PITCH in Sounds)
		{ id = 9126162087, volume = 0.78 }, { id = 9126162954, volume = 0.85 }, -- Violin String Pluck Single Notes Some Muted 12 and two more, ProSoundEffects
		{ id = 9126163252, volume = 0.94 }, { id = 9126161835, volume = 0.94 },
	} },
	---------------------------------------------------------------- right and wrong
	good = { id = 1839997916, volume = 0.92, speed = 1, from = 0.065, long = 1.8, steps = UP }, -- Correct Answer 1, APMOfficial
	bad = { gap = 0.3, parts = { -- two plucked strings going down: a small "oh no". A deep buzzer cannot be heard on a phone
		{ id = 9120433071, volume = 0.85, speed = 0.749, from = 0.008 }, -- Violin String Pluck Single Note, ProSoundEffects
		{ id = 9120433071, volume = 1, speed = 0.561, from = 0.008, after = 0.18 },
	} },
	sly = { dip = 1, parts = { -- four steps on tiptoe: my fake has fooled somebody
		{ id = 9120433071, volume = 1.13, speed = 0.5, from = 0.008, long = 0.25 }, -- the same string
		{ id = 9120433071, volume = 1.07, speed = 0.595, from = 0.008, long = 0.25, after = 0.16 },
		{ id = 9120433071, volume = 1, speed = 0.749, from = 0.008, long = 0.25, after = 0.32 },
		{ id = 9120433071, volume = 1.2, speed = 0.707, from = 0.008, after = 0.48 },
	} },
	win = { id = 9045807588, volume = 0.58, speed = 1, from = 0.055, dip = 1.6 }, -- Some Happy for Ya (sting a), APMOfficial
	rank = { id = 9039546107, volume = 0.87, speed = 1, from = 0.05, dip = 3 }, -- Happy-Go-Plucky (sting), APMOfficial. A new Eye Rank: the song of the first day, very short
	fanfare = { id = 1845399641, volume = 1, speed = 1, from = 0.235, long = 4, dip = 3 }, -- Ta Dah, APMOfficial
	---------------------------------------------------------------- the auction
	bell = { id = 9113584010, volume = 0.77, speed = 1, vary = 0.02, from = 0.03, long = 2.8, dip = 2 }, -- Brass Hand Bell 4, ProSoundEffects
	crow = { near = { 120, 420 }, id = 9114370190, volume = 5.2, speed = 1, vary = 0.02, from = 7.53, long = 1.5, gap = 5 }, -- Farm Animals Rooster Crows 2 (one clean crow out of the middle), ProSoundEffects
	lot = { vary = 0.03, parts = { -- the cloth goes away, the next thing stands there
		{ id = 15674975792, volume = 0.54, speed = 0.95, from = 0.06, long = 0.4 }, -- Roblox_UI_Whoosh_03, Roblox
		{ id = 9117534186, volume = 0.42, speed = 0.9, from = 0.615, long = 0.2, after = 0.2 }, -- Plastic Ice Chest 10, a lid on wood, ProSoundEffects
	} },
	magic = { near = STAGE, id = 9039420865, volume = 2.25, speed = 1, from = 0.04, dip = 1.6 }, -- Something Magical (sting), APMOfficial. The special item, and a Factory Error
	gavel = { vary = 0.04, parts = { -- only this: now you can bid
		{ id = 9114559794, volume = 2.5 }, -- Gavel Hit Wood, ProSoundEffects
		{ id = 9114460583, volume = 0.75, speed = 1.1, from = 0.158 }, -- Fist Pounds Table Wooden Impacts 14, ProSoundEffects
	} },
	bid = { parts = { -- two knocks up: I lead
		{ id = 9120917438, volume = 1.65, speed = 1.1, long = 0.4 }, -- Wood Impacts Soft Impacts On Temple Blocks 1, ProSoundEffects
		{ id = 9120917438, volume = 1.65, speed = 1.47, long = 0.4, after = 0.09 },
	} },
	outbid = { gap = 0.3, parts = { -- two knocks down: somebody has gone higher than I
		{ id = 9120917438, volume = 1.95, speed = 1.1, long = 0.4 },
		{ id = 9120917438, volume = 2.15, speed = 0.82, long = 0.4, after = 0.1 },
	} },
	send = { parts = { -- a thing flies to the stage
		{ id = 15674975792, volume = 0.52, speed = 1.15, from = 0.06, long = 0.5 }, -- Roblox_UI_Whoosh_03, Roblox
		{ id = 9114559794, volume = 1.05, speed = 1.35, after = 0.3 }, -- Gavel Hit Wood, ProSoundEffects
	} },
	drums = { id = 1842251033, volume = 0.67, speed = 1, from = 0.39 }, -- Snare Drum Roll, APMOfficial. Its last beat comes after 3.07 seconds: then the truth is here and the stamp falls through silence (STAMP + FALL in Config.LOT)
	fall = { near = STAGE, id = 9119691083, volume = 1.3, speed = 1.2, from = 0.05 }, -- Swish Big Fat Short, ProSoundEffects. It ends after 0.37 seconds
	slam = { dip = 1.4, buzz = "hard", near = STAGE, parts = { -- the giant stamp: a heavy boom, the same one higher so that phones can play it too, and the paper
		{ id = 9113225979, volume = 0.9, speed = 0.8, from = 0.012 }, -- Axe Impact Giant Thuddy on Wood Floor 4, ProSoundEffects
		{ id = 9113225979, volume = 0.4, speed = 1.15, from = 0.012 },
		{ id = 9114348888, volume = 1.1 }, -- Envelope Slam Down 16, ProSoundEffects
	} },
	cheer = { near = STAGE, vary = 0.03, takes = { -- it is real
		{ id = 1841221347, volume = 0.67, from = 0.095 }, -- Yeah, APMOfficial
		{ parts = { { id = 1841221347, volume = 0.5, speed = 0.94, from = 0.095 }, { id = 9113137529, volume = 0.6, from = 0.33, long = 2.6 } } }, -- and Applause Nightclub 1, ProSoundEffects
	} },
	laugh = { near = STAGE, vary = 0.03, takes = { -- a fake that everybody has seen
		{ id = 9114012077, volume = 0.38, from = 0.42, long = 3 }, -- Crowd Laugh Reverberant Interior, ProSoundEffects
		{ id = 9114014155, volume = 1, from = 0.36, long = 1.7 }, { id = 9114014586, volume = 1.3, from = 0.17, long = 2.4 }, { id = 9114014691, volume = 1, from = 0.37, long = 2.2 }, -- Crowd Small Audience 7, 16, 18, ProSoundEffects
	} },
	gasp = { near = STAGE, vary = 0.03, takes = { -- a fake that has fooled somebody: "oh!"
		{ id = 9114013354, volume = 7, from = 0.9, long = 2.4 }, { id = 9114013353, volume = 6.5, from = 1.1, long = 1.9 }, -- Crowd Reaction 4 and 3, ProSoundEffects
		{ id = 9114013031, volume = 5.7, from = 0.42, long = 1.6 }, { id = 9114013034, volume = 8, from = 0.98, long = 1.2 }, -- Crowd Reaction 1 and 2, ProSoundEffects
	} },
	aww = { near = STAGE, id = 9114010229, volume = 3.5, speed = 1, vary = 0.03, from = 0.7, long = 1.7, dip = 1.2 }, -- Crowd Disappointment 2, ProSoundEffects. My own fake was caught: sad with him, nobody laughs at him
	---------------------------------------------------------------- show and market
	whoosh = { near = STAGE, id = 15674975792, volume = 0.65, speed = 1.1, vary = 0.1, long = 0.7 }, -- Roblox_UI_Whoosh_03, Roblox
	splat = { near = STAGE, id = 9120628908, volume = 0.48, speed = 0.9, vary = 0.08, long = 0.9, gap = 0.12 }, -- Web Shoot Juicy Releases Spurts 2, ProSoundEffects
	sparkle = { near = STAGE, id = 1841209502, volume = 0.67, speed = 1.1, vary = 0.04, long = 2.4 }, -- Beautiful Shimmer, APMOfficial
	thunder = { near = STAGE, id = 9120019110, volume = 1.65, speed = 1.1, vary = 0.08, from = 1.385, long = 1.7 }, -- Thunder Lightning 5, ProSoundEffects
	rocket = { near = STAGE, id = 15674975792, volume = 0.6, speed = 0.75, vary = 0.12, long = 0.8 }, -- Roblox_UI_Whoosh_03, Roblox
	bang = { near = STAGE, vary = 0.1, parts = { -- fireworks: the bang, and what falls down afterwards
		{ id = 9114361763, volume = 0.88, speed = 1.25, long = 1.3 }, -- Explosion Oxyacetylene Gas 1, ProSoundEffects
		{ id = 9114447505, volume = 0.55, from = 0.5, long = 1.6, after = 0.12 }, -- Fireworks Sparks 3, ProSoundEffects
	} },
	build = { near = { 30, 140 }, vary = 0.03, gap = 2, parts = { -- a new shop falls into place: boards, and the last nail (Scripts/MarketLife, 2.1 seconds)
		{ id = 9120855224, volume = 0.9, from = 0.04 }, -- Wood Drop Boards Falling To Floor 15, ProSoundEffects
		{ id = 9120855224, volume = 0.8, speed = 1.2, from = 0.04, after = 0.55 },
		{ id = 9120855224, volume = 0.95, speed = 0.88, from = 0.04, after = 1.05 },
		{ id = 9114757271, volume = 0.7, from = 0.43, after = 1.7 }, -- Hammer Nail Into Wood 5, ProSoundEffects
	} },
	wings = { near = { 14, 70 }, id = 9113444620, volume = 2.6, speed = 1, vary = 0.08, from = 0.35, long = 1.4, gap = 0.2 }, -- Bird Wing Flaps Pigeon Two 1, ProSoundEffects
	life = { near = { 25, 100 }, vary = 0.06, takes = { -- by day, now and then, from somewhere around him: the market is never quite still
		{ id = 9125390319, volume = 0.26, from = 0.25, long = 1.2 }, -- Bicycle Bell Ringing, ProSoundEffects
		{ id = 9114757271, volume = 0.25, speed = 0.95, from = 0.43 }, -- Hammer Nail Into Wood 5, ProSoundEffects
		{ id = 9114014691, volume = 0.3, speed = 1.05, from = 0.37, long = 2.2 }, -- Crowd Small Audience 18 (a few people laugh), ProSoundEffects
		{ id = 9113444620, volume = 2, from = 0.35, long = 1.4 }, -- Bird Wing Flaps Pigeon Two 1, ProSoundEffects
	} },
	---------------------------------------------------------------- always there
	market = { id = 9112879448, volume = 1.1, speed = 1, loop = true, low = 180 }, -- Street Crowd 2 (people, steps, children, birds), ProSoundEffects. By day
	birds = { id = 9112831327, volume = 2.5, speed = 1, loop = true, low = 900 }, -- Morning Birds Active Chirping, ProSoundEffects. By day
	crickets = { id = 9112764023, volume = 9, speed = 1, loop = true, low = 1800 }, -- Crickets Canyon 2, ProSoundEffects. By night
	fountain = { id = 9120557306, volume = 0.5, speed = 1, loop = true, low = 200, near = { 10, 75 }, at = { 0, 9, 22 } }, -- Water Fountain, ProSoundEffects
	crowd = { id = 9114010096, volume = 4.5, speed = 1, loop = true, low = 150, near = { 25, 170 }, at = { 0, 10, -90 } }, -- Crowd Busy 3, ProSoundEffects. At the stage during the auction
	---------------------------------------------------------------- music. from = on a strong beat, where the band has begun
	music_day = {
		{ id = 9039543898, volume = 0.75 }, -- Happy-Go-Plucky (b), APMOfficial
		{ id = 9039987814, volume = 0.85 }, -- All Good Things, APMOfficial
		{ id = 9039542393, volume = 0.8 }, -- Catching the Tail (b), APMOfficial
		{ id = 9045469767, volume = 0.75 }, -- Jazz Joint (b), APMOfficial
		{ id = 9039543899, volume = 0.8, from = 15.55 }, -- Snappy Clappy (b), APMOfficial
	},
	music_night = {
		{ id = 9039541953, volume = 0.8, from = 20.83 }, -- A Sneaky Peek (a), APMOfficial
		{ id = 9048060966, volume = 1.9, from = 0.3 }, -- Quietly Quizzical (b), APMOfficial
		{ id = 9039541553, volume = 0.75, from = 19.11 }, -- Jive Alive (a), APMOfficial
		{ id = 9039543455, volume = 0.94 }, -- Playing it Straight (b), APMOfficial
		{ id = 9039542759, volume = 0.85 }, -- Made of Wax (c), APMOfficial
	},
	music_special = {
		{ id = 9047818253, volume = 1.7 }, -- So Sneaky (Minimalist), APMOfficial. 38 seconds, as long as one item: only for the special one
	},
	music_results = {
		{ id = 9039544599, volume = 0.75 }, -- Happy-Go-Plucky (a 30), APMOfficial
	},
	-- what the host of an auction can choose (Config.SHOW.music). The same songs as above, so nobody hears a new one only because of Robux
	music_sneaky = { { id = 9039541953, volume = 0.8, from = 20.83 } }, -- A Sneaky Peek (a)
	music_swing = { { id = 9039541553, volume = 0.75, from = 19.11 } }, -- Jive Alive (a)
	music_happy = { { id = 9039543898, volume = 0.75 } }, -- Happy-Go-Plucky (b)
	music_jazz = { { id = 9045469767, volume = 0.75 } }, -- Jazz Joint (b)
}
