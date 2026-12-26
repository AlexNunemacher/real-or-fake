--[[
	REAL OR FAKE - the Fake of the Day: one thing, the same for every player in the world, one guess a day. Built like LookScreen, from Bench.
	    guess       look at it as closely as you like, then REAL or FAKE
	    question    "You say FAKE. Sure?" Only YES counts, and it lies far away from the two big buttons: a slip of the thumb must not use up the only guess of the day
	    result      the stamp falls, red shows what is wrong, what it brought, how many were fooled, when the next one comes. Who has guessed already comes straight here
	THE CARD    lies under the thing on the last page. Every guess is a stamp on it: golden with an eye when he was right, brown when not. Never green or red, that is the answer,
	            and no stars, those are his good name. Today's stamp falls into its place after the big one. Seven of them: a golden eye for the sign of his shop (World), and some throws.
	            Nobody has to come every day, the card waits for him.
	At midnight (UTC) a new one comes, also while somebody is looking. A result stays until it has been read, then the button brings the new one.

	Screens.open("Daily")         shows State.daily
	DailyScreen.start(player)     gives the camera back when his character dies. player: only tests bring their own
	DailyScreen.parts             guide, real, fake, yes, again, back, done: for tests
	DailyScreen.drawer            only for previews and tests: a folder with the models. In the game they lie in PlayerGui.Looks
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Config, Rules = require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local Bench, Inspector, Toasts, Line = require(script.Parent.Bench), require(script.Parent.Inspector), require(script.Parent.Toasts), require(script.Parent.Line)
local Daily = { name = "Daily", mode = true, parts = {} }
local parts = Daily.parts
local LEFT, RIGHT = Bench.LEFT, Bench.RIGHT
local DAY = 86400 -- seconds
local ASK, CARD, EVERY = 156, 92, 38 -- how high the question is, the card with the stamps, the word about it. The item moves up and makes room for them
local DAYS = Config.DAILY.days -- so many stamps make a card full
local EARLY = 0.3 -- the press that brought this page must not press a button in it too
local PATIENCE = 40 -- seconds: whoever still sees nothing after that gets his camera back
local TELL, STAY = 0.55, 2.2 -- first the stamp falls alone, then the result can be read. After STAY the stamp goes, so the red rings can be seen
local FALL = 0.9 -- seconds after the big stamp: today's small one falls onto the card
local gui = { places = {} }
local bench
local now -- what lies here: { day, id, key = its name in the drawer, pick = "real" or "fake" while he is asked, over = the result, told = it can be read }
local since = 0 -- when this page came
local voting = false -- my guess is on its way. It stays when the screen closes: there is only one
local render, begin

local function early() return os.clock() - since < EARLY end
local function leave() Screens.close("Daily") end
local function later(why) -- a reason for the player: sentences and "offline" have been shown by State.ask already
	if type(why) == "string" and (why == "offline" or string.find(why, " ")) then return end
	State.say("It is not ready yet. Try again in a moment!", "info", "clock")
end

---------------------------------------------------------------- the result
local function known(d) -- the result as the server told it before: for somebody who comes back, or when only the answer got lost
	return { right = d.right, truth = d.truth, flaws = d.flaws, coins = d.right and Config.DAILY.right or Config.DAILY.wrong, eye = d.right and Config.EYE.daily or 0, fooled = d.fooled, card = d.card }
end
local function marks(o) -- red rows and rings for what is wrong, green rows for the rest. A wrong weight or mark would need a tool, nobody could see it here
	local all, bad, good, first = o.flaws or {}, {}, { worn = true }, nil
	for _, what in Config.SEEN do
		if all[what] then bad[what] = all[what]; first = first or what else good[what] = true end
	end
	return { flaws = bad, tried = good, off = true }, first
end
local function stamp(word) -- comes down and goes again
	if gui.stamp then gui.stamp:Destroy(); gui.stamp = nil end
	if not word then return end
	local s, mine = Bench.slam(gui.root, word, bench), now
	gui.stamp = s
	task.delay(STAY, function()
		if gui.stamp ~= s then return end
		Ui.show(s, false)
		if now == mine and bench.look and not bench.look.moved then bench:show((select(2, marks(now.over)))) end -- turns the first mistake to him
	end)
end
local function gain(icon, text)
	local f = Ui.plate(gui.gains, { color = "real", round = 9, ink = 2.5, studs = 0.4, stud = 14, box = { 40 + #text * 14, 36 } })
	Ui.icon(f, icon, { at = { 2, 2 }, box = { 31, 31 }, z = 3 })
	return Ui.text(f, { text = text, size = 21, at = { 33, 0 }, box = UDim2.new(1, -37, 1, 0), z = 3 })
end
local function receipt(o)
	if gui.mark then gui.mark:Destroy() end
	gui.mark = Ui.stamp(gui.receipt, o.truth == "fake" and "FAKE" or "REAL", { at = UDim2.new(0.5, 0, 0, 8), pin = { 0.5, 0 }, box = { 160, 66 }, size = 44, turn = -5, z = 2 })
	gui.title.Text = o.right and "YOU WERE RIGHT!" or "WRONG THIS TIME"
	Ui.clear(gui.gains)
	gui.coins = gain("coin", "+" .. Rules.money(o.coins))
	if o.eye > 0 then gain("eye", "+" .. o.eye) end
end
local function many(o) return o.card and math.min(#o.card.marks, DAYS) or 0 end -- so many stamps are on his card
local function mark(i, right) -- one of them
	Ui.clear(gui.places[i])
	local f = Ui.plate(gui.places[i], { name = right and "Right" or "Wrong", color = right and "gold" or "brown", studs = 0.5, stud = 16, round = 25 })
	Ui.icon(f, right and "eye" or "sweat", { at = UDim2.fromScale(0.5, 0.5), pin = { 0.5, 0.5 }, box = { 38, 38 }, z = 2 })
	gui.days.Text = i .. " OF " .. DAYS
	return f
end
local function card(o, n) -- the first n of them, and what waits at the end
	for i, place in gui.places do Ui.clear(place) end
	gui.days.Text = "0 OF " .. DAYS
	for i = 1, n do mark(i, o.card.marks[i]) end
	if n < DAYS then Ui.icon(gui.places[DAYS], "gift", { at = UDim2.fromScale(0.5, 0.5), pin = { 0.5, 0.5 }, box = { 46, 46 } }) end
end
local function full() -- he hears of it also when he has left already. A new Eye Rank from the same guess goes first
	if not Line.turn("rank", { life = 30 }) then return end
	Toasts.big({ title = "CARD FULL!", text = "A golden eye for your shop sign!\nAnd " .. Config.DAILY.throws .. " free throws!", icon = "eye" })
end
local function finish(o, fresh) -- fresh: he has guessed right now, so it is a little show
	now.pick, now.over, now.told = nil, o, not fresh
	receipt(o)
	card(o, fresh and math.max(many(o) - 1, 0) or many(o))
	if fresh then
		local mine = now
		task.delay(Bench.SLAM + FALL, function()
			if now ~= mine or many(o) == 0 then return end
			Ui.pop(mark(many(o), o.card.marks[many(o)]), 2.2)
			Ui.sound("stamp", { speed = 1.25, volume = 0.6, shake = false })
		end)
		if bench.look then bench.look.moved = false; bench.look:home() end
		stamp(o.truth == "fake" and "FAKE" or "REAL")
		task.delay(TELL, function()
			if now ~= mine then return end
			now.told = true
			render()
			Ui.sound(o.right and "win" or "bad")
			Ui.count(gui.coins, 0, o.coins, function(n) return "+" .. Rules.money(n) end)
			task.delay(0.35, function() if now == mine then Ui.sound("coins") end end)
		end)
	end
	render()
end

---------------------------------------------------------------- what the player wants
local function pick(what)
	if early() or voting or now.pick == what then return end
	now.pick = what
	render()
end
local function bring() -- asks for a copy of the thing and waits until all of it is here
	local mine = now
	local ok, answer = State.ask("daily")
	if now ~= mine or State.daily.day ~= mine.day then return end
	local key = ok and type(answer) == "table" and answer.key or nil
	mine.key = key
	local till = os.clock() + PATIENCE
	while key and mine.key == key and now == mine and os.clock() < till do
		local my = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
		local drawer = my and my:FindFirstChild("Looks") or Daily.drawer
		local model = drawer and drawer:FindFirstChild(key)
		if model and Inspector.ready(model) and mine.key == key and now == mine then
			bench:open({ key = mine.day, id = mine.id, model = model, color = "purple", top = 88 })
			if mine.over and not gui.stamp then stamp(mine.over.truth == "fake" and "FAKE" or "REAL") end
			render()
			return
		end
		task.wait(0.1)
	end
	if now ~= mine or mine.key ~= key or mine.over then return end -- a result can be read without the thing
	later(answer)
	leave()
end
local function vote()
	if voting or not now.pick or early() then return end
	local mine = now
	voting = true
	render()
	Toasts.hush(8) -- a new Eye Rank comes before the answer. It would tell him that he was right
	local ok, answer = State.ask("vote", { fake = mine.pick == "fake" })
	voting = false
	local d = State.daily
	local o = ok and answer or d.done and d.day == mine.day and known(d) -- the server has counted it, only the answer got lost
	if o and many(o) == DAYS then task.spawn(full) end
	Toasts.hush(now and o and TELL + 1.5 or 0)
	if not now then return end -- he has left. When he comes back State.daily knows the result
	if now.day ~= mine.day or now.over then render() -- he has come back, and he sees the new one or his result already
	elseif o then
		finish(o, true)
		if not bench.look then task.spawn(bring) end
	elseif d.day ~= now.day then begin() -- midnight was faster
	else
		later(answer)
		now.pick = nil
		render()
	end
end

---------------------------------------------------------------- building
local function button(page, name, o)
	o.name = name
	parts[name] = Ui.button(page, o)
	return parts[name]
end

function Daily.build(root)
	gui.root = root
	local mid = Ui.box(root, { name = "Middle", at = { LEFT, 0 }, box = UDim2.new(1, -LEFT - RIGHT, 1, 0), z = 3 })
	gui.bubble = Ui.plate(mid, { name = "Bubble", color = "cream", studs = 0.1, round = 18, ink = 3.5, at = UDim2.new(0.5, 0, 0, 8), pin = { 0.5, 0 }, box = UDim2.new(1, -28, 0, 70) })
	gui.say = Ui.text(gui.bubble, { size = 25, color = "ink", ink = false, wrap = true, line = 0.95, at = { 14, 4 }, box = UDim2.new(1, -28, 1, -8), fit = true })
	local side = Ui.box(root, { name = "Side", at = UDim2.new(1, -12, 0, 12), pin = { 1, 0 }, box = UDim2.new(0, RIGHT - 14, 1, -24), z = 4 })
	bench = Bench.new(root, side, {})
	bench:tools(false) -- what is wrong here can always be seen
	parts.guide = bench.guide

	-- page 1: my guess
	local guess = Ui.box(side, { name = "Guess" })
	gui.guess = guess
	local head = Ui.plate(guess, { name = "Head", color = "purple", studs = 0.4, ink = 3.5, box = UDim2.new(1, 0, 0, 70) })
	Ui.icon(head, "eye", { at = UDim2.new(0, 4, 0.5, 0), pin = { 0, 0.5 }, box = { 62, 62 }, z = 2 })
	Ui.text(head, { text = "FAKE OF\nTHE DAY", size = 27, font = "sign", line = 0.92, at = { 68, 4 }, box = UDim2.new(1, -76, 1, -8), fit = true, z = 2 })
	local score = Ui.paper(guess, { name = "Score", at = { 0, 80 }, box = UDim2.new(1, 0, 0, 100) })
	gui.score = { -- how many were fooled: a big word and a small one
		Ui.text(score, { name = "Big", size = 42, color = "fake", ink = false, at = { 8, 4 }, box = UDim2.new(1, -16, 0, 44), fit = true, z = 2 }),
		Ui.text(score, { name = "Small", size = 21, color = "ink", ink = false, at = { 6, 48 }, box = UDim2.new(1, -12, 0, 46), fit = true, z = 2 }),
	}
	local function wait() if not voting then State.say("One moment! It is on its way.", "info", "clock") end end
	button(guess, "real", { text = "REAL", icon = "check", isize = 58, size = 44, color = "real", at = UDim2.new(0, 0, 1, -216), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 100), key = Enum.KeyCode.R, pad = Enum.KeyCode.ButtonX, click = function() pick("real") end, refused = wait })
	button(guess, "fake", { text = "FAKE", icon = "cross", isize = 58, size = 44, color = "fake", at = UDim2.new(0, 0, 1, -92), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 100), key = Enum.KeyCode.F, pad = Enum.KeyCode.ButtonY, click = function() pick("fake") end, refused = wait })
	button(guess, "back", { text = "BACK", size = 32, color = "blue", at = UDim2.fromScale(0, 1), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 66), key = Enum.KeyCode.X, pad = Enum.KeyCode.ButtonB, click = leave })

	gui.every = Ui.paper(mid, { name = "Every", at = UDim2.new(0.5, 0, 1, -12), pin = { 0.5, 1 }, box = { 340, EVERY }, hide = true })
	Ui.icon(gui.every, "stamp", { at = UDim2.new(0, 4, 0.5, 0), pin = { 0, 0.5 }, box = { 44, 44 }, z = 2 })
	Ui.text(gui.every, { text = "Every guess is a stamp!", color = "ink", ink = false, at = { 50, 0 }, box = UDim2.new(1, -56, 1, 0), z = 2 })

	-- page 2: sure?
	local ask = Ui.paper(mid, { name = "Ask", at = UDim2.new(0.5, 0, 1, -12), pin = { 0.5, 1 }, box = UDim2.new(1, -28, 0, ASK), z = 5, hide = true })
	Ui.make("UISizeConstraint", ask, { MaxSize = Vector2.new(470, ASK) })
	ask.Active = true -- a tap beside the buttons does not turn the item
	gui.ask = ask
	gui.asktext = Ui.text(ask, { size = 30, font = "sign", color = "ink", ink = false, rich = true, at = { 12, 8 }, box = UDim2.new(1, -24, 0, 44), fit = true, z = 2 })
	button(ask, "yes", { icon = "stamp", isize = 54, size = 28, wrap = true, at = UDim2.new(0, 12, 1, -12), pin = { 0, 1 }, box = UDim2.new(0.56, -17, 0, 86), z = 2, key = Enum.KeyCode.E, click = vote }) -- no A of the controller: that presses the button he has selected, and this one would go along with LOOK AGAIN
	button(ask, "again", { text = "LOOK AGAIN", size = 25, wrap = true, color = "blue", at = UDim2.new(1, -12, 1, -12), pin = { 1, 1 }, box = UDim2.new(0.44, -17, 0, 86), z = 2, key = Enum.KeyCode.X, pad = Enum.KeyCode.ButtonB, click = function()
		if voting then return end
		now.pick = nil
		render()
	end })

	-- page 3: the result
	local over = Ui.box(side, { name = "Over", at = UDim2.fromScale(0.5, 0.5), pin = { 0.5, 0.5 }, hide = true })
	gui.over = over
	gui.receipt = Ui.paper(over, { name = "Receipt", box = UDim2.new(1, 0, 0, 196) })
	gui.title = Ui.text(gui.receipt, { size = 28, font = "sign", color = "ink", ink = false, wrap = true, line = 0.92, at = { 10, 80 }, box = UDim2.new(1, -20, 0, 60), fit = true, z = 2 })
	gui.gains = Ui.box(gui.receipt, { name = "Gains", at = UDim2.new(0, 4, 1, -10), pin = { 0, 1 }, box = UDim2.new(1, -8, 0, 36), z = 2 })
	Ui.list(gui.gains, { side = "x", gap = 8 })
	local crowd = Ui.plate(over, { name = "Many", color = "navylight", studs = 0.3, at = { 0, 206 }, box = UDim2.new(1, 0, 0, 100) })
	gui.many = {
		Ui.text(crowd, { name = "Big", size = 42, color = "yellow", at = { 8, 4 }, box = UDim2.new(1, -16, 0, 44), fit = true, z = 2 }),
		Ui.text(crowd, { name = "Small", size = 21, at = { 6, 48 }, box = UDim2.new(1, -12, 0, 46), fit = true, z = 2 }),
	}
	local next_ = Ui.plate(over, { name = "Next", color = "navylight", studs = 0.3, at = { 0, 316 }, box = UDim2.new(1, 0, 0, 78) })
	Ui.icon(next_, "clock", { at = UDim2.new(0, 2, 0.5, 0), pin = { 0, 0.5 }, box = { 52, 52 }, z = 2 })
	gui.when = Ui.text(next_, { size = 21, color = "cream", at = { 54, 9 }, box = UDim2.new(1, -60, 0, 24), fit = true, z = 2 })
	gui.clocktext = Ui.text(next_, { size = 28, color = "yellow", at = { 54, 35 }, box = UDim2.new(1, -60, 0, 34), fit = true, z = 2 })
	button(over, "done", { text = "DONE", size = 36, color = "green", at = UDim2.fromScale(0, 1), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 84), key = Enum.KeyCode.E, pad = Enum.KeyCode.ButtonB, click = function()
		if early() then return end
		if State.daily.day ~= now.day then begin() else leave() end
	end })
	-- the card with the stamps, under the thing
	gui.card = Ui.paper(mid, { name = "Card", at = UDim2.new(0.5, 0, 1, -12), pin = { 0.5, 1 }, box = UDim2.new(1, -20, 0, CARD), hide = true })
	Ui.make("UISizeConstraint", gui.card, { MaxSize = Vector2.new(470, CARD) })
	gui.days = Ui.text(gui.card, { name = "Days", color = "ink", ink = false, at = { 8, 5 }, box = UDim2.new(1, -16, 0, 26), z = 2 })
	local row = Ui.box(gui.card, { name = "Row", at = { 7, 35 }, box = UDim2.new(1, -14, 0, 50), z = 2 })
	for i = 1, DAYS do
		local k = (i - 1) / (DAYS - 1)
		gui.places[i] = Ui.plate(row, { name = "Place" .. i, color = "paperdark", round = 25, ink = 2.5, shine = false, at = UDim2.fromScale(k, 0), pin = { k, 0 }, box = { 50, 50 } })
	end
	State.on("daily", function(d) -- another number, my result, or midnight
		if not now or voting then return end
		if d.day == now.day then
			if now.over then now.over.fooled = d.fooled elseif d.done then finish(known(d)) return end -- he has guessed, and the answer never came
			render()
		elseif now.over then render() -- the old result stays until he has read it
		else
			State.say("A new day, a new one! Look again.", "info", "clock")
			begin()
		end
	end)
end

---------------------------------------------------------------- show it
local function say(text, color)
	if gui.say.Text == text then return end
	gui.say.Text = text
	gui.bubble.BackgroundColor3 = Ui.color(color or "cream")
	Ui.pop(gui.bubble, 1.06)
end
local function people(labels, fooled) -- how many were fooled. Nobody knows it yet: then nothing stands there
	local big, small = Rules.fooled(fooled)
	labels[1].Parent.Visible = fooled ~= nil and fooled ~= false
	labels[1].Text, labels[2].Text = big, (string.gsub(small, " were", "\nwere"))
end
local function clock() -- when the next one comes
	if not now or not now.told then return end
	local new, left = State.daily.day ~= now.day, (now.day + 1) * DAY - State.now()
	gui.when.Text = new and "A NEW ONE" or "NEXT ONE IN"
	gui.clocktext.Text = new and "IS HERE!" or left <= 0 and "0:00" or left < 3600 and Rules.clock(left) or left // 3600 .. " h " .. left % 3600 // 60 .. " min"
	parts.done:set({ text = new and "NEW ONE!" or "DONE", color = new and "orange" or "green", glow = new })
end
function render()
	if Screens.now ~= "Daily" or not now then return end
	local over, here = now.over, bench.look ~= nil
	local page = over and (now.told and "over" or "stamp") or now.pick or "guess"
	if gui.page ~= page then
		gui.page, since = page, os.clock()
		bench:set(now.told and marks(over) or { off = true }) -- only here: every time it draws its rings anew
		gui.guess.Visible, gui.over.Visible = over == nil, false
		if page == "over" then Ui.show(gui.over, true) end
		if now.pick then
			local word = string.upper(now.pick)
			gui.asktext.Text = string.format('You say <font color="#%s">%s</font>. Sure?', Ui.shade(Ui.C[now.pick], -0.3):ToHex(), word)
			parts.yes:set({ text = "YES, " .. word .. "!", color = now.pick })
		end
		if now.pick and gui.ask.Visible then Ui.pop(gui.ask, 1.08) else Ui.show(gui.ask, now.pick ~= nil) end
		Ui.choose(page == "over" and parts.done or now.pick and parts.yes or not over and parts.real or nil)
	end
	local lies, every = now.told and over.card ~= nil, page == "guess" and State.daily.card ~= nil
	if lies ~= gui.card.Visible then Ui.show(gui.card, lies) end
	gui.every.Visible = every
	bench:room("ask", now.pick and ASK + 22 or nil); bench:room("card", lies and CARD + 20 or nil); bench:room("every", every and EVERY + 20 or nil)
	for _, what in { "real", "fake" } do parts[what]:set({ on = here and not voting, glow = now.pick == what }) end
	parts.yes:set({ on = not voting })
	parts.again.gui.Visible, parts.back.gui.Visible = not voting, now.pick == nil or voting -- the same key: only one of them can be there
	people(gui.score, State.daily.fooled)
	people(gui.many, over and over.fooled)
	clock()
	if voting and not over then say("Let me see ...", "yellow")
	elseif now.told and over.truth == "fake" then say("FAKE! Red shows what is wrong.", Ui.C.fake:Lerp(Ui.C.white, 0.72))
	elseif now.told then say("It is REAL! All is like in the book.", Ui.C.real:Lerp(Ui.C.white, 0.72))
	elseif over then return -- the stamp is falling
	elseif here then say("REAL or FAKE?\nOnly ONE guess a day!")
	else say("One moment!") end
end

---------------------------------------------------------------- open and close
function begin() -- the thing of today
	local d = State.daily
	if not d then later(); leave() return end
	now, gui.page = { day = d.day, id = d.id }, nil
	stamp(nil)
	bench:close()
	bench:open({ key = d.day, id = d.id }) -- the Guidebook is there at once
	if d.done then finish(known(d)) else render() end
	task.spawn(bring)
end
function Daily.open()
	if now then return end -- it is open already
	begin()
	if not now or gui.clock then return end
	local slow = 0
	gui.clock = RunService.Heartbeat:Connect(function()
		if os.clock() > slow then slow = os.clock() + 0.25; clock() end
	end)
end
function Daily.close()
	now, gui.page = nil, nil -- whatever is still on its way finds nobody here
	if gui.clock then gui.clock:Disconnect(); gui.clock = nil end
	stamp(nil)
	bench:close()
	for _, name in { "ask", "over", "card", "every" } do gui[name].Visible = false end
end

function Daily.start(player)
	player = player or Players.LocalPlayer
	local function body(character)
		leave()
		local human = character:WaitForChild("Humanoid", 10)
		if human then human.Died:Once(leave) end
	end
	player.CharacterAdded:Connect(body)
	player.CharacterRemoving:Connect(leave)
	if player.Character then task.spawn(body, player.Character) end
end

return Daily
