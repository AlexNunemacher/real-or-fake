--[[
	REAL OR FAKE - look closely at one of my own items, with the Guidebook and my own tools. Built like the counter, from Bench.
	Here an item can also be claimed: "This is a Factory Error!" Once per item, the server knows the answer.

	Screens.open("Look", { uid = "k3f9x2ab71", back = "Stock" })      comes from ItemScreen and goes back there. back = what that window needs for its own way back
	LookScreen.parts      guide, tools, real, fake, claim, back: for the arrow of the tutorial
]]
local Players = game:GetService("Players")
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Config, Rules = require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens, Toasts = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens), require(script.Parent.Toasts)
local Bench, Inspector = require(script.Parent.Bench), require(script.Parent.Inspector)
local Look = { name = "Look", mode = true, parts = {} }
local parts = Look.parts
local LEFT, RIGHT = Bench.LEFT, Bench.RIGHT
local gui = {}
local bench
local uid, back, busy, choosing = nil, nil, nil, false -- choosing = he says it is a Factory Error and has to tap the mistake
local run = 0 -- counts how often the screen was opened. An answer from before means nothing any more
local fine = {} -- [uid] = { count = true }: the server has said that this is right
local render

---------------------------------------------------------------- what the player wants
local function leave()
	local args = { uid = uid, back = back }
	Screens.close("Look")
	if State.items[args.uid] then Screens.open("Item", args) end
end
local function ask(name, wish) -- wish = fn() -> ok, answer. The pressed button is gray until the answer is there. nil = too late, he has left
	if busy then return nil end
	local mine = run
	busy = name
	render()
	local ok, answer = wish()
	if run ~= mine then return nil end
	busy = nil
	return ok, answer
end
local function sticker(mark)
	local new = State.items[uid].sticker == mark and "" or mark -- the same one again takes it off
	if ask(mark, function() return State.ask("sticker", { uid = uid, mark = new }) end) then Ui.sound("page") end
	render()
end
local function test(tool)
	local ok, answer = ask("test", function() return State.ask("lookTest", { uid = uid, tool = tool }) end)
	if ok and type(answer) == "table" and State.items[uid] then State.items[uid] = answer end
	render()
	return ok
end

local function stamp(word) -- comes down and goes again, so the red rings can be seen
	if gui.stamp then gui.stamp:Destroy(); gui.stamp = nil end
	if not word then return end
	local s = Bench.slam(gui.root, word, bench)
	gui.stamp = s
	task.delay(2.6, function() if gui.stamp == s then Ui.show(s, false) end end)
end
local function claim(what)
	if not choosing then return end
	local ok, answer = ask("claim", function() return State.ask("claim", { uid = uid, what = what }) end)
	if ok == nil then return end
	choosing = false
	if ok then
		if bench.look then bench.look:home() end
		if answer == "odd" then
			local v = State.items[uid]
			Toasts.big({ title = "FACTORY ERROR!", text = "It is REAL and worth " .. Rules.money(v and Rules.price(v.id) * Config.ODD.times or 0) .. "!", icon = "spark", color = "gold" })
		elseif answer == "fake" then stamp("FAKE")
		else
			fine[uid] = { [what] = true }
			Ui.sound("bad")
			State.say("Nothing is wrong there.", "info", "check")
		end
	end
	render()
end

---------------------------------------------------------------- building
local function button(page, name, o)
	o.name = name
	parts[name] = Ui.button(page, o)
	return parts[name]
end

