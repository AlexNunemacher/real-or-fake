--[[
	REAL OR FAKE - TONIGHT'S WINNERS: the best eyes, the best bluff, the best bargain. They come one after another, like a small show.
	It opens by itself when the message `results` comes, but never over something else: it waits until no other screen is open, the last stamp has gone
	and a new Eye Rank has been celebrated. It closes with one tap, and by itself when the new market day begins. When the new day is faster it does not come at all.

	Screens.open("Results")      shows State.results = { eyes = { name, by, n }, bluff = { name, by, id, n }, bargain = { name, by, id, price, worth } }, by = UserId. Every part can be missing, also all of them
	ResultsScreen.start()        waits for the message
	ResultsScreen.parts          done, and the cards: eyes, bluff, bargain
	ResultsScreen.me             only for previews and tests: { UserId = 7 } = that is me
]]
local Players = game:GetService("Players")
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Config, Rules = require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local Results = { name = "Results", mode = false, parts = {} }
local parts = Results.parts
local CALM = 1.2 -- seconds: a little rest after the last item, before something new comes
local CHEER = 2.9 -- seconds: so long a new Eye Rank covers the middle of the screen
local LOOKS = 100 -- so often it looks if it may come now, 5 times a second. The new day begins after 15 seconds
local FIRST, NEXT = 0.35, 0.5 -- seconds until the first winner comes, and from one to the next
local EARLY = 0.6 -- it opens by itself. A tap that was meant for something else must not close it
local HEAD, NAME, FACT, BUTTON, GAP = 44, 48, 56, 76, 14 -- how high things are. The picture takes what is left
local CARDS = { -- which part, title, picture, colour, what stands there when nobody has won it
	{ "eyes", "BEST EYES", "eye", "teal", "Nobody was right.\nThat was hard!" },
	{ "bluff", "BEST BLUFF", "happy", "pink", "No bluff tonight.\nTry one tomorrow!" },
	{ "bargain", "BEST BARGAIN", "tag", "orange", "No bargain tonight.\nGood for sellers!" },
}
local gui, cards = {}, {}
local run, since = 0, 0 -- run counts how often it was opened or closed, so an old show stops. since = when it was opened

local function me(w) -- not by the name: two people can have the same one
	local my = Results.me or Players.LocalPlayer
	return my ~= nil and w.by == my.UserId
end
local function fact(what, w)
	if what == "eyes" then return w.n .. (w.n == 1 and " right call!" or " right calls!") end
	if what == "bluff" then return "fooled " .. w.n .. (w.n == 1 and " person!" or " people!") end
	return "worth " .. Rules.money(w.worth) .. "\npaid only " .. Rules.money(w.price)
end

---------------------------------------------------------------- building
local function card(i, q)
	local f = Ui.plate(gui.row, { name = q[1], color = "navylight", studs = 0.35, ink = 3.5, at = UDim2.new((2 * i - 1) / 6, (i - 2) * GAP / 3, 0.5, 0), pin = { 0.5, 0.5 }, box = UDim2.new(1 / 3, -GAP * 2 / 3, 1, 0), hide = true })
	local rays = Ui.make("ImageLabel", f, { Name = "Rays", BackgroundTransparency = 1, Image = Ui.PICTURES.rays, ImageColor3 = Ui.C.white, ImageTransparency = 0.35, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1) })
	Ui.round(rays, 14)
	local head = Ui.plate(f, { name = "Head", color = q[4], studs = 0.6, ink = 3.5, box = UDim2.new(1, 0, 0, HEAD), z = 3 })
	Ui.icon(head, q[3], { at = UDim2.new(0, 3, 0.5, 0), pin = { 0, 0.5 }, box = { 52, 52 }, z = 2 })
	Ui.text(head, { text = q[2], size = 27, at = { 58, 0 }, box = UDim2.new(1, -66, 1, 0), fit = true, z = 3 })
	local place = Ui.box(f, { name = "Place", at = UDim2.new(0.5, 0, 0, HEAD + 5), pin = { 0.5, 0 }, box = UDim2.new(1, 0, 1, -HEAD - NAME - FACT - 10), z = 2 })
	Ui.make("UIAspectRatioConstraint", place, {})
	local c = { gui = f, rays = rays, thumb = Ui.thumb(place, nil, { spin = true }) }
	c.icon = Ui.icon(place, q[3], { box = UDim2.fromScale(1, 1) })
	c.crown = Ui.icon(f, "crown", { name = "Crown", at = UDim2.new(1, -8, 0, HEAD + 4), pin = { 1, 0 }, box = { 66, 66 }, z = 4 })
	c.crown.Rotation = 14
	c.name = Ui.text(f, { name = "Who", color = "yellow", wrap = true, line = 0.9, at = UDim2.new(0, 8, 1, -FACT - 5), pin = { 0, 1 }, box = UDim2.new(1, -16, 0, NAME), z = 3 })
	c.fact = Ui.text(f, { name = "Fact", size = 24, wrap = true, at = UDim2.new(0, 8, 1, -5), pin = { 0, 1 }, box = UDim2.new(1, -16, 0, FACT), fit = true, z = 3 })
	cards[q[1]], parts[q[1]] = c, f
