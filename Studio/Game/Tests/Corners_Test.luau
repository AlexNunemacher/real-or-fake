-- The chat and the list of all players lie over everything of ours, and no picture that Studio takes shows them. So here we measure, with the sizes from the pictures in the docs of Roblox
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Device, Walls = require(script.Parent.Device), require(script.Parent.Walls)
local CHAT = { 8, 62, 488, 320 } -- pixels on the screen: left, top, right, bottom. They do not grow with the screen
local LIST = { wide = 390, top = 61, head = 41, line = 33.4, edge = 10 } -- with our two numbers behind every name

return function(t)
	local d = Device.new(t, { screens = { "Settings", "Stock", "Book" }, start = "all" })
	local Ui, State, Screens = d.Ui, d.State, d.Screens
	local walls = Walls.new(d)
	local Hud = require(Client.Hud)
	d.me:SetAttribute("Learning", nil)
	local finger = false
	function Ui.touch() return finger end
	Hud.start()
	for _, name in { "stock", "book", "extras", "auction", "shop", "gear" } do Hud.parts[name].gui.Visible = true end

	---------------------------------------------------------------- where our big buttons stand
	local function list(wide, players) return { wide - 8 - LIST.wide, LIST.top, wide - 8, LIST.top + LIST.head + players * LIST.line + LIST.edge } end
	local function area(name) -- on the screen: the bar of Roblox pushes this layer down
		local a = walls.area(Hud.parts[name].gui)
		return { a[1], a[2] + 58, a[3], a[4] + 58 }
	end
	for note, q in { ["a window on a computer"] = { 1286, 764, 8 }, ["a small laptop"] = { 1366, 700, 8 }, ["a whole computer screen"] = { 1920, 1080, 8 }, ["the narrowest window"] = { 960, 640, 7 } } do
		t.test("nothing of Roblox lies on the big buttons: " .. note, function()
			walls.screen({ q[1], q[2] })
			task.wait(); task.wait()
			for _, name in { "stock", "book", "extras", "auction", "shop", "gear" } do
				local a = area(name)
				t.no(walls.touch(a, CHAT, 0), name .. " is under the chat: " .. a[2])
				t.no(walls.touch(a, list(q[1], q[3]), 0), name .. " is under the list: " .. a[2])
				t.ok(a[1] >= 0 and a[2] >= 58 and a[3] <= q[1] and a[4] <= q[2], name .. " is outside of the screen")
				t.no(walls.touch(a, area("goal"), 0), name .. " and the goal are in one place")
			end
		end)
	end
	t.test("with fingers they stand in the upper half as before: down there are the thumbs", function()
		finger = true; Hud.corners()
		walls.screen(Walls.PHONE)
		task.wait(); task.wait()
		for _, name in { "stock", "auction" } do t.near(area(name)[2], 58 + 0.14 * (Walls.PHONE[2] - 58), 2, name) end
		finger = false; Hud.corners()
		task.wait()
		t.ok(area("auction")[2] > 100, "a mouse again")
	end)

	t.test("every window frees the mouse: in the first person view Roblox holds it in the middle", function()
		for _, name in { "Settings", "Stock", "Book" } do
			d.open(name)
			local glass = Ui.home[name .. "Screen"].Root.Panel:FindFirstChild("Glass")
			t.ok(glass and glass.Modal and Ui.seen(glass), name)
			Screens.close(); task.wait(0.2); t.no(Ui.seen(glass), name .. " is closed")
		end
	end)

	t.test("bigger letters, chosen in the settings of Roblox: no text of ours keeps a fixed size, or it would grow out of its box", function()
		local function fixed() local n = 0; for _, x in Ui.home:GetDescendants() do if x:IsA("TextLabel") and not x.TextScaled then n += 1 end end return n end
		local was, many = Ui.large, fixed()
		t.ok(many > 5, "normally some have one: " .. many)
		Ui.tame(); t.equal(fixed(), many, "nobody has chosen anything")
		function Ui.large() return true end
		Ui.tame(); t.equal(fixed(), 0, "he does it in the middle of the game")
		local new = Ui.text(Ui.home.SettingsScreen.Root, { text = "SKYHOOPSTER", raw = true, size = 30 }); t.equal({ new.TextScaled, new:FindFirstChildOfClass("UITextSizeConstraint"):GetAttribute("Most") }, { true, 30 }, "and what is made later")
		new:Destroy(); Ui.large = was
	end)

	t.test("Reduce Motion, switched on in the settings of Roblox: nothing shakes, pops in or flies around", function()
		local was = Ui.calm
		t.no(Ui.calm(), "nobody has switched it on")
		local box = Ui.box(Ui.home.SettingsScreen.Root, { name = "Calm" })
		local function scale() return box.Move.Scale end
		box.Visible = false; Ui.show(box, true); t.ok(scale() < 0.9, "normally it pops in")
		Ui.pop(box, 1.5); t.ok(scale() > 1.2, "and jumps")
		Ui.shake(box); t.ok(box:GetAttribute("Shaking"), "and shakes")
		task.wait(0.5)
		box:SetAttribute("Shaking", nil)
		function Ui.calm() return true end
		box.Visible = false; Ui.show(box, true); t.ok(box.Visible); t.near(scale(), 1, 0.001, "it is just there")
		Ui.pop(box, 1.5); t.near(scale(), 1, 0.001)
		Ui.shake(box); t.no(box:GetAttribute("Shaking"))
		Ui.show(box, false); task.wait(0.4); t.no(box.Visible, "it goes away all the same")
		box:Destroy(); Ui.calm = was
	end)

	---------------------------------------------------------------- code of ours with stand-ins for the parts of Roblox that no test can press
	local function signal()
		local fns = {}
		return { Connect = function(_, fn) table.insert(fns, fn) end }, function() for _, fn in fns do task.spawn(fn) end end
	end
	local function run(module, own) -- own = { name of the service = its stand-in }
		local fn, err = loadstring("local game, script, require = ...; " .. t.text(module), module.Name)
		assert(fn, err)
		return fn({ GetService = function(_, name) return own[name] or game:GetService(name) end }, module, require)
	end

	t.test("Reduce Motion: no coins fly over the screen, and no rays turn", function()
		local T, was = run(Client.Toasts, {}), Ui.calm -- the real one: the test device has its own Toasts.big
		T.start()
		local layer = Ui.home.Toasts.Root
		local function count() return #layer:GetChildren() end
		local function rays() return layer.Big:FindFirstChildOfClass("ImageLabel").Rotation end
		local none = count()
		T.fly(5); task.wait(0.3); t.ok(count() > none, "normally coins fly"); d.soon(function() return count() == none end, "all have landed", 3)
		T.big({ title = "SPOTTER!", text = "New Eye Rank!" }); task.wait(0.4); t.ok(rays() > 1, "and the rays turn"); layer.Big:Destroy()
		function Ui.calm() return true end
		T.fly(5); task.wait(0.3); t.equal(count(), none, "no coins")
		T.big({ title = "SPOTTER!", text = "New Eye Rank!" }); task.wait(0.4); t.equal(rays(), 0, "the rays stand still"); layer.Big:Destroy()
		Ui.calm = was
	end)
	t.test("another language in the middle of the game: the texts that are there already may shrink too, only the clues stay as they are", function()
		local spoke, changed = signal()
		local me = { LocaleId = "en-us", GetPropertyChangedSignal = function(_, name) assert(name == "LocaleId", name); return spoke end }
		local K = run(Client.Ui, { Players = { LocalPlayer = me } })
		K.home = Instance.new("Folder", workspace.GameTest)
		local root = K.layer("Tongue", 1)
		local old, clue = K.text(root, { text = "TAKE BACK", size = 21, box = { 120, 28 } }), K.text(root, { text = "SKYHOOPSTER", size = 21, raw = true, box = { 120, 28 } })
		t.no(old.TextScaled, "in English it keeps its size")
		me.LocaleId = "de-de"; changed()
		t.ok(K.foreign); t.ok(old.TextScaled); t.no(clue.TextScaled, "a clue is never translated"); t.ok(K.text(root, { text = "TAKE BACK", size = 21 }).TextScaled, "and what is made later")
		t.equal(old:FindFirstChildOfClass("UITextSizeConstraint"):GetAttribute("Most"), 21)
		me.LocaleId = "en-us"; changed(); t.no(K.foreign, "English again")
	end)
	t.test("another language, told only by his Translator: at once, a moment after the start, and in the menu", function()
		local function silent() return { LocaleId = "en-us", GetPropertyChangedSignal = function() return (signal()) end } end -- the player himself never tells anything
		local told, tell = signal()
		local his = { LocaleId = "en-us", GetPropertyChangedSignal = function(_, name) assert(name == "LocaleId", name); return told end }
		local comes
		local function start(late)
			local me = silent()
			local K = run(Client.Ui, { Players = { LocalPlayer = me }, LocalizationService = { GetTranslatorForPlayerAsync = function(_, p)
				assert(p == me)
				if late then comes = coroutine.running(); coroutine.yield() end
				return his
			end } })
			K.home = Instance.new("Folder", workspace.GameTest)
			return K, K.text(K.layer("Tongue", 1), { text = "TAKE BACK", size = 21, box = { 120, 28 } })
		end
		local K, old = start()
		t.no(K.foreign); t.no(old.TextScaled)
		his.LocaleId = "pt-br"; tell()
		t.ok(K.foreign, "in the menu"); t.ok(old.TextScaled)
		t.ok((start()).foreign, "at once")
		K, old = start(true)
		t.no(K.foreign, "nobody knows it yet"); t.no(old.TextScaled)
		task.spawn(comes)
		t.ok(K.foreign, "a moment later"); t.ok(old.TextScaled)
	end)

	---------------------------------------------------------------- the two windows of Roblox
	local BACK = 1.5 -- seconds: so long both wait before they come back
	local function corners() -- a new player. Every one has his own chat and his own list
		local input, changed = signal()
		local focus, focused = signal()
		local gone, released = signal()
		local box
		local line = { IsFocused = false, GetPropertyChangedSignal = function(_, name) assert(name == "IsFocused", name); return focus end }
		local x = { chat = true, shown = true, asked = 0, silent = false, window = { WidthScale = 1, HeightScale = 1 } }
		local C = run(Client.Corners, {
			UserInputService = { GetPropertyChangedSignal = function(_, name) assert(name == "PreferredInput", name); return input end, GetFocusedTextBox = function() return box end, TextBoxFocusReleased = gone },
			TextChatService = { FindFirstChildOfClass = function(_, class) return class == "ChatInputBarConfiguration" and line or class == "ChatWindowConfiguration" and x.window or nil end },
		})
		C.roblox = {
			chat = function(on)
				if x.silent then error("ChatActive has not been registered by the CoreScripts") end
				if on == nil then return x.chat end
				x.chat = on; x.asked += 1
			end,
			list = function(on) if on ~= x.shown then x.asked += 1 end; x.shown = on end,
		}
		x.start = C.start
		function x.input(is) finger = is; changed() end
		function x.write(is) line.IsFocused = is; focused() end
		function x.old(is) box = is and {} or nil; if not is then released() end end -- the old chat: a box of letters like any other
		function x.soon(chat, shown, note) d.soon(function() return x.chat == chat and x.shown == shown end, note, 3) end
		return x
	end
	local TABLET = { 1180, 820 }
	local function fresh(size, touch) Screens.close(); finger = touch == true; walls.screen(size); task.wait(0.25); return corners() end

	t.test("on the street both stay, and while a window is open both are away", function()
		local x = fresh(TABLET)
		x.start(); task.wait(0.3); t.ok(x.chat and x.shown, "nothing is open")
		Screens.open("Settings"); x.soon(false, false, "a window is open")
		Screens.close(); x.soon(true, true, "both are back")
	end)
	t.test("from one window to the next nothing jumps, also when the winners come 1.2 seconds after the auction", function()
		local x = fresh(TABLET)
		x.start(); Screens.open("Settings"); x.soon(false, false)
		x.asked = 0
		Screens.open("Stock"); task.wait(0.05); Screens.open("Book"); task.wait(0.4)
		Screens.close(); task.wait(1.2); Screens.open("Settings"); task.wait(BACK + 0.4)
		t.equal(x.asked, 0); t.no(x.chat or x.shown)
		Screens.close(); task.wait(0.4); x.chat = true; Screens.open("Stock"); x.soon(false, false, "he has opened it between two windows: it goes away with the next one")
		Screens.close(); x.soon(true, true)
	end)
	t.test("what he has folded up himself stays like that, and what he opens in the middle stays open", function()
		local x = fresh(TABLET)
		x.start(); task.wait(0.3); x.chat = false
		Screens.open("Settings"); task.wait(0.3); Screens.close(); x.soon(false, true, "he had closed it before")
		Screens.open("Settings"); task.wait(0.3); x.chat = true -- he wants to write
		Screens.open("Stock"); task.wait(0.3); t.ok(x.chat, "nobody closes it while he writes")
		Screens.close(); x.soon(true, true)
	end)
	t.test("he writes, and a window opens by itself: nobody takes his line away in the middle of a word", function()
		local x = fresh(TABLET)
		x.start(); task.wait(0.3); x.write(true)
		Screens.open("Settings"); task.wait(0.4); t.ok(x.chat, "the auction begins"); t.no(x.shown, "the list goes")
		Screens.open("Stock"); task.wait(0.3); t.ok(x.chat, "he still writes")
		x.write(false); x.soon(false, false, "he is done, now it folds up")
		Screens.close(); x.soon(true, true, "it comes back")
		x.write(true); Screens.open("Settings"); task.wait(0.3); Screens.close(); task.wait(0.2); x.write(false); task.wait(BACK + 0.4); t.ok(x.chat and x.shown, "the window is gone before he is done")
		x.old(true); Screens.open("Settings"); task.wait(0.4); t.ok(x.chat, "the old chat"); x.old(false); d.soon(function() return not x.chat end, "the old chat: he is done"); Screens.close(); x.soon(true, true, "the old chat comes back")
	end)
	t.test("somebody who may not chat: the list still goes and comes", function()
		local x = fresh(TABLET)
		x.silent = true
		x.start(); Screens.open("Settings"); d.soon(function() return not x.shown end); Screens.close(); d.soon(function() return x.shown end, "it comes back", 3)
	end)
	t.test("on a tablet the list is always away and the chat begins folded up", function()
		local x = fresh(TABLET, true)
		x.silent = true
		x.start(); task.wait(0.3); t.ok(x.chat, "Roblox does not listen yet")
		x.silent = false; x.soon(false, false, "now it does")
		Screens.open("Settings"); task.wait(0.3); Screens.close(); task.wait(BACK + 0.4); t.no(x.chat or x.shown, "a window was open")
		x.chat = true; Screens.open("Settings"); x.soon(false, false); Screens.close(); x.soon(true, false, "he has opened the chat himself")
		x = fresh(TABLET, true)
		Screens.open("Settings"); x.silent = true; x.start(); task.wait(0.3); x.silent = false
		d.soon(function() return not x.chat end, "a window of ours is open right at the start", 3); Screens.close(); task.wait(BACK + 0.4); t.no(x.chat, "afterwards it stays folded up too")
	end)
	t.test("a tablet loses its keyboard: our big buttons move up to where the chat is, so it folds up. Once, then it is his own wish", function()
		local x = fresh(TABLET)
		x.start(); task.wait(0.3); t.ok(x.chat and x.shown, "with the keyboard both stay")
		x.input(true); x.soon(false, false)
		x.chat = true; x.input(false); task.wait(0.2); x.input(true); task.wait(1.4); t.ok(x.chat, "he has opened it himself")
		x = fresh(TABLET)
		x.start(); task.wait(0.3); x.write(true); x.input(true); task.wait(1.4); t.ok(x.chat, "he writes")
		x.write(false); d.soon(function() return not x.chat end, "he is done", 3)
	end)
	t.test("a phone keeps its list and its chat as Roblox has made them, also when its screen has another size at the very start", function()
		local x = fresh(TABLET, true)
		x.silent = true; x.start(); task.wait(0.25); x.silent = false; t.no(x.shown); t.equal(x.window, { WidthScale = 0.75, HeightScale = 0.75 })
		walls.screen(Walls.PHONE); task.wait(1.4)
		t.ok(x.shown, "the list is his"); t.ok(x.chat, "nobody folds the chat up"); t.equal(x.window, { WidthScale = 1, HeightScale = 1 }, "a small screen has a small chat already")
		Screens.open("Settings"); x.soon(false, false); Screens.close(); x.soon(true, true)
		x = fresh(Walls.PHONE, true)
		x.start(); task.wait(0.25); walls.screen(TABLET); x.soon(false, false, "a tablet that has begun small")
	end)
	Screens.close()
end
