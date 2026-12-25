-- REAL OR FAKE - which sounds and which music the game uses. Sounds.luau plays them, this file is only the list.
-- All of them come from Roblox's licensed libraries: Roblox itself, APM Music (APMOfficial) and Pro Sound Effects (ProSoundEffects). Never put in an upload of somebody else.
-- volume = a guess, so that all sound equally loud (recordings of nature are very quiet, that is why crickets and market stand above 1). speed = 1 is normal. vary = every time a little higher or lower.
-- long = fades out after so many seconds of the recording (nothing: plays to its end). loop = starts again and again. Behind each one: its title and who made it
return {
	tap = { id = 10066968815, volume = 0.35, speed = 1, vary = 0.06 }, -- RBLX UI Select 02, Roblox
	no = { id = 17208353912, volume = 0.4, speed = 1, vary = 0.03 }, -- Roblox GUI - Negative, Roblox
	open = { id = 17208408337, volume = 0.35, speed = 1, vary = 0.03, long = 0.8 }, -- Roblox GUI - Tab, Roblox
	close = { id = 17208186900, volume = 0.3, speed = 1, vary = 0.03, long = 0.7 }, -- Roblox GUI - Back, Roblox
	page = { id = 15675037413, volume = 0.5, speed = 1, vary = 0.08, long = 1.2 }, -- Roblox_UI_Paper_Swipe, Roblox
	pop = { id = 9112751731, volume = 0.4, speed = 1.15, vary = 0.1 }, -- Bubble Bloop High Pitched Cute 6, ProSoundEffects
	coin = { id = 9113848418, volume = 0.5, speed = 1, vary = 0.08 }, -- Coin Bounce 2, ProSoundEffects
	coins = { id = 9113848943, volume = 0.5, speed = 1, vary = 0.04 }, -- Coins Drop Wood Table Hits Brass Gear 4, ProSoundEffects
	stamp = { id = 9114460235, volume = 1, speed = 0.9, vary = 0.03, long = 1 }, -- Fist Pounds Table Wooden Impacts 6, ProSoundEffects
	find = { id = 9126073026, volume = 0.4, speed = 1, vary = 0.03 }, -- Synth Sparkle Tone High Pitch Bell Tone Ding 1, ProSoundEffects
	heart = { id = 9113959343, volume = 0.6, speed = 1, vary = 0.05, long = 0.8 }, -- Crack Egg Crunchy 11, ProSoundEffects
	good = { id = 1839997916, volume = 0.3, speed = 1, long = 1.8 }, -- Correct Answer 1, APMOfficial
	bad = { id = 1839997989, volume = 0.3, speed = 1, long = 1.8 }, -- Wrong Answer 3, APMOfficial
	win = { id = 9045807588, volume = 0.3, speed = 1 }, -- Some Happy for Ya (sting a), APMOfficial
	fanfare = { id = 1845399641, volume = 0.35, speed = 1, long = 4 }, -- Ta Dah, APMOfficial
	shelf = { id = 9125575727, volume = 0.6, speed = 1, vary = 0.08 }, -- Gavel Movement Set Down Drop Light Wood Bounce 2, ProSoundEffects
	bell = { id = 9113584010, volume = 0.65, speed = 1, vary = 0.02, long = 2.8 }, -- Brass Hand Bell 4, ProSoundEffects
	door = { id = 9119081659, volume = 0.5, speed = 1.1, vary = 0.04, long = 2.2 }, -- Shop Door Bell Small Ceramic Teapot 1, ProSoundEffects
	gavel = { id = 9125573849, volume = 0.8, speed = 1, vary = 0.04 }, -- Gavel Hit Wood Mallet Hit Wood Single Impacts 1, ProSoundEffects
	drums = { id = 1842251033, volume = 0.6, speed = 1, long = 3.6 }, -- Snare Drum Roll, APMOfficial (3.6 = until the stamp hits the table: STAMP + FALL in Config.LOT)
	tick = { id = 9120917438, volume = 0.5, speed = 1.3, vary = 0.03, long = 0.4 }, -- Wood Impacts Soft Impacts On Temple Blocks 1, ProSoundEffects
	scale = { id = 9125783032, volume = 0.45, speed = 1.15, vary = 0.06, long = 0.95 }, -- Pot Clank Put Down Metal Lid On Pot Handle 13, ProSoundEffects
	lamp = { id = 9117885276, volume = 0.6, speed = 1.1, vary = 0.04, long = 1.1 }, -- Power Up Sweeteners 14, ProSoundEffects
	book = { id = 9118835414, volume = 0.7, speed = 0.92, vary = 0.05, long = 1.2 }, -- Scrapbook Open And Turn Pages 2, ProSoundEffects
	note = { id = 17208361335, volume = 0.35, speed = 1, long = 1.2 }, -- Roblox GUI - Notification High, Roblox
	cheer = { id = 1841221347, volume = 0.35, speed = 1, vary = 0.03 }, -- Yeah, APMOfficial
	aww = { id = 9114014836, volume = 0.7, speed = 1, vary = 0.03 }, -- Crowd Small Audience 22, ProSoundEffects
	whoosh = { id = 15674975792, volume = 0.4, speed = 1.1, vary = 0.1, long = 0.7 }, -- Roblox_UI_Whoosh_03, Roblox
	splat = { id = 9120628908, volume = 0.6, speed = 0.9, vary = 0.08, long = 0.9 }, -- Web Shoot Juicy Releases Spurts 2, ProSoundEffects
	sparkle = { id = 1841209502, volume = 0.35, speed = 1.1, vary = 0.04, long = 2.4 }, -- Beautiful Shimmer, APMOfficial
	thunder = { id = 9120019110, volume = 0.5, speed = 1.1, vary = 0.08, long = 1.8 }, -- Thunder Lightning 5, ProSoundEffects
	rocket = { id = 15674975792, volume = 0.35, speed = 0.75, vary = 0.12, long = 0.8 }, -- Roblox_UI_Whoosh_03, Roblox
	bang = { id = 9114361763, volume = 0.35, speed = 1.25, vary = 0.12, long = 1.3 }, -- Explosion Oxyacetylene Gas 1, ProSoundEffects
	build = { id = 9114757271, volume = 0.6, speed = 1, vary = 0.03 }, -- Hammer Nail Into Wood 5, ProSoundEffects
	crickets = { id = 9112764023, volume = 1.4, speed = 1, loop = true }, -- Crickets Canyon 2, ProSoundEffects
	market = { id = 9112742475, volume = 1.4, speed = 1, loop = true }, -- Asylum Birds 3, ProSoundEffects (quiet birds by day, "Asylum" is only the place of the recording)
	music_day = {
		{ id = 9039543898, volume = 0.8 }, -- Happy-Go-Plucky (b), APMOfficial
		{ id = 9039987814, volume = 0.8 }, -- All Good Things, APMOfficial
		{ id = 9045469767, volume = 0.8 }, -- Jazz Joint (b), APMOfficial
	},
	music_night = {
		{ id = 9039541953, volume = 0.8 }, -- A Sneaky Peek (a), APMOfficial
		{ id = 9039541553, volume = 0.8 }, -- Jive Alive (a), APMOfficial
	},
	music_results = {
		{ id = 9039544599, volume = 0.8 }, -- Happy-Go-Plucky (a 30), APMOfficial
	},
	-- what the host of an auction can choose (Config.SHOW.music). The same songs as above, so nobody hears a new one only because of Robux
	music_sneaky = { { id = 9039541953, volume = 0.8 } }, -- A Sneaky Peek (a)
	music_swing = { { id = 9039541553, volume = 0.8 } }, -- Jive Alive (a)
	music_happy = { { id = 9039543898, volume = 0.8 } }, -- Happy-Go-Plucky (b)
	music_jazz = { { id = 9045469767, volume = 0.8 } }, -- Jazz Joint (b)
}
