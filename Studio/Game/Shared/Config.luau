--[[
	REAL OR FAKE - all numbers of the game in one place. Change them here, nowhere else.
	They come from Game Plan.md and were tuned with the simulation Tests/World_Test.luau.
	Times are seconds, chances 0 to 1, weights any numbers (only their relation counts). V = normal price of an item in the Guidebook.
]]
local Config = {}

Config.VERSION = 1 -- of the saved data. A new version needs a step in Profiles.steps
Config.PLOTS = 8 -- shops on the map
Config.SAVE = {
	every = 30, -- everybody is saved this often
	lock = 90, -- a lock that is older belongs to a dead server. Must be at least 3 x every
	boards = 120, daily = 60, -- how often the boards and the number of the day ask the store
	studio = false, -- true: also save while playing in Studio (needs access to the store, all names get "Test_" in front)
}

---------------------------------------------------------------- the market day
Config.DAY = { SHOP = 150, BELL = 15, RESULTS = 15, LENGTH = 375, WAIT = 30, SOON = 45, GUESTS = 150 } -- the auction lies between BELL and RESULTS, it takes as long as its lots take. WAIT = so long the stage waits for the first player
-- as long as everybody here is a beginner the shop time stands still, also for his two arranged guests, but for them at most GUESTS seconds. Then at most SOON seconds of it are left: his first auction is near
Config.LOT = {
	COUNT = 5, -- four from players, the last one is the special item of the game
	INSPECT = 16, BID = 12, REVEAL = 11, -- the paper with the result comes 5 seconds after the start of the reveal: the rest is time to read it. NEXT ends it
	PRACTICE = 60, -- so long every stage of the small auction in the lesson waits for him. He ends it himself: READY, his first bid, I'M OUT, NEXT
	QUIET = 3.2, -- ... only his own fake sells by itself: it is over so long after the last bid of the computers
	STAMP = 3, -- so long after the start of the reveal the stamp comes down. Only then the truth leaves the server
	FALL = 0.55, -- so long the big stamp on the stage needs to come down. Nobody writes or lights up the truth before that
	CROWD = 0.22, TELL = 0.75, -- when it has hit: so much later the people cheer or laugh, and so much later comes the sound that says how it went for me. All at once would only be noise
	REST = 2.4, -- and so long no message and no new rank comes: the stamp has the stage for itself
	LATE = 3, -- a bid in the last 3 seconds gives everybody 3 more seconds ...
	LATE_MOST = 6, -- ... but never more than 6 seconds in one lot
}

---------------------------------------------------------------- items
-- fakes = how many are fake.  tiers = how good the fakes are.  bring = how often a customer brings one [shop level]
Config.LEVELS = {
	Common = { n = 1, price = 100, fakes = 0.35, tiers = { Lazy = 50, Decent = 38, Good = 12 }, bring = { 80, 60, 45, 32 } },
	Rare = { n = 2, price = 400, fakes = 0.35, tiers = { Lazy = 15, Decent = 45, Good = 40 }, bring = { 18, 30, 36, 37 } },
	Epic = { n = 3, price = 1500, fakes = 0.40, tiers = { Decent = 25, Good = 65, Perfect = 10 }, bring = { 2, 9, 16, 24 } },
	Legendary = { n = 4, price = 6000, fakes = 0.50, tiers = { Good = 55, Perfect = 45 }, bring = { 0, 1, 3, 7 } },
	Mythic = { n = 5, price = 20000, fakes = 0.50, tiers = { Good = 50, Perfect = 50 }, bring = { 0, 0, 0, 0 } }, -- only at the auction
}
Config.LEVEL_ORDER = { "Common", "Rare", "Epic", "Legendary", "Mythic" }
-- what can be wrong. The first four can be seen, the others need a tool
Config.SEEN = { "count", "color", "label", "seams" }
Config.HIDDEN = { "weight", "uv", "serial" }
Config.TOOL_OF = { weight = "scale", uv = "lamp", serial = "book" }
Config.FINDS = { scale = "weight", lamp = "uv", book = "serial" }
Config.TIERS = { -- seen = how many visible mistakes, hidden = chance that weight, UV mark or serial are wrong too (each)
	-- small on purpose: with 0.9 and 0.7 one tap on the lamp found 87% of all fakes, and nobody had to look at the things any more
	Lazy = { seen = { 3, 4 }, hidden = 0.2 },
	Decent = { seen = { 2, 2 }, hidden = 0.3 },
	Good = { seen = { 1, 1 }, hidden = 0.2 }, -- Common and Rare: the UV mark is always wrong, or it would look like a Factory Error (Forge, the fair rule)
	Perfect = { seen = { 0, 0 }, hidden = 0.34 }, -- at least one hidden mistake, always one that the player's own tools find
}
Config.HARDER = { 0, 0.1, 0.5, 0.7, 0.85 } -- by Eye Rank: this part of the Lazy fakes a customer would bring comes as Good ones
Config.FAKE_WORTH = 0.05 -- a fake is worth 5% of V
Config.WEAR = { -- worn is not fake, only cheaper. k = what is left of the price
	chance = 0.2,
	kinds = { scratched = { 0.72, 0.86 }, dirty = { 0.78, 0.9 } },
}
Config.ODD = { -- Factory Error: a real one with one visible mistake. Only Common and Rare, only for owners of the UV lamp
	chance = 0.012, times = 20, -- worth 20 x V
	fee = 0.1, -- so much of V the expert takes when you say "Factory Error!" and it is none. Otherwise everybody would ask about every thing
}

