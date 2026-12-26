--[[
	REAL OR FAKE - what people say. Short, funny, readable in one second. No real names, nothing about bets or luck.
	A seller's words never tell whether his thing is real: he believes in it, or he lies.

	Lines.say(rng, "hello", { name = "Boltbot", price = "$80" })     one of the sentences, {name} and {price} are filled in. A fourth argument true: only one or two words (Lines.short)
	Lines.fill(Lines.lesson.send, { price = "$10" })                 fills in one sentence
	Lines.lesson, Lines.hints                                        what the game itself says to a beginner: at most 8 words and 40 letters, Tests/Shared_Test counts them
	Lines.three(rng, "pitch", { ... })                               three different ones, for the seller at the auction
	Lines.names                                                      names for computer bidders
	Lines.keepers                                                    { Toys = "Hopper", ... } the keepers of the six stalls
	Lines.all[key]                                                   all sentences of a key
	Lines.seen                                                       why a thing cannot go on the same stage twice: the server and both windows say the same

	KEYS  customer:     hello (stands at the counter), wait (in the line), tool (you use a tool), nervous (you found a mistake), fine (nothing is wrong there, now it costs more),
	                    worn (you saw that it is scratched or dirty), low (offer refused), rude (offer far too low), deal (you bought it), cheapdeal (you keep the fake for a few coins),
	                    panic (stamped FAKE), sent (sent away), offended (it was a Factory Error), bye (no thanks), gone (no hearts left), time (took too long), later (the talk is put aside)
	      stall keeper: stall (hello), stallfine (nothing is wrong there), stallgone (no hearts left), stallfake (you caught a fake), stallsold (somebody else was faster)
	      shopper:      love (buys), expensive, maybe (does not buy), laugh (sees at once that it is fake), angry (brings a fake back)
	      auction:      pitch (the seller chooses one of three), more (ten more for who has bought them), house (the host about a thing of the game), special (the host about the special item)
]]
local Lines = {}
Lines.all = {
	-- customers
	hello = {
		"Hi! Want to buy my {name}?", "Look what I found in my attic!", "My {name} needs a new home.", "Hello! Do you buy things like this?",
		"My mom says I have too much stuff.", "I'm saving up for a bike. Buy this?", "This was under my bed for years.", "Good day! A {name}, just for you!",
		"You look like an expert. Look at this!", "My dog keeps licking it. Please take it!", "I won this at the school fair!", "My uncle gave me this. Want it?",
		"Psst! Want to see something cool?", "I have two of these. Want one?", "I need money for a birthday present!", "Everybody wants a {name}, right?",
		"Careful! This is my treasure.", "I walked all the way here with this!",
	},
	wait = { "Is it my turn?", "I can wait.", "Ooh, nice shop!", "Hm hm hmmm ...", "La la laaa ...", "What a long line!", "I hope I still get some coins.", "My arms are getting tired." },
	tool = { "Wow, you have real tools!", "What is that thing?", "Careful with it, please!", "Ooh, science!", "Will that tickle it?", "You are very thorough ..." },
	nervous = { "Uh ... really?", "Oh! I never saw that.", "Hm. Isn't that normal?", "My brother did that!", "Oops. Okay, cheaper!", "Is it hot in here?", "Oops! My face is all red!", "Ehm ... it is a very special one?" },
	fine = { "That is perfectly fine! Now it costs more.", "Nothing is wrong there! It costs more now.", "Hey! It has to look like that. More coins!", "No no, that is right. It costs more now!", "Read your book again! Now it costs more." },
	worn = { "Okay, okay. It is not new.", "Fine, a bit cheaper then.", "I played with it a lot!", "It had a hard life.", "You see everything, don't you?" },
	low = { "Too little! A bit more, please.", "Hmm, no. But I can go down a bit.", "My piggy bank says no.", "Come on, it is worth more!", "Not enough! Try again." },
	rude = { "Are you joking?", "Is that all? Ha ha!", "For that you get the box. Empty!", "No way! That is far too little.", "I can hear my wallet crying." },
	deal = { "Deal! It is yours.", "Yes! Take good care of it!", "Great! High five!", "Sold! Thank you!", "Okay, you are good at this!", "Wow, coins! Bye bye!" },
	cheapdeal = { "Take it! I feel so silly!", "Just give me the coins. Bye!", "Okay, okay! I was never here!" },
	panic = { "Oh no! I have to go!", "It was not me! My cat did it!", "How did you see that?!", "Aaah! Not the stamp!", "Oh dear, what will mom say?", "Uh-oh ..." },
	sent = { "You won't see me again!", "I'm out of here!", "Run!", "Bye bye bye bye!", "I wanted to leave anyway!" },
	offended = { "It came like that from the factory!", "That is a famous Factory Error! Hmpf!", "It is REAL! I'll sell it somewhere else!" },
	bye = { "Okay. Maybe next time!", "Too bad. Bye!", "Then I'll ask somebody else.", "Your choice! Bye!", "Fine. My shelf will be happy." },
	gone = { "That's it! I'm leaving!", "You make me angry. Bye!", "I'll go to another shop!", "Enough! Good day!" },
	time = { "My bus is coming! Bye!", "You take too long. Bye!", "I have to go home now!", "My ice cream is melting. Bye!" },
	later = { "Go ahead, I'll wait here!", "Auction time? I'll wait for you!", "No rush. I'm not going anywhere!" },
	-- the keepers of the stalls
	stall = { "Take your time! Look closely.", "All fresh from this morning!", "Everything here has a story.", "Look, turn it around, buy it!", "Two mistakes are okay. Then I get grumpy!", "Is it real? You tell me!" },
	stallfine = { "Nothing is wrong there!", "That is how it should be!", "Look again, my friend.", "Hey! That is perfectly fine!" },
	stallgone = { "Enough for today! Come back tomorrow.", "You point at everything! See you tomorrow." },
	stallfake = { "A fake? On MY stall? Into the bin!", "Good eyes! Here is your reward.", "What?! Thank you for telling me!" },
	stallsold = { "Sold! Somebody was faster.", "Too late! It is gone." },
	-- shoppers
	love = { "I love it!", "My favorite!", "Wow! I'll take it!", "This goes on my shelf!", "Finally! I looked everywhere!", "What a great shop!", "Yes yes yes!" },
	expensive = { "Too expensive!", "Ouch, that price!", "I don't have that much!", "Maybe when it is cheaper." },
	maybe = { "Not today.", "I'm only looking.", "Hmm ... no.", "I have one already.", "Nice! But not for me." },
	laugh = { "Ha ha! That one is FAKE!", "Hey, this is not real!", "Look closer! That is a fake!" },
	angry = { "You sold me a FAKE!", "I want my money back!", "This is not real! Money back!" },
	-- the auction
	pitch = {
		"My grandma swears it is real!", "I found it in my attic!", "It is the best one I have!", "A famous singer owned this. Maybe.", "Look at it. Just look at it!",
		"I would never lie to you. Never!", "One owner. One very old owner.", "I looked at it for an hour. Twice.", "It even smells real!", "My dog guards it every night.",
		"If it is fake, I'll eat my hat!", "Be quick! I may change my mind.", "It is from a very small museum.", "Trust me. I own a shop!", "It was a gift from a wizard.",
		"I sleep next to it every night.", "Everybody says it is real. Everybody!", "My parrot says it is real.",
	},
	more = { -- Seller Lines, bought with Robux (Offers)
		"This one has its own fan club!", "My cat chose it. My cat is never wrong.", "I polished it with my best sock!", "It comes with a free high five!", "Even my goldfish remembers it!",
		"I cried when I put it on this table.", "Pirates looked for this for years!", "It was in a movie. Far in the back.", "Would this face lie to you?", "Whoever has it dances better. Trust me!",
	},
	house = { "It was in an old box without a name.", "Somebody left this at the door.", "We found it behind the popcorn machine.", "It was in the lost and found.", "Nobody knows where this comes from!" },
	special = { "And now: the special item of the day!", "The big one! Look very closely!", "Things like this come only once a day!" },
}
Lines.short = { -- the talk in one or two words: in the lesson and for the two arranged guests. There our own plate speaks at the same time, and nobody can read two things at once
	hello = "Hi!", wait = "My turn?", tool = "Ooh!", nervous = "Uh-oh!", fine = "It's fine!", worn = "Oh well!", low = "Hmm!", rude = "Hey!", deal = "Yay!", cheapdeal = "Oops!", panic = "Oh no!",
	sent = "Bye!", offended = "Hmpf!", bye = "Bye!", gone = "Bye!", time = "Bye!", later = "Okay!",
}
Lines.lesson = { -- the first three steps (Client/Tutorial)
	-- the robot with three eyes
	comes = "Your first customer is coming!", serve = "A customer! Tap SERVE!", again = "Welcome back! Tap SERVE!", count = "Tap COUNT! Look at its eyes.", book = "The book says 2 eyes. And here?",
	wrong = "3 eyes! Tap WRONG!", stamp = "Yes! Now stamp it!", send = "Send it away. You get {price}!",
	-- the real card
	next = "Next one! Tap SERVE!", buy = "Same as in the book? Buy it!", price = "Now sell it! Pick a price.", watch = "Look! Somebody wants your card!", profit = "You paid {paid} and got {price}!",
	-- the small auction
	practice = "Practice first, only for you!", one = "1. Buy a REAL thing!", two = "2. Sell YOUR fake duck!", -- the card before it
	look = "Is it REAL or FAKE? Look closely!", line = "Tap a line. It shows you where!", real = "All the same? Tap REAL!", unsure = "Sure? Which line is wrong? Look again!", ready = "Secret until the stamp! Tap READY!",
	bid = "You said REAL. Tap BID to buy!", lead = "You lead! Tap GO ON.", out = "You said FAKE. Tap I'M OUT!", silent = "Not sure? Then do not buy!", own = "Your FAKE duck! Tap a sentence!", shh = "Shh! They want your fake!",
}
Lines.hints = { -- help in the moment (Client/Hints)
	-- the two arranged guests
	worn = "Turn it! Is it like new?", cheaper = "Real, but old! Now only {price}. Buy it!", fake = "Is one line wrong? Tap it!", keep = "A FAKE! KEEP it! Fool them again!", sent = "Sent! Now wait for the bell!",
	-- Config.HINTS. The bell needs no words, only the hand
	call = "REAL or FAKE? Secret until the stamp!", bid = "Want it? Tap BID!", send = "Send your fake! Fool them all!", offer = "Too expensive? Say your own price!", stall = "You are the customer now. Look twice!", tool = "You have a {name}! Tap it!",
	easy = "First time! They go easy on you.",
}
Lines.names = {
	"Captain Crumb", "Penny Pockets", "Dusty Dan", "Tilly Tape", "Old Gus", "Professor Peek", "Granny Glitz", "Max Magnet", "Zippy Zoe", "Sir Sniffalot", "Bella Bargain", "Pip Squint",
	"Nora Nose", "Toto Tin", "Rosie Rare", "Benny Boxes", "Milo Mint", "Fuzzy Finn", "Queen Quilla", "Kiki Keys", "Hugo Hunch", "Aunt Attic", "Wanda Wink", "Mister Maybe",
}
Lines.keepers = { Toys = "Hopper", Lost = "Rusty", Antiques = "Madam Hoo", Gadgets = "Foxy Fix", Tools = "Digby", Snacks = "Chilly" } -- rabbit, raccoon, owl, fox, mole, penguin
Lines.seen = "Everybody here has seen it. Try it on your next visit!"

local function one(rng, list) return list[math.min(math.floor(rng:NextNumber() * #list) + 1, #list)] end
local function fill(text, words) return (string.gsub(text, "{(%a+)}", function(k) return words and words[k] or "it" end)) end
Lines.fill = fill
function Lines.say(rng, key, words, short) return fill(short and Lines.short[key] or one(rng, Lines.all[key]), words) end
function Lines.three(rng, key, words)
	local rest, out = table.clone(Lines.all[key]), {}
	for i = 1, 3 do local q = one(rng, rest); table.remove(rest, table.find(rest, q)); out[i] = fill(q, words) end
	return out
end
return Lines
