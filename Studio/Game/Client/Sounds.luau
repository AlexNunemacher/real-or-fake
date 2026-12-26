--[[
	REAL OR FAKE - all sounds, the music, and the shaking of phones and controllers. The sounds themselves stand in SoundList (only official Roblox, APM and Pro Sound Effects audio).

	Sounds.start(player)                  player: only tests bring their own
	Sounds.play("coin", { speed = 1.1, volume = 0.5, step = 3, at = place })       a name that is not in the list, or "none", is silent. Also a recording that is not loaded yet: a stamp that comes too late is worse than none
	                                      step = which note of a row that goes up (steps in SoundList)       at = Vector3, part or attachment: the sound comes from there
	                                      shake = false: this time without shaking the phone
	Sounds.play("talk", { text = "One careful owner!", who = "bear_2", mood = "angry" })     somebody speaks: small notes, as long as the letters of his bubble run. who = a figure of the market or any name, it always has the same voice
	Sounds.stop("drums")                  what still sounds under this name fades away at once
	Ui.sound is Sounds.play, so every button and every screen makes its sound with Ui.sound("tap")
	Sounds.try("music_jazz" or nil)       plays this music now, whatever time it is (somebody chooses the music of his show). nil = the usual one again
	Sounds.dip(seconds, to)               the music makes room for something big: it goes down to this part of its volume

	What can stand behind a name is written at the top of SoundList. "music_sneaky", "music_swing" ... = what the host of an auction can choose (Config.SHOW.music), his choice stands in the attribute HostMusic of workspace
	The way of a sound:  AudioPlayer [- filter] [- AudioEmitter in the market ~ AudioListener at the ear] - fader of its kind (sound or music, from the settings) - limiter - this device
	Settings: sound, music and voice (whoever speaks) 0 to 10, buzz = false: nothing shakes
	In Studio workspace.Quiet = true turns everything off.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local Config = require(game:GetService("ReplicatedStorage").Game.Config)
local Sounds = {}
local List = {}
local VOICES = 3 -- the same sound at most so often at the same time
local GAP = 0.06 -- seconds: the same sound twice in one moment is only louder
local NEAR = { 45, 210 } -- studs: full loud up to here (the camera of the auction stands 36 studs from the table), silent from there on
local GROUP, LOOPS, SPEECH = "game", "gameloops", "gamevoices" -- only our own listeners hear our emitters. Roblox puts one on the camera for the voice chat, through that everything would be there twice
local AWAY = 90 -- studs: a camera that is further away from him stands in the photo box high above the market. There he goes on hearing with his own head
local ROOSTER = Vector3.new(-10, 16, -113) -- there he stands on the stage
local DIP = 0.25
local AGAIN = 60 -- seconds: a music that comes back so soon goes on where it was. Later it is the next song
local OUT = TweenInfo.new(0.15)
local FIRST = { "tap", "no", "page", "open", "close", "coin", "stamp", "find", "good", "bad", "heart", "win", "pay", "shelf", "lay", "talk", "news", "door", "done" } -- loaded before the first tap, the others quietly afterwards
local PITCH = { cat = 0.85, sheep = 0.72, dog = 0.62, pig = 0.55, panda = 0.48, bear = 0.42, Hopper = 0.9, Chilly = 0.8, Foxy = 0.75, Rusty = 0.58, Madam = 0.46, Digby = 0.4 } -- how high the figures of the market speak, and the keepers of the stalls
local FEEL = { angry = { 0.88, 1.3 }, panic = { 1.15, 1 }, happy = { 1.06, 1 } } -- moods: how much higher, how much louder
local LETTER = 0.022 -- seconds for a letter in a bubble (CounterScreen)
local HURRY, LAST = 10, 5 -- seconds before the auction that can be heard, the last ones go up
local LIFE = { 7, 16 } -- seconds between two small sounds from somewhere in the market
local QUIET = 40 -- seconds: so short before the bell no new song begins
local home, faders, ear, me
local voices = {} -- [key] = { next =, name =, voice, ... }. key = name, which of its takes, and "@" for the ones with a place. voice = { run =, spot = attachment, parts = { { p = AudioPlayer, q = its line in the list } } }
local rnd = Random.new()

local function make(class, parent, props)
	local x = Instance.new(class)
	for k, v in props or {} do x[k] = v end
	x.Parent = parent
	return x
end
local function wire(from, to) return make("Wire", from, { SourceInstance = from, TargetInstance = to }) end -- it goes away together with what it comes from
local function player(q, to)
	local p = make("AudioPlayer", home, { Asset = "rbxassetid://" .. q.id, Volume = q.volume or 0.5, PlaybackSpeed = q.speed or 1, Looping = q.loop == true })
	if q.low then
		local f = make("AudioFilter", p, { FilterType = Enum.AudioFilterType.Highpass24dB, Frequency = q.low })
		wire(p, f); wire(f, to)
	else wire(p, to) end
	return p
end
local goals = {} -- [fader] = where it goes: many news in a row ask for the same
local function fade(f, to, seconds) -- going away begins slowly, coming begins fast: so two songs that change places are together as loud as one
	if goals[f] == to then return end
	goals[f] = to
	TweenService:Create(f, TweenInfo.new(seconds, Enum.EasingStyle.Sine, to < f.Volume and seconds > 1 and Enum.EasingDirection.In or Enum.EasingDirection.Out), { Volume = to }):Play()
end
local spots = {}
local function spot(near, group) -- a place in the market where something can be heard
	local a = make("Attachment", workspace.Terrain, { Name = "GameSound" })
	table.insert(spots, a)
	return a, make("AudioEmitter", a, { AudioInteractionGroup = group or GROUP, DistanceAttenuationMode = Enum.DistanceAttenuationMode.LinearSquared, DistanceAttenuationBounds = NumberRange.new(near[1], near[2]) })
end
local function where(x) return typeof(x) == "Vector3" and x or x:IsA("Attachment") and x.WorldPosition or x:GetPivot().Position end

---------------------------------------------------------------- the music makes room
local till, deep = 0, 1
function Sounds.dip(seconds, to)
	if not home or faders.sound.Volume <= 0 then return end -- nobody hears what it would make room for
	local now = os.clock()
	deep = math.min(to or DIP, now < till and deep or 1)
	till = math.max(till, now + seconds)
	fade(faders.dip, deep, 0.08)
	local mine = till
	task.delay(till - now, function() if till == mine then fade(faders.dip, 1, 0.9) end end)
end

---------------------------------------------------------------- phones and controllers shake
local shakes = {}
local buzzes = true -- may this phone shake? From the settings
local function shake(kind)
	if not buzzes or workspace:GetAttribute("Quiet") then return end
	if not shakes[kind] then shakes[kind] = make("HapticEffect", workspace, { Name = "GameShake", Type = Enum.HapticEffectType[kind == "hard" and "GameplayExplosion" or kind == "soft" and "GameplayCollision" or "UIClick"] }) end
	shakes[kind]:Play()
end

---------------------------------------------------------------- short sounds
local function voice(key, name, q, near) -- one more player for this sound. near = it comes from a place, and how far it can be heard
	local speaks = List[name] and List[name].every
	local v, to = { run = 0, parts = {} }, speaks and faders.voice or faders.sound
	if near then v.spot, to = spot(near, speaks and SPEECH or nil) end
	for i, part in q.parts or { q } do v.parts[i] = { q = part, p = player(part, to) } end
	if not voices[key] then voices[key] = { next = 0, name = name } end
	table.insert(voices[key], v)
	return v
end
local function ready(v)
	for _, x in v.parts do if not x.p.IsReady then return false end end
	return true
end
local function quiet(v, run, x) -- it has been long enough
	if v.run ~= run then return end -- it was started again
	x.tween = TweenService:Create(x.p, OUT, { Volume = 0 })
	x.tween:Play()
	task.delay(0.16, function() if v.run == run then x.p:Stop() end end)
end
local function begin(v, run, x, speed, loud)
	if v.run ~= run then return end
	local p, q = x.p, x.q
	if x.tween then x.tween:Cancel(); x.tween = nil end
	p.PlaybackSpeed, p.Volume = (q.speed or 1) * speed, (q.volume or 0.5) * loud
	p.TimePosition = q.from or 0 -- always: a player that stands at its end stays silent without it
	p:Play()
	if q.long then task.delay(q.long / p.PlaybackSpeed, quiet, v, run, x) end
end
local function pitch(who) -- a figure speaks low or high like its animal, everybody else by the letters of his name
	for kind, p in PITCH do if string.find(who, kind, 1, true) == 1 then return p * (0.95 + (tonumber(string.match(who, "%d+$")) or 1) % 4 * 0.035) end end
	local n = 7
	for i = 1, #who do n = (n * 31 + string.byte(who, i)) % 101 end
	return 0.45 + n / 101 * 0.4
end
local speech = 0 -- which sentence: a new one cuts the old one off
local function speak(name, q, o) -- one note for every few letters, none between two words. A liar sounds like everybody else: the voice never tells the truth about a thing
	speech += 1
	if goals[faders.voice] == 0 then return end -- what he hears now, not what the server knows: the first tap on + in the settings is heard
	local mine, text, high, feel = speech, o.text, pitch(o.who or "dog"), FEEL[o.mood] or { 1, 1 }
	local n = math.clamp(math.floor(#text * LETTER / q.every), 2, 9)
	for i = 1, n do
		local k = #text * i // n
		local letter, last = string.sub(text, k, k), i == n
		if last or not string.find(letter, "[%s%p]") then
			task.delay((i - 1) * q.every, function()
				if speech ~= mine then return end
				Sounds.play(name, { at = o.at, speed = high * feel[1] * (last and (letter == "?" and 1.15 or 0.9) or 1), volume = (o.volume or 1) * feel[2] * high ^ 0.3 })
			end)
		end
	end
end
local heard, took = {}, {} -- [name] = when it was heard last. Which of its takes that was
local function take(name, q) -- never the same one twice in a row: people do not repeat themselves
	if not q.takes then return q, name end
	local n = rnd:NextInteger(1, #q.takes - (took[name] and 1 or 0))
	if took[name] and n >= took[name] then n += 1 end
	took[name] = n
	return q.takes[n], name .. n
end
function Sounds.play(name, o)
	local q = List[name]
	if not home or not q or q.loop or not (q.id or q.parts or q.takes) then return end
	if o and o.text then speak(name, q, o) return end
	local at, now = o and o.at, os.clock()
	local kind = at and name .. "@" or name
	if now - (heard[kind] or 0) < (q.gap or GAP) then return end
	heard[kind] = now
	local one, key = take(name, q)
	if at then key ..= "@" end
	if not voices[key] then voice(key, name, one, at and (q.near or NEAR)) end
	local all, v = voices[key], nil
	for _ = 1, #all do -- the next one that is loaded
		all.next = all.next % #all + 1
		if ready(all[all.next]) then v = all[all.next] break end
	end
	if not v then return end
	if #all < VOICES then voice(key, name, one, at and (q.near or NEAR)) end -- one more for the next time. Now it has time to load
	if at then v.spot.WorldPosition = where(at) end
	local up = q.steps and o and o.step and q.steps[math.clamp(o.step, 1, #q.steps)] or 0
	local speed, loud = (o and o.speed or 1) * 2 ^ (up / 12) * (1 + rnd:NextNumber(-1, 1) * (q.vary or 0)), o and o.volume or 1
	v.run += 1
	for _, x in v.parts do
		if x.q.after then task.delay(x.q.after, begin, v, v.run, x, speed, loud) else begin(v, v.run, x, speed, loud) end
	end
	if q.dip and not (at and (ear.WorldPosition - v.spot.WorldPosition).Magnitude > (q.near or NEAR)[1] * 1.5) then Sounds.dip(q.dip) end -- the show of the others does not take the music away from somebody in his shop
	if q.buzz and not (o and o.shake == false) then shake(q.buzz) end
end
function Sounds.stop(name)
	if name == "talk" then speech += 1 end
	for _, all in voices do
		for _, v in ipairs(all.name == name and all or {}) do
			v.run += 1 -- parts that have not begun yet do not come any more
			for _, x in v.parts do if x.p.IsPlaying then quiet(v, v.run, x) end end
		end
	end
end

---------------------------------------------------------------- music: by day, during the auction, for the results. Two players, so one song fades into the next
local decks, deck, theme, songs = {}, 1, nil, {} -- songs[theme] = { n = which one of its list, at = so far it was, left = when it stopped }
local function change(ended) -- ended = this song is over, the next one of the same music comes
	local old = decks[deck]
	local gone, was = old.player, goals[old.fader] == 1 -- was = it could be heard until now
	fade(old.fader, 0, 1.6)
	if gone and was then
		local s = songs[old.theme]
		s.at, s.left = gone.TimePosition, os.clock()
		task.delay(1.7, function() if old.player == gone and goals[old.fader] == 0 then gone:Stop() end end)
	end
	local list = theme and List[theme]
	deck = 3 - deck
	if not list or #list == 0 then return end
	if ended and theme == "music_day" and State.phase == "Shop" and State.left() < QUIET and not me:GetAttribute("Learning") then return end -- the day ends quietly. Otherwise a new song would be cut off by the bell after a few seconds
	local s = songs[theme]
	local same = s ~= nil and not ended and os.clock() - s.left < AGAIN
	local n = same and s.n or s and s.n % #list + 1 or rnd:NextInteger(1, #list)
	local from = same and s.at or list[n].from or 0
	songs[theme] = { n = n, at = from, left = 0 }
	local d = decks[deck]
	if d.player then d.player:Destroy() end
	local p = player(list[n], d.fader)
	d.player, d.theme = p, theme
	p.Ended:Connect(function() if decks[deck] == d and d.player == p then change(true) end end)
	local function mine() return decks[deck] == d and d.player == p end
	task.spawn(function() -- a song is big. It has to be here before it can begin in its middle
		while mine() and not p.IsReady do task.wait(0.1) end
		if not mine() then return end
		p.TimePosition = from
		p:Play()
		fade(d.fader, 1, 2)
	end)
end
local function play(name)
	if theme == name then return end
	theme = name
	change()
end
local still = 0
local function song() -- once a second. Sometimes a song stops in its middle, players of other games report it and nobody knows why: then the next one comes
	local d = decks[deck]
	local p = theme and d.player
	still = p and p.IsReady and goals[d.fader] == 1 and not p.IsPlaying and still + 1 or 0
	if still > 2 then still = 0; change(true) end
end

local loops = {}
local function loop(name, on) -- crickets, people in the market, the fountain
	local q = List[name]
	if not q or not q.id then return end
	local x = loops[name]
	if on and not x then
		x = { fader = make("AudioFader", home, { Name = name, Volume = 0 }) }
		if q.at then
			local a, e = spot(q.near or NEAR, LOOPS)
			a.WorldPosition = Vector3.new(q.at[1], q.at[2], q.at[3])
			wire(x.fader, e)
		else wire(x.fader, faders.around) end
		x.player = player(q, x.fader)
		loops[name] = x
	end
	if not x or x.on == on then return end
	x.on = on
	if on then x.player:Play() else task.delay(3.2, function() if not x.on then x.player:Stop() end end) end -- nobody pays for what cannot be heard
	fade(x.fader, on and 1 or 0, 3)
end

---------------------------------------------------------------- what is on now
local tried -- the music that somebody is listening to while he chooses
local shown -- the item whose truth has already made its silence
local night = false -- for him
local function mood()
	local phase, lot, mine = State.phase, State.lot, State.lotMe
	local learning = me:GetAttribute("Learning") ~= nil -- in his first lesson it stays day for him, whatever the others do
	local small = lot ~= nil and mine ~= nil and lot.run == "practice" and lot.stage ~= "over"
	night = small or phase == "Auction" and not learning
	local host = "music_" .. (workspace:GetAttribute("HostMusic") or "")
	if tried then play(tried)
	elseif night then play(not small and (List[host] and host or lot and mine and lot.special and lot.stage ~= "over" and "music_special") or "music_night")
	elseif learning or phase == "Shop" or phase == nil then play("music_day")
	elseif phase == "Bell" then play(nil)
	else play("music_results") end
	local dark = night or phase == "Results" and not learning -- the sky stays dark until the new day begins (Server/Clock)
	loop("crickets", dark)
	loop("market", not dark)
	loop("birds", not dark)
	loop("fountain", true)
	loop("crowd", night and not small and lot ~= nil)
	-- quieter while somebody looks closely. The drums and the moment before the truth are almost alone, and it comes back when the crowd has calmed down
	local reveal = night and mine ~= nil and lot ~= nil and lot.stage == "reveal"
	local key = reveal and lot.run .. lot.n
	if not reveal then shown = nil end -- tomorrow there is an item number 1 again
	if reveal and (lot.truth or lot.ran) and shown ~= key then
		shown = key
		if lot.ran then Sounds.stop("drums") end -- somebody has left, there is nothing to wait for
		Sounds.dip(lot.ran and 0.5 or Config.LOT.FALL + 1.6, 0.05)
	end
	local wait = reveal and shown ~= key
	local close = Screens.now == "Counter" or Screens.now == "Daily" or night and mine ~= nil and lot ~= nil and lot.stage == "inspect"
	fade(faders.duck, wait and 0.05 or close and 0.6 or 1, wait and 0.25 or 0.6)
	fade(faders.around, wait and 0.3 or 1, 0.4)
end

function Sounds.try(name)
	tried = name
	if home then mood() end
end

local second -- the last one that could be heard
local function hurry() -- the bell has rung: the seconds until the auction
	local left = State.phase == "Bell" and math.ceil(State.left()) or 0
	if left == second then return end
	second = left
	if left < 1 or left > HURRY or me:GetAttribute("Learning") then return end
	if left > LAST then Sounds.play("tick", { volume = 0.6 }) else Sounds.play("hurry", { step = LAST + 1 - left }) end
end
local soon = 0
local function life(now) -- by day, now and then, something small from somewhere around him
	if now < soon then return end
	local first = soon == 0
	soon = now + rnd:NextNumber(LIFE[1], LIFE[2])
	if first or night or State.phase == "Bell" then return end
	local a, far = rnd:NextNumber(0, 2 * math.pi), rnd:NextNumber(20, 60)
	Sounds.play("life", { at = ear.WorldPosition + Vector3.new(math.cos(a) * far, 0, math.sin(a) * far) })
end

local function hear() -- the ear turns with the camera, so what he sees on the left sounds from the left
	local cam, body = workspace.CurrentCamera, me:IsA("Player") and me.Character
	local head = body and body:FindFirstChild("Head")
	local at = cam.CFrame.Position
	if head and (head.Position - at).Magnitude > AWAY then at = head.Position end
	ear.WorldCFrame = cam.CFrame.Rotation + at
end

function Sounds.start(player)
	local m = script.Parent:FindFirstChild("SoundList")
	local ok, list = pcall(function() return m and require(m) end)
	List = ok and list or {}
	me = player or Players.LocalPlayer
	home = make("Folder", me:WaitForChild("PlayerScripts"), { Name = "GameSounds" })
	local limiter = make("AudioLimiter", home, { MaxLevel = -1, Release = 0.12 }) -- a stamp, a crowd and a drum in one moment do not crack
	wire(limiter, make("AudioDeviceOutput", home, { Player = me:IsA("Player") and me or nil }))
	faders = {}
	local function fader(name, to, volume)
		faders[name] = make("AudioFader", home, { Name = name, Volume = volume or 1 })
		wire(faders[name], to)
	end
	fader("all", limiter, RunService:IsStudio() and workspace:GetAttribute("Quiet") and 0 or Config.LOUD)
	fader("sound", faders.all, 0) -- all three are silent until we know how loud he wants them
	fader("voice", faders.all, 0)
	fader("music", faders.all, 0)
	fader("dip", faders.music)
	fader("duck", faders.dip)
	fader("around", faders.sound) -- what is always there
	ear = make("Attachment", workspace.Terrain, { Name = "GameEar" })
	wire(make("AudioListener", ear, { AudioInteractionGroup = GROUP }), faders.sound)
	wire(make("AudioListener", ear, { AudioInteractionGroup = SPEECH }), faders.voice)
	wire(make("AudioListener", ear, { AudioInteractionGroup = LOOPS }), faders.around)
	local slow = 0
	local link = RunService.PreRender:Connect(function()
		hear()
		hurry()
		local now = os.clock()
		if now > slow then slow = now + 1; song(); life(now) end
	end)
	for i = 1, 2 do
		decks[i] = { fader = make("AudioFader", home, { Name = "Deck" .. i, Volume = 0 }) }
		wire(decks[i].fader, faders.duck)
	end
	Ui.sound = Sounds.play
	local known = false
	State.on("settings", function(s)
		for _, kind in { "sound", "voice", "music" } do fade(faders[kind], ((s[kind] or Config.SETTINGS[kind]) / Config.SETTINGS.most) ^ 1.5, known and 0.1 or 1) end
		known, buzzes = true, s.buzz ~= false
	end)
	-- everything is loaded before somebody needs it, a stamp that comes too late is no stamp. The first ones at once, the others one by one: a slow phone needs its line for the market
	local names, seen = table.clone(FIRST), {}
	for _, name in names do seen[name] = true end
	for name, q in List do if not seen[name] and not q.loop and (q.id or q.parts or q.takes) then table.insert(names, name) end end
	local function load(i)
		if not home.Parent then return end
		local name = names[i]
		local q = List[name]
		for n, one in q and (q.takes or { q }) or {} do
			local key = q.takes and name .. n or name
			if not voices[key] then voice(key, name, one) end
			if q.near and not voices[key .. "@"] then voice(key .. "@", name, one, q.near) end
		end
		if i >= #FIRST and names[i + 1] then task.delay(0.3, load, i + 1) end
	end
	for i = 1, #FIRST - 1 do load(i) end
	task.delay(4, load, #FIRST)
	local rung -- the day whose bell has rung: the news of a new part of the day comes twice
	State.on("phase", function(phase)
		mood()
		if phase == "Bell" and rung ~= State.day then
			rung = State.day
			if me:GetAttribute("Learning") then return end
			Sounds.play("bell")
			if (workspace:GetAttribute("Host") or "") == "" then task.delay(1.4, Sounds.play, "crow", { at = ROOSTER }) end -- when a player hosts he takes a break
		end
	end)
	State.on("lot", mood)
	State.on("lotMe", mood)
	me:GetAttributeChangedSignal("Learning"):Connect(mood)
	workspace:GetAttributeChangedSignal("HostMusic"):Connect(mood)
	Screens.on(mood)
	return function() -- only tests stop it again
		link:Disconnect()
		home:Destroy(); ear:Destroy()
		for _, a in spots do a:Destroy() end
	end
end

return Sounds