---------------------------------------------------------------- customers and haggling
Config.CUSTOMERS = {
	first = 3, -- the first one comes 3 seconds after the shop has opened
	every = { 13, 19 }, -- then one every ... seconds, while the line has room
	line = 3, -- one at the counter, two waiting
	away = 1, -- while the owner is not in his shop only one waits, and that one never loses patience
	near = 42, -- so close to the counter the owner counts as being in the shop (studs)
	night = 0.2, -- during the auction they come five times slower. With more it would pay to stay away from the auction
	wait = 45, -- this long somebody stands at the counter without being served
	talk = 90, -- this long a talk may last
	walk = 3, -- seconds from the street to a place, or one place further in the line
}
Config.HAGGLE = {
	hearts = 3,
	ask = { 0.68, 0.82 }, -- first price, part of V
	low = { 0.50, 0.62 }, -- secret lowest price
	step = { 0.3, 0.5 }, -- after a refused offer the price comes this far towards the lowest price
	miss = 1.15, -- you point at something that is fine: price and lowest price go up by this. So tapping blindly costs more than it finds
	rude = 0.6, -- an offer below 60% of the lowest price: the price does not move at all
	flaw = 0.55, -- a proven mistake: price and lowest price fall to this part
	cheap = 0.05, -- for this part of V a caught seller gives the fake away
	bounty = 0.10, -- reward of the market for a fake that was sent away, part of V ...
	bountyLeast = 10, -- ... but at least this
}
Config.STALL = { -- the goods on the four stalls with collectibles
	price = { 0.58, 0.74 }, -- part of V, no haggling
	special = { Rare = 65, Epic = 28, Legendary = 7 }, -- one place on all stalls holds a better item every day
	hearts = 2, -- so often you may point at something that is fine before the keeper is angry until tomorrow
	bounty = 0.08,
	families = { -- what lies where. Families that are not in the game yet simply do not come
		Toys = { "Robots", "Ducks", "Teddies", "Handheld games" }, Lost = { "Sneakers", "Ducks", "Cards" }, Gadgets = { "Handheld games", "Sneakers", "Robots" },
		Antiques = { "Cards", "Handheld games", "Robots", "Cars", "Cameras", "Watches", "Crowns" }, -- at least 3 Common things each, or the 6 places cannot be filled
	},
}

Config.ROOM = { -- how much room an item has: width, height, depth in studs. Neighbours never touch
	shelf = { { 2.5, 3.2, 2.8 }, { 2.9, 3.2, 2.9 }, { 2.9, 3.2, 2.9 }, { 2.9, 3.2, 2.9 } }, -- [shop level]
	stand = { 4.4, 3.6, 3.6 }, mat = { 4.6, 3.4, 2.7 }, stall = { 2.5, 2.2, 2.1 }, daily = { 4.6, 6.3, 4.6 }, stage = { 7, 3.9, 6 },
	look = { 4.6, 4.6, 4.6 }, -- the one in the drawer, that somebody inspects
}