function Look.build(root)
	gui.root = root
	local mid = Ui.box(root, { name = "Middle", at = { LEFT, 0 }, box = UDim2.new(1, -LEFT - RIGHT, 1, 0), z = 3 })
	gui.bubble = Ui.plate(mid, { name = "Bubble", color = "cream", studs = 0.1, round = 18, ink = 3.5, at = UDim2.new(0.5, 0, 0, 12), pin = { 0.5, 0 }, box = UDim2.new(1, -28, 0, 70) })
	gui.say = Ui.text(gui.bubble, { size = 25, color = "ink", ink = false, wrap = true, line = 0.95, at = { 14, 4 }, box = UDim2.new(1, -28, 1, -8), fit = true })

	local side = Ui.box(root, { name = "Side", at = UDim2.new(1, -12, 0, 12), pin = { 1, 0 }, box = UDim2.new(0, RIGHT - 14, 1, -24), z = 4 })
	bench = Bench.new(root, side, { wrong = claim, test = test })
	bench.card.Size = UDim2.new(1, 0, 0, 78) -- no WRONG! button there: a Factory Error can always be seen
	Look.bench, parts.guide, parts.tools = bench, bench.guide, bench.buttons
	button(side, "real", { text = "REAL?", size = 25, at = UDim2.new(0, 0, 1, -182), pin = { 0, 1 }, box = UDim2.new(0.5, -4, 0, 66), click = function() sticker("REAL") end })
	button(side, "fake", { text = "FAKE?", size = 25, at = UDim2.new(1, 0, 1, -182), pin = { 1, 1 }, box = UDim2.new(0.5, -4, 0, 66), click = function() sticker("FAKE") end })
	button(side, "claim", { text = "", icon = "spark", isize = 48, size = 25, wrap = true, color = "gold", at = UDim2.new(0, 0, 1, -94), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 76), click = function()
		choosing = not choosing
		render()
	end })
	button(side, "back", { text = "BACK", size = 34, color = "blue", at = UDim2.fromScale(0, 1), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 82), key = Enum.KeyCode.X, pad = Enum.KeyCode.ButtonB, click = leave })
	State.on("items", function() render() end)
end

---------------------------------------------------------------- show it
local function say(text, color)
	if gui.say.Text == text then return end
	gui.say.Text = text
	gui.bubble.BackgroundColor3 = Ui.color(color or "cream")
	Ui.pop(gui.bubble, 1.06)
end
function render()
	if Screens.now ~= "Look" then return end
	local v = State.items[uid]
	if not v then Screens.close("Look") return end -- sold
	if v.state ~= nil or v.claimed or v.at == "auction" then choosing = false end
	local tap = choosing and not busy
	bench:set({ tests = v.tests, flaws = v.flaws, tried = fine[uid], off = not tap, only = Config.SEEN })
	if tap ~= gui.tap then gui.tap = tap; for _, what in Config.SEEN do bench.guide.rows[what].button:set({ glow = tap }) end end
	-- my note is only a guess: nobody needs it any more when the truth is known
	for name, mark in { real = "REAL", fake = "FAKE" } do
		parts[name].gui.Visible = v.state == nil
		parts[name]:set({ color = v.sticker == mark and name or "navylight", on = busy ~= mark })
	end
	parts.claim.gui.Visible = v.state == nil and not v.claimed and v.at ~= "auction"
	parts.claim:set({ text = choosing and "NO, STOP" or "FACTORY ERROR?", color = choosing and "gray" or "gold", on = busy ~= "claim" })
	if not bench.look then say("One moment!")
	elseif busy == "claim" then say("Let me see ...", "yellow")
	elseif choosing then say("Real, but with ONE mistake? Tap it! You have one try.", "yellow")
	elseif v.state == "odd" then say("FACTORY ERROR! It is worth " .. Rules.money(v.worth) .. "!", "yellow")
	elseif v.state == "fake" then say("FAKE! Red shows what is wrong.", Ui.C.fake:Lerp(Ui.C.white, 0.72))
	elseif v.state == "real" then say("It is REAL. That is proven!", Ui.C.real:Lerp(Ui.C.white, 0.72))
	else say("Is it like in the Guidebook?") end
end

---------------------------------------------------------------- open and close
local function bring(key) -- the model from the server. It can take a moment until all of it is here
	local mine = run
	while run == mine do
		local my = Players.LocalPlayer and Players.LocalPlayer.PlayerGui
		local drawer = my and my:FindFirstChild("Looks") or Look.drawer
		local model = drawer and drawer:FindFirstChild(key)
		if model and Inspector.ready(model) and run == mine then
			bench:open({ key = uid, id = State.items[uid].id, model = model, color = "teal" })
			render()
			return
		end
		task.wait(0.1)
	end
end
function Look.open(args)
	run += 1
	local mine = run
	uid, back, busy, choosing = args.uid, args.back, nil, false
	local v = State.items[uid]
	if not v then Screens.close("Look") return end
	stamp(nil)
	bench:open({ key = uid, id = v.id }) -- the Guidebook is there at once
	render()
	Ui.choose(parts.back)
	local ok, answer = State.ask("look", { uid = uid })
	if run ~= mine then return end
	if not ok then leave() return end
	if State.items[uid] then State.items[uid] = answer.item end
	render()
	bring(answer.key)
end
function Look.close()
	run += 1
	State.tell("lookDone")
	stamp(nil)
	bench:close()
	uid, back, busy, choosing = nil, nil, nil, false
end

return Look
