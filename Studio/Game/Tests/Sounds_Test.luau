-- The sounds: every name the game asks for has a line in the list, every line is used, the numbers in it make sense. And the player for them: the right voice, not twice in one moment,
-- never late, a sentence is cut off by the next one, the music makes room, nothing is there before the settings are known. It all stays silent: nobody can hear a test (Quiet)
local Client, Game = game:GetService("StarterPlayer").StarterPlayerScripts.Game, game:GetService("ReplicatedStorage").Game

return function(t)
	local Ui, State, Sounds, List, Config, Rules = require(Client.Ui), require(Client.State), require(Client.Sounds), require(Client.SoundList), require(Game.Config), require(Game.Rules)
	local function parts(q) -- every recording behind a name
		local out = {}
		for _, one in q.takes or { q } do for _, x in one.parts or { one } do table.insert(out, x) end end
		return out
	end
	local function song(name) return string.find(name, "^music_") ~= nil end

	---------------------------------------------------------------- the list
	-- names that are not written directly behind Ui.sound( or sound =
	local ASKED = { "scale", "lamp", "book", -- the tools (Bench)
		"cheer", "aww", "gasp", "laugh", "magic", -- Rules.crowd
		"sparkle", "thunder", "bang", -- the small effects (Fx)
		"build", "wings", -- the market moves (World)
		"pay", "win", "bad", -- how a talk ended (CounterScreen)
		"send", "shelf", "bin", "page", "none" } -- what a button of my things does (ItemScreen, TonightScreen)
	local SKIP = { Icons = true, SettingsScreen = true, SoundList = true } -- there "sound" is a picture, or how loud it is
	t.test("every name the game asks for is in the list, and everything in the list is used", function()
		local asked = {}
		for _, name in ASKED do asked[name] = "the list in this test" end
		for _, m in Client:GetChildren() do
			local text = not SKIP[m.Name] and t.text(m)
			if not text then continue end
			text = string.gsub(text, "%-%-[^\n]*", "")
			local function words(s) for word in string.gmatch(s, '"([%a_]+)"') do asked[word] = asked[word] or m.Name end end
			text = string.gsub(text, "SOUND%[[^%]]*%]", "") -- a table of names, they stand above
			for call in string.gmatch(text, "Ui%.sound(%b())") do words(string.match(call, "^%(([^{]*)") or "") end -- only the name, not what stands in the braces
			for call in string.gmatch(text, "Sounds%.play(%b())") do words(string.match(call, "^%(([^{]*)") or "") end
			for line in string.gmatch(text, "[^%a%.]sound = ([^,}\n]*)") do words(line) end
			for _, pattern in { "Ui%.sound, ([^\n{]*)", "Sounds%.play, ([^\n{]*)" } do for rest in string.gmatch(text, pattern) do words(rest) end end -- task.delay(0.3, Ui.sound, "coins")
		end
		local missing, idle = {}, {}
		for name, who in asked do if name ~= "none" and name ~= "fake" and not List[name] then table.insert(missing, name .. " (" .. who .. ")") end end -- "fake" stands in a comparison
		for name, q in List do if not asked[name] and not song(name) and not q.loop then table.insert(idle, name) end end
		table.sort(missing); table.sort(idle)
		t.equal(missing, {}, "asked for, but not in the list: silent")
		t.equal(idle, {}, "in the list, but nobody asks for them")
	end)
	t.test("the crowd has a sound for every end of an item", function()
		for _, truth in { "real", "fake", "odd" } do
			for _, busted in { true, false } do
				for _, me in { false, { mine = true }, { won = true }, { right = true }, { right = false } } do
					local name = Rules.crowd({ truth = truth, busted = busted, fooled = busted and 0 or 2 }, me or nil)
					t.ok(List[name], truth .. " " .. tostring(name))
					t.ok(not (name == "laugh" and me and (me.mine or me.won or me.right == false)), "nobody is laughed at who was wrong himself")
				end
			end
		end
	end)
	t.test("the crowd does not cheer for somebody who has paid too much", function()
		local dear = { truth = "real", price = 200, worth = 100 }
		t.equal(Rules.crowd(dear, { won = true, right = true }), "aww"); t.equal(Rules.crowd(dear, { right = true }), "cheer", "the others"); t.equal(Rules.crowd(dear, nil), "cheer", "somebody who only watches")
		t.equal(Rules.crowd({ truth = "real", price = 100, worth = 100 }, { won = true }), "cheer", "a fair price"); t.equal(Rules.crowd({ truth = "real", price = 200 }, { won = true }), "cheer", "nobody knows what it is worth")
		t.equal(Rules.crowd({ truth = "odd", price = 200, worth = 100 }, { won = true }), "magic")
	end)
	t.test("the numbers in the list make sense", function()
		for name, q in List do
			if song(name) then
				for _, s in q do t.ok(s.id > 0 and s.volume > 0 and s.volume <= 10 and (s.from or 0) >= 0, name) end
				continue
			end
			t.ok(#parts(q) > 0, name)
			t.ok(not q.takes or #q.takes > 1, name .. ": one take needs no list")
			for _, x in parts(q) do
				t.ok(type(x.id) == "number" and x.id > 0, name .. ": id")
				t.ok(x.volume and x.volume > 0 and x.volume <= 10, name .. ": volume")
				t.ok((x.speed or 1) > 0.3 and (x.speed or 1) < 3, name .. ": speed")
				t.ok((x.from or 0) >= 0 and (x.after or 0) >= 0 and (x.long == nil or x.long > 0.1), name .. ": times")
			end
			if q.near then t.ok(q.near[1] < q.near[2], name .. ": near") end
			if q.at then t.ok(q.loop and q.near, name .. ": only a loop has its own place") end
			for i = 2, q.steps and #q.steps or 0 do t.ok(q.steps[i] > q.steps[i - 1], name .. ": the row goes up") end
			if q.buzz then t.ok(table.find({ "tap", "soft", "hard" }, q.buzz), name .. ": buzz") end
		end
		for _, m in Config.SHOW.music do t.ok(List["music_" .. m.id], "the music of a host: " .. m.id) end
	end)

	---------------------------------------------------------------- the player
	local was = workspace:GetAttribute("Quiet")
	workspace:SetAttribute("Quiet", true)
	local me = Instance.new("Folder", workspace.GameTest) -- stands for the player
	me.Name = "Listener"
	Instance.new("Folder", me).Name = "PlayerScripts"
	State.me, State.phase, State.ends = { plot = 1 }, "Shop", State.now() + 100
	Sounds.play("tap") -- before the start: nothing, and no error
	local stop = Sounds.start(me)
	local home = me.PlayerScripts.GameSounds
	local function faders() local out = {}; for _, x in home:GetChildren() do if x:IsA("AudioFader") then out[x.Name] = x end end return out end
	local function players(id) local out = {}; for _, x in home:GetChildren() do if x:IsA("AudioPlayer") and x.Asset == "rbxassetid://" .. id then table.insert(out, x) end end return out end
	local function soon(fn, seconds, note) local till = os.clock() + seconds; while not fn() and os.clock() < till do task.wait() end; t.ok(fn(), note) end
	local calls = {}
	local play = Sounds.play
	Sounds.play = function(name, o) table.insert(calls, { name, o, os.clock() }); return play(name, o) end

	t.test("silent until the settings are known, then up", function()
		local f = faders()
		t.equal(f.all.Volume, 0, "a test cannot be heard"); t.equal(f.sound.Volume, 0); t.equal(f.voice.Volume, 0); t.equal(f.music.Volume, 0)
		State.set("settings", { music = 0, sound = 10, voice = 0 })
		soon(function() return f.sound.Volume > 0.99 end, 2, "10 of 10"); t.equal(f.music.Volume, 0, "off is off"); t.equal(f.voice.Volume, 0, "nobody speaks, but he hears the rest")
		State.set("settings", { music = 0, sound = 10, voice = 10 }); soon(function() return f.voice.Volume > 0.99 end, 2, "and now they speak")
	end)
	t.test("a sound that is not loaded is silent, a loaded one gets a second voice for the next time", function()
		local id = List.tap.id
		t.equal(#players(id), 1, "made at the start")
		soon(function() return players(id)[1].IsReady end, 20, "loaded")
		Sounds.play("tap"); t.equal(#players(id), 2)
		Sounds.play("tap"); t.equal(#players(id), 2, "twice in one moment is one")
		task.wait(0.08); Sounds.play("tap"); task.wait(0.08); Sounds.play("tap"); task.wait(0.08); Sounds.play("tap")
		t.equal(#players(id), 3, "never more than three")
		Sounds.play("none"); Sounds.play("nobody knows this"); Sounds.play("market")
	end)
	t.test("somebody speaks: some small notes, the next sentence cuts it off, and it can be switched off", function()
		table.clear(calls)
		Ui.sound("talk", { who = "cat_1", text = "One careful owner!" }); task.wait(1)
		local cat = calls[1][2].speed
		t.ok(#calls >= 3 and #calls <= 9, "so many notes: " .. #calls)
		t.ok(calls[#calls][3] - calls[1][3] < 0.8, "as long as the letters run")
		table.clear(calls)
		Ui.sound("talk", { who = "bear_1", text = "Hmm. No." }); task.wait(0.4)
		t.ok(#calls >= 1 and calls[1][2].speed < cat * 0.7, "a bear speaks lower than a cat")
		table.clear(calls)
		Ui.sound("talk", { who = "dog_1", text = "A very long sentence that goes on and on." }); Ui.sound("talk", { who = "dog_1", text = "No!" }); task.wait(0.9)
		t.ok(#calls <= 3, "only the second one: " .. #calls)
		State.set("settings", { music = 0, sound = 10, voice = 0 })
		table.clear(calls)
		Ui.sound("talk", { who = "dog_1", text = "Hello, hello?" }); task.wait(0.3); t.equal(#calls, 0, "nobody speaks")
		State.set("settings", { music = 0, sound = 10, voice = 1 })
		Ui.sound("talk", { who = "dog_1", text = "Hello!" }); task.wait(0.4); t.ok(#calls >= 1, "the first tap on + is heard, also when the server has not answered yet")
		State.set("settings", { music = 0, sound = 10, voice = 10 })
	end)
	t.test("the music makes room, and comes back", function()
		local f = faders()
		Sounds.dip(0.3, 0.1)
		soon(function() return f.dip.Volume < 0.12 end, 0.3, "down at once")
		soon(function() return f.dip.Volume > 0.98 end, 2.5, "and up again")
	end)
	t.test("music by day and at night, close things are quieter", function()
		local f = faders()
		State.set("phase", "Shop"); task.wait(0.1)
		local function on(theme) for _, s in List[theme] do if #players(s.id) > 0 then return true end end return false end
		t.ok(on("music_day"), "a song of the day")
		State.lot, State.lotMe = { run = "big", n = 1, of = 5, stage = "inspect" }, { }
		State.set("phase", "Auction"); task.wait(0.8)
		t.ok(on("music_night"), "a song of the night"); t.near(f.duck.Volume, 0.6, 0.02, "he looks closely")
		State.lot.stage = "reveal"; State.set("lot", State.lot); task.wait(0.4); t.near(f.duck.Volume, 0.05, 0.02, "the drums are alone")
		State.lot, State.lotMe = nil, nil
		State.set("phase", "Results"); task.wait(0.7); t.near(f.duck.Volume, 1, 0.02)
		local function loud(name) for _, x in home:GetChildren() do if x:IsA("AudioFader") and x.Name == name then return x.Volume end end return 0 end
		soon(function() return loud("crickets") > 0.95 and loud("birds") < 0.05 end, 4, "the sky is still dark: crickets, no birds")
		State.set("phase", "Shop"); soon(function() return loud("crickets") < 0.05 and loud("birds") > 0.95 end, 4, "a new morning")
	end)
	stop()
	t.no(me.PlayerScripts:FindFirstChild("GameSounds"))
	workspace:SetAttribute("Quiet", was)
end