---------------------------------------------------------------- the player's shop
Config.SHOP = {
	[1] = { name = "Stall", slots = 4, stands = 0, back = 8, price = 0 }, -- back = places in the back room
	[2] = { name = "Corner Shop", slots = 8, stands = 2, back = 16, price = 3500 },
	[3] = { name = "Boutique", slots = 12, stands = 3, back = 24, price = 15000 },
	[4] = { name = "Gallery", slots = 16, stands = 4, back = 32, price = 60000 },
}
Config.STAND = 100 -- the show stands are the slots 101, 102 ... up to 104 in the biggest shop. What stands there is never for sale
Config.SHOPPERS = { -- people who buy from the shelves
	every = { 30, 44 }, -- seconds, while one thing is for sale
	more = 0.3, -- every further thing for sale brings them 30% faster: a full shop is worth it
	wanted = { Common = 1, Rare = 0.3, Epic = 0.12, Legendary = 0.05, Mythic = 0.03 }, -- not everybody can pay for precious things. They stand longer, so the shelves of a big shop fill up. Who does not want to wait goes to the auction
	patient = 2, -- ... from this shop level on. In the small stall everything goes fast
	walk = 3, look = 2.5,
	-- how likely one buys: { price as part of what the item looks worth, chance }, in between it is drawn as a line
	chance = { { 0.5, 0.98 }, { 0.8, 0.92 }, { 0.9, 0.87 }, { 1, 0.62 }, { 1.1, 0.42 }, { 1.25, 0.22 }, { 1.5, 0.07 }, { 1.7, 0 } },
	notice = { Lazy = 0.5, Decent = 0.3, Good = 0.12, Perfect = 0.03 }, -- he sees at once that it is a fake and only laughs
	back = { 14, 24 }, -- otherwise he comes back angry after ... seconds: refund, and the item returns as a proven fake
	tired = 3, -- after so many people in a row who found the same thing too expensive the owner hears about it
	away = 600, awayMost = 30, -- while the player is offline one shopper every ... seconds looks at the shelves, together at most so many
}
Config.PRICE = { least = 0.5, most = 1.4, choices = { 0.9, 1, 1.25 } } -- shelf price as part of what the item looks worth. choices = FAST, NORMAL, SLOW

---------------------------------------------------------------- the auction
Config.AUCTION = {
	tests = 2, -- tool tests per lot, any tool
	start = 0.25, -- first bid, part of V
	step = 0.1, -- the next bid is at least 10% higher
	jump = 0.3, -- the big bid button
	most = 2, -- a bid stops at 2 x V
	half = 0.5, -- all bids of one auction together: half the coins you have when the show begins (or when you join later)
	bonus = 1, -- the game doubles the price for the seller of a real one ...
	bonusMost = 1.3, -- ... up to 1.3 x V. Once per item, and only for things he bought from a customer or at a stall
	row = { 10, 20, 40, 80, 150 }, -- coins from the game for the 1st, 2nd ... right call in a row in one auction
	refunds = 3, -- the first bad buys are paid back by the game ...
	refundMost = 300, -- ... up to this
	bidders = 5, -- computer bidders fill up to this many people ...
	botsLeast = 2, -- ... but so many are always there, or five friends could agree to let one of them have everything cheap
	house = { Common = 55, Rare = 45 }, -- what the game puts in when players send in too few items
	special = { Rare = 30, Epic = 40, Legendary = 15, Mythic = 15 },
	again = 3, -- so many days the same special thing does not come again
}
Config.BOTS = { -- computer bidders: how often they are right, and what they pay (part of V)
	right = { real = 0.72, Lazy = 0.92, Decent = 0.80, Good = 0.62, Perfect = 0.48 },
	believes = { 0.5, 0.95 }, doubts = { 0.05, 0.3 },
	every = { 2, 3.5 }, -- seconds between two bids of the computer, so a child has time to tap. They take the big step while it is below their limit
	quick = { 1.2, 2 }, -- the same for his own fake in the lesson: there he can only watch
}