end

function Results.build(root)
	local panel = Ui.panel(root, { title = "TONIGHT'S WINNERS", icon = "trophy", color = "royal", at = UDim2.new(0.5, 0, 0.5, 14), box = UDim2.new(1, -44, 1, -52), close = function() Screens.close("Results") end })
	Ui.make("UISizeConstraint", panel.gui, { MaxSize = Vector2.new(980, 440) })
	gui.row = Ui.box(panel.body, { name = "Row", box = UDim2.new(1, 0, 1, -BUTTON - GAP) })
	for i, q in CARDS do card(i, q) end
	local none = Ui.box(panel.body, { name = "None", box = UDim2.new(1, 0, 1, -BUTTON - GAP), hide = true })
	gui.none = none
	Ui.icon(none, "trophy", { at = UDim2.fromScale(0.5, 0.33), pin = { 0.5, 0.5 }, box = { 170, 170 }, z = 2 })
	Ui.text(none, { text = "No winners tonight.\nTomorrow it can be YOU!", size = 36, font = "sign", ink = 5, at = UDim2.fromScale(0, 0.66), box = UDim2.fromScale(1, 0.34), fit = true, z = 2 })
	parts.done = Ui.button(panel.body, { name = "Done", text = "NICE!", size = 40, color = "green", at = UDim2.fromScale(0.5, 1), pin = { 0.5, 1 }, box = { 420, BUTTON }, key = Enum.KeyCode.E, click = function()
		if os.clock() - since > EARLY then Screens.close("Results") end
	end })
	local last
	State.on("phase", function(phase) -- the same phase can come twice: only a new day closes it
		if phase == "Shop" and last ~= "Shop" then Screens.close("Results") end
		last = phase
	end)
end

---------------------------------------------------------------- show it
local function fill(q, w) -- w = the winner or nil
	local c, mine = cards[q[1]], w ~= nil and me(w)
	c.win, c.mine = w ~= nil, mine
	c.gui.BackgroundColor3 = Ui.color(mine and "gold" or w and "navylight" or "gray")
	c.rays.Visible, c.crown.Visible = mine, mine
	c.thumb:set(w and w.id)
	c.icon.Visible = not w or not w.id
	c.icon.ImageTransparency = w and 0 or 0.45
	c.name.Text = mine and "YOU!" or w and w.name or ""
	c.name.TextColor3 = Ui.color(mine and "white" or "yellow")
	c.name.TextSize = mine and 46 or #c.name.Text < 10 and 28 or 24 -- 20 wide letters fit in two lines. With fit they would shrink to nothing: such a label never breaks a word
	c.fact.Text = w and fact(q[1], w) or q[5]
end
function Results.open()
	run += 1
	since = os.clock()
	local mine, r, any = run, State.results or {}, false
	for i, q in CARDS do
		local c = cards[q[1]]
		fill(q, r[q[1]])
		any = any or c.win
		c.gui.Visible = false
		task.delay(FIRST + (i - 1) * NEXT, function()
			if run ~= mine then return end
			Ui.show(c.gui, true)
			if gui.row.Visible then Ui.sound(c.mine and "win" or c.win and "pop" or "page") end
		end)
	end
	gui.row.Visible, gui.none.Visible = any, not any
	parts.done:set({ text = any and "NICE!" or "OK" })
	Ui.choose(parts.done)
end
function Results.close()
	run += 1
	for _, c in cards do c.thumb:set(nil) end
end

function Results.start()
	local cheer, newest = 0, nil -- cheer = until then the middle of the screen belongs to the new rank
	State.on("rank", function() -- at the auction it waits for the stamp first (Toasts)
		cheer = os.clock() + CHEER + (State.lotMe and State.lot and State.lot.stage == "reveal" and Config.LOT.FALL + Config.LOT.REST or 0)
	end)
	State.on("results", function(r)
		newest = r
		if not r then return end
		local calm = os.clock() + CALM
		for _ = 1, LOOKS do
			if newest ~= r or State.phase == "Shop" then return end -- too late, nobody wants to know it any more
			local lot = State.lot
			local over = lot == nil or lot.stage == "over" or lot.stage == "wait"
			if over and Screens.now == nil and os.clock() >= math.max(calm, cheer) then Screens.open("Results") return end
			task.wait(0.2)
		end
	end)
end

return Results
