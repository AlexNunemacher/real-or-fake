--[[
	REAL OR FAKE - all sounds and the music. The sounds themselves stand in SoundList (only official Roblox, APM and Pro Sound Effects audio).

	Sounds.start()
	Sounds.play("coin", { speed = 1.1, volume = 0.5 })       a name that is not in the list, or "none", is silent
	Ui.sound is this function, so every button and every screen makes its sound with Ui.sound("tap")
	Sounds.try("music_jazz" or nil)       plays this music now, whatever time it is (somebody chooses the music of his show). nil = the usual one again

	SoundList = {
		tap = { id = 123, volume = 0.5, speed = 1, vary = 0.05, long = 2, from = 0.1 },     vary = every time a little different, long = cut after so many seconds, from = starts there
		market = { id = 123, volume = 0.2, loop = true },      crickets, market: always there, by night and by day
		music_day = { { id = 123, volume = 0.4 }, ... }, music_night, music_results,
		music_sneaky, music_swing ... }      what the host of an auction can choose (Config.SHOW.music). His choice stands in the attribute HostMusic of workspace
	The way of a sound:  AudioPlayer - fader of its kind (sound or music, from the settings) - this device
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
local home, faders
local voices = {} -- [name] = { players }
local rnd = Random.new()

local function make(class, parent, props)
	local x = Instance.new(class)
	for k, v in props or {} do x[k] = v end
	x.Parent = parent
	return x
end
local function wire(from, to) return make("Wire", to, { SourceInstance = from, TargetInstance = to }) end
local function player(q, to)
	local p = make("AudioPlayer", home, { Asset = "rbxassetid://" .. q.id, Volume = q.volume or 0.5, PlaybackSpeed = q.speed or 1, Looping = q.loop == true })
	wire(p, to)
	return p
end

---------------------------------------------------------------- short sounds
function Sounds.play(name, o)
	local q = List[name]
	if not home or not q or not q.id or q.loop then return end
	local all = voices[name]
	if not all then all = { next = 0 }; voices[name] = all end
	all.next = all.next % (q.long and q.long > 3 and 1 or VOICES) + 1
	local p = all[all.next]
	if not p then p = player(q, faders.sound); all[all.next] = p end
	p.PlaybackSpeed = (q.speed or 1) * (o and o.speed or 1) * (1 + rnd:NextNumber(-1, 1) * (q.vary or 0))
	p.Volume = (q.volume or 0.5) * (o and o.volume or 1)
	p.TimePosition = q.from or 0
	p:Play()
	all.run = (all.run or 0) + 1
	local run = all.run
	if q.long then
		task.delay(q.long / p.PlaybackSpeed, function()
			if all[all.next] == p and all.run ~= run then return end -- it was started again
			TweenService:Create(p, TweenInfo.new(0.15), { Volume = 0 }):Play()
			task.wait(0.16)
			if all.run == run then p:Stop() end
		end)
	end
end

---------------------------------------------------------------- music: by day, during the auction, for the results. Two players, so one song fades into the next
local decks, deck, theme, songs, song = {}, 1, nil, {}, 0
local function fade(d, to, seconds) TweenService:Create(d.fader, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { Volume = to }):Play() end
local function nextSong()
	local list = theme and List[theme]
	fade(decks[deck], 0, 1.6)
	local old = decks[deck]
	task.delay(1.7, function() if decks[deck] ~= old and old.player then old.player:Stop() end end)
	if not list or #list == 0 then return end
	song = songs[theme] and songs[theme] % #list + 1 or rnd:NextInteger(1, #list) -- goes on with another one than last time
	songs[theme] = song
	deck = 3 - deck
	local d, q = decks[deck], list[song]
	if d.player then d.player:Destroy() end
	d.player = player(q, d.fader)
	d.fader.Volume = 0
	d.player.Ended:Connect(function() if decks[deck] == d then nextSong() end end)
	d.player:Play()
	fade(d, 1, 2)
end
local function play(name)
	if theme == name then return end
	theme = name
	nextSong()
end

local loops = {}
local function loop(name, on) -- crickets, market
	local q = List[name]
	if not q or not q.id then return end
	local x = loops[name]
	if on and not x then
		x = { fader = make("AudioFader", home, { Name = name, Volume = 0 }) }
		wire(x.fader, faders.sound)
		x.player = player({ id = q.id, volume = q.volume, speed = q.speed, loop = true }, x.fader)
		x.player:Play()
		loops[name] = x
	end
	if x then fade(x, on and 1 or 0, 3) end
end

---------------------------------------------------------------- what is on now
local tried -- the music that somebody is listening to while he chooses
local function mood()
	local phase, lot = State.phase, State.lot
	local night = phase == "Auction"
	local host = "music_" .. (workspace:GetAttribute("HostMusic") or "")
	if tried then play(tried)
	elseif phase == "Shop" or phase == nil then play("music_day")
	elseif phase == "Bell" then play(nil)
	elseif night then play(List[host] and host or "music_night")
	else play("music_results") end
	loop("crickets", night)
	loop("market", not night)
	-- quieter while somebody looks closely, almost silent for the drums
	local reveal = night and State.lotMe ~= nil and lot ~= nil and lot.stage == "reveal"
	fade({ fader = faders.duck }, reveal and 0.12 or Screens.now == "Counter" and 0.6 or 1, 0.5)
end

function Sounds.try(name)
	tried = name
	if home then mood() end
end

function Sounds.start()
	local m = script.Parent:FindFirstChild("SoundList")
	local ok, list = pcall(function() return m and require(m) end)
	List = ok and list or {}
	home = make("Folder", Players.LocalPlayer:WaitForChild("PlayerScripts"), { Name = "GameSounds" })
	local out = make("AudioDeviceOutput", home, { Player = Players.LocalPlayer })
	faders = { all = make("AudioFader", home, { Name = "All" }), sound = make("AudioFader", home, { Name = "Sound" }), music = make("AudioFader", home, { Name = "Music" }), duck = make("AudioFader", home, { Name = "Duck" }) }
	wire(faders.all, out); wire(faders.sound, faders.all); wire(faders.music, faders.all); wire(faders.duck, faders.music)
	for i = 1, 2 do
		decks[i] = { fader = make("AudioFader", home, { Name = "Deck" .. i, Volume = 0 }) }
		wire(decks[i].fader, faders.duck)
	end
	if RunService:IsStudio() and workspace:GetAttribute("Quiet") then faders.all.Volume = 0 end
	Ui.sound = Sounds.play
	State.on("settings", function(s)
		faders.sound.Volume = ((s.sound or Config.SETTINGS.sound) / Config.SETTINGS.most) ^ 1.5
		faders.music.Volume = ((s.music or Config.SETTINGS.music) / Config.SETTINGS.most) ^ 1.5
	end)
	for _, name in { "tap", "no", "page", "coin", "open", "close", "stamp" } do -- the most used ones are loaded before the first tap
		if List[name] and List[name].id then voices[name] = { next = 0, player(List[name], faders.sound) } end
	end
	State.on("phase", function(phase) mood(); if phase == "Bell" then Sounds.play("bell") end end)
	State.on("lot", mood)
	State.on("lotMe", mood)
	workspace:GetAttributeChangedSignal("HostMusic"):Connect(mood)
	Screens.on(mood)
end

return Sounds