---------------------------------------------------------------- tools, snacks, progress
Config.TOOLS = {
	{ id = "scale", name = "Scale", finds = "weight", price = 150, text = "Some fakes have the wrong weight." },
	{ id = "book", name = "Serial Book", finds = "serial", price = 400, text = "Knows every number that was ever made." },
	{ id = "lamp", name = "UV Lamp", finds = "uv", price = 1200, text = "Shows the hidden mark. The only way to spot a Factory Error." },
}
Config.SNACKS = { -- they last until the end of the market day
	{ id = "cup", name = "Lemonade", price = 40, text = "Every customer has one heart more today." },
	{ id = "popcorn", name = "Popcorn", price = 60, text = "One more test for every auction item tonight." },
	{ id = "icecream", name = "Ice Cream", price = 25, text = "You run faster today." },
}
Config.RUN = 1.25 -- how much faster with ice cream
Config.REP = { -- reputation 0..100, shown as five stars
	start = 40, most = 100,
	sent = 2, deal = 0, gone = -1, wrong = -3, sold = 1, angry = -6, laugh = -1, -- gone = a customer lost all hearts, wrong = a real one stamped FAKE. deal = 0: who buys everything blindly gets no stars
	pull = { 0.8, 1.25 }, -- customers and shoppers come this much faster at 0 and at 100
	rich = { 0.7, 1.5 }, -- and so much more often they bring something Rare or better
}
Config.EYE = { Lazy = 2, Decent = 3, Good = 5, Perfect = 8, odd = 25, call = 5, special = 10, daily = 15 } -- Eye Points: only for being right
Config.RANKS = { -- gift = coins on reaching it. stamp = the frame of his stamp gets this color, for free. Every rank but the first has one
	{ name = "Rookie", at = 0, gift = 0 }, { name = "Spotter", at = 25, gift = 100, stamp = "teal" }, { name = "Appraiser", at = 250, gift = 400, stamp = "blue" },
	{ name = "Expert", at = 800, gift = 1500, stamp = "purple" }, { name = "Master", at = 2000, gift = 5000, stamp = "pink" },
}
Config.NEVER_WRONG = { calls = 40, wrong = 1 } -- who has called REAL or FAKE so often on one visit and was wrong at most once: the owner hears of it once (Stats), there may be cheats. Nobody is punished
Config.FAMILY_BONUS = 0.05 -- a complete family (a Mythic is extra): shoppers find 5% more fair for it
Config.DAILY = { -- Fake of the Day
	right = 150, wrong = 40,
	days = 7, throws = 3, -- every guess is a stamp on his card, right or wrong. So many make it full: a golden eye for the sign of his shop, and so many throws. A day without a guess costs nothing
	few = 20, -- fewer guesses than this today: the sign says "3 OF 5" and not a percent
}

---------------------------------------------------------------- what costs Robux: looks and show. Never coins, answers, luck or anything that helps to win (Monetization Plan.md)
Config.OFFERS = {
	-- asset = its number at Roblox. 0 = not for sale yet: it is shown, but nobody can buy it.   robux = the planned price. What people see is the live price of Roblox
	-- kind: a pass is his for ever, Roblox itself knows who has it. A product can be bought again and again, what it gives lies in the saved game (once = only one time)
	-- after = when he sees it first: "auction" = he was at one auction, "sale" = he has sold something there. Nothing = from the first day on
	-- wear = what he can put on: his stamp or the effect when his item is revealed      again = so many throws when he buys a "once" a second time (our window does not sell it twice, the shop of Roblox may)
	{ id = "kit", kind = "product", asset = 0, robux = 49, page = "looks", icon = "shop", once = true, throws = 5, again = 10, wear = "stamp", name = "Grand Opening Kit", text = "A glowing OPEN sign, a star stamp and 5 throws!" },
	{ id = "throws5", kind = "product", asset = 0, robux = 29, page = "show", icon = "rose", after = "auction", throws = 5, name = "5 Throws", text = "Roses, confetti or tomatoes! Throw them at the auction." },
	{ id = "throws25", kind = "product", asset = 0, robux = 119, page = "show", icon = "confetti", after = "auction", throws = 25, name = "25 Throws", text = "A big box full of roses, confetti and tomatoes!" },
	{ id = "host", kind = "product", asset = 0, robux = 59, page = "show", icon = "mic", after = "auction", name = "Host a Show", text = "Your name over the stage! You pick the music and the lights." },
	{ id = "lines", kind = "pass", asset = 0, robux = 49, page = "show", icon = "speech", after = "sale", name = "Seller Lines", text = "10 more funny things to say about your auction item." },
	{ id = "stars", kind = "pass", asset = 0, robux = 49, page = "looks", icon = "star", after = "sale", wear = "fx", name = "Star Shower", text = "Stars rain down when your item is revealed!" },
	{ id = "thunder", kind = "pass", asset = 0, robux = 79, page = "looks", icon = "bolt", after = "sale", wear = "fx", name = "Thunder Slam", text = "Lightning strikes when your item is revealed!" },
	{ id = "fireworks", kind = "pass", asset = 0, robux = 99, page = "looks", icon = "spark", after = "sale", wear = "fx", name = "Fireworks", text = "Rockets fly when your item is revealed!" },
	{ id = "gold", kind = "pass", asset = 0, robux = 299, page = "looks", icon = "goldcard", after = "auction", wear = "stamp", name = "Gold Card", text = "Gold sign, gold stamp, gold bids, and one free show to host every week!" },
}
Config.BADGES = { -- the badges of Roblox stand on his profile. asset = its number at Roblox, 0 = not made yet, then nothing happens. goal = so much of it (Server/Badges counts it out of his saved game). A new one needs a line there
	{ id = "open", asset = 0, goal = 1, icon = "shop", name = "My Own Shop", text = "Finish the lesson and open your shop." },
	{ id = "caught", asset = 0, goal = 10, icon = "stamp", name = "Sharp Eyes", text = "Catch 10 fakes at your counter." },
	{ id = "fooled", asset = 0, goal = 1, icon = "happy", name = "Fooled You!", text = "Somebody at the auction believes your fake." },
	{ id = "card", asset = 0, goal = 1, icon = "eye", name = "Golden Eye", text = "Fill a stamp card at the Fake of the Day." },
	{ id = "shop", asset = 0, goal = 4, icon = "crown", name = "The Gallery", text = "Own the biggest shop of the market." },
}
Config.SHOW = { -- the fun around the auction
	throws = { "rose", "confetti", "tomato" }, -- at the item, never at a player. Tomatoes only at a busted fake
	most = 3, -- throws for one item
	gift = 3, -- everybody gets so many after his first auction
	least = 4, -- so many players have to be here before somebody can buy a show to host
	hold = 120, -- seconds: so long his turn is kept for him while he pays
	music = { { id = "sneaky", name = "Sneaky" }, { id = "swing", name = "Swing" }, { id = "happy", name = "Happy" }, { id = "jazz", name = "Jazz" } }, -- SoundList: music_sneaky ...
	lights = { -- the beams and the bulbs of the stage. The light on the item always stays white, or people could not see its colors
		{ id = "gold", name = "Gold", colors = { { 255, 206, 84 }, { 255, 150, 40 } } }, { id = "pink", name = "Pink", colors = { { 255, 120, 196 }, { 190, 90, 255 } } },
		{ id = "blue", name = "Blue", colors = { { 80, 170, 255 }, { 80, 240, 230 } } }, { id = "green", name = "Green", colors = { { 110, 235, 110 }, { 230, 255, 90 } } },
		{ id = "party", name = "Party", colors = { { 255, 80, 90 }, { 255, 206, 84 }, { 90, 225, 110 }, { 80, 170, 255 }, { 190, 90, 255 } } },
	},
	visit = 3600, -- seconds: who comes back sooner is still on the same visit
	cards = { kit = 2, gold = 3 }, -- on which visit the card of this offer is shown, once, in a quiet moment
}

---------------------------------------------------------------- beginning and safety net
Config.START = { coins = 300, gift = 100 } -- gift = from the market when the lesson is over, once
Config.SETTINGS = { most = 10, music = 5, sound = 8, voice = 8, buzz = true } -- loudness: 0 to 10, and what a new player has. buzz = phones shake
Config.LOUD = 1.4 -- everything together. 1 = as mixed, that is about 7 dB quieter than other games on a phone. 1.4 = 3 dB louder. A limiter keeps the hardest stamp from cracking, but not above 1.8
Config.LEARNED = 99 -- data.tut of somebody who has finished or skipped the lesson. Less: so many steps are done
Config.COACH = { -- the lesson and the hints
	act = 1.2, -- seconds until the hand comes when he only has to do something ...
	think = 2, word = 0.7, -- ... and when he shall find it himself: so long, and so much more for every word. A slow reader of 9 needs 0.7 seconds for a word
	stuck = 8, -- so long he does nothing at all: more help
	life = 12, seen = 3, tries = 3, -- a hint stays so long. Shorter than "seen" on the screen and it does not count. After so many times he does not get it any more
	rest = 10, calm = 30, most = 3, -- seconds between two hints, seconds without any at the start of a visit, and how many at most in one market day
}
Config.HINTS = { "bell", "call", "bid", "send", "offer", "stall", "tool" } -- help that comes when he needs it for the first time (Client/Hints). Who comes first is more important
Config.AWAY = { hours = 3, show = 9 } -- WELCOME BACK: also when nothing was sold after so many hours. So many things it shows, the rest is "+3 more"
Config.RESCUE = {
	below = 85, gift = 100, wait = 5, -- less coins than this and nothing that could be sold: a gift after 5 seconds, once per market day
	back = 3, backMost = 300, -- the first 3 fakes that angry buyers bring back are paid by the market, up to this much each
}
Config.DROPS = { -- the weekly drops: a new family comes at midnight UTC of its date ("2027-01-15"), also while the servers run. false = not planned yet
	-- the dates have to go up from line to line, or the Fake of the Day is not the same on every server
	{ family = "Teddies", date = false },
	{ family = "Cameras", date = false },
	{ family = "Watches", date = false },
	{ family = "Crowns", date = false },
}

return Config
