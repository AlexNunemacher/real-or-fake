--[[
	REAL OR FAKE - the two small shops in one window: TOOLS stay for ever, SNACKS work until the market day is over. One tap changes between the two.

	Screens.open("Tools", "tools")      Screens.open("Tools", "snacks")
	ToolsScreen.parts      tools, snacks: the two tabs      scale, book, lamp, cup, popcorn, icecream: the button that buys it. Not on the screen when I have it already
]]
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Config, Lines, Rules = require(Game:WaitForChild("Config")), require(Game:WaitForChild("Lines")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local Tools = { name = "Tools", mode = false, parts = {} }
local parts = Tools.parts
local TAB, GAP, BUY = 66, 8, 236 -- the two tabs at the top, the room between things, the width of a button that buys
local EARLY = 0.3 -- the press that opened this window must not press a button in it too
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }
local PAGES = {
	{ name = "tools", title = "TOOLS", who = Lines.keepers.Tools, icon = "scale", color = "blue", list = Config.TOOLS, key = Enum.KeyCode.Q, pad = Enum.KeyCode.ButtonL1,
		have = "YOU HAVE IT!", note = "A tool is yours for ever!", all = "You have every tool!", ask = function(id) return State.ask("tool", { id = id }) end },
	{ name = "snacks", title = "SNACKS", who = Lines.keepers.Snacks, icon = "popcorn", color = "pink", list = Config.SNACKS, key = Enum.KeyCode.E, pad = Enum.KeyCode.ButtonR1,
		have = "YOURS TODAY!", note = "A snack works until this market day ends!", all = "You had every snack today!", ask = function(id) return State.ask("snack", { id = id }) end },
}
local gui = { lists = {}, rows = {} }
local now, since = PAGES[1], 0 -- now = the page I see. since = when the window was opened
local LATER = "It helps from your 2nd auction on!"
local busy = {} -- [id] = true: I have pressed it, and the server has not answered yet. It stays when the window closes, or a second press would buy it twice
local render, choose

local function mine(p, id) -- do I have it? A snack: only today. What I ate on another server is gone already, so the number of the day is enough
	local all = State.me[p.name]
	if not all or all[id] ~= true then return false end
	return p.name == "tools" or State.day == nil or string.match(all.day or "", "%d+$") == tostring(State.day)
end
local function useless(q) return q.id == "popcorn" and (State.me.extra and State.me.extra.nights or 0) == 0 end -- in his first real auction there are no tools yet (AuctionScreen.simple), so one more test is worth nothing
local function buy(p, q)
	if busy[q.id] or os.clock() - since < EARLY then return end
	busy[q.id] = true
	render()
	local ok = p.ask(q.id)
	busy[q.id] = nil
	render()
	if not ok then return end
	Ui.sound("pay")
	Ui.pop(gui.rows[q.id].gui, 1.05)
	if Screens.now == "Tools" and now == p then choose() end -- the button he stood on is gone
end
function choose() -- where a controller starts: the first thing I can buy
	for _, q in now.list do if parts[q.id].on and parts[q.id].gui.Visible then Ui.choose(parts[q.id]) return end end
	Ui.choose(parts[now.name])
end
local function turn(p)
	if now == p or os.clock() - since < EARLY then return end
	now = p
	render()
	choose()
end

---------------------------------------------------------------- building
local function buildRow(list, p, i, q) -- picture, name, what it does for me, and the button
	local row = Ui.plate(list, { name = q.id, color = "navylight", studs = 0.3, at = UDim2.fromScale(0, (i - 1) / #p.list), box = UDim2.new(1, 0, 1 / #p.list, -GAP) })
	Ui.icon(row, q.id, { at = UDim2.new(0, 10, 0.5, 0), pin = { 0, 0.5 }, box = { 76, 76 }, z = 2 })
	local words = Ui.box(row, { name = "Words", at = UDim2.new(0, 98, 0.5, 0), pin = { 0, 0.5 }, box = UDim2.new(1, -98 - BUY - 22, 0, 80), z = 2 })
	Ui.text(words, { name = "Title", text = string.upper(q.name), size = 30, color = "yellow", align = "left", box = UDim2.new(1, 0, 0, 31) })
	local does = Ui.text(words, { name = "Does", text = q.text, size = 24, color = "cream", align = "left", wrap = true, at = { 0, 31 }, box = UDim2.new(1, 0, 0, 49) })
	local place = Ui.box(row, { name = "Place", at = UDim2.new(1, -8, 0.5, 0), pin = { 1, 0.5 }, box = UDim2.new(0, BUY, 1, -12), z = 2 })
	local b = Ui.button(place, { name = "Buy", box = UDim2.fromScale(1, 1), key = KEYS[i], click = function() buy(p, q) end,
		refused = function() if useless(q) then State.say(LATER, "info", "popcorn") elseif not busy[q.id] then State.say("Not enough coins!", "bad", "coin") end end })
	parts[q.id] = b
	local can = Ui.box(b.face, { name = "Can", z = 4 })
	Ui.icon(can, "coin", { at = UDim2.new(0, 14, 0.5, 0), pin = { 0, 0.5 }, box = { 52, 52 } })
	Ui.text(can, { name = "Price", text = Rules.money(q.price), size = 42, ink = 4, at = { 70, 0 }, box = UDim2.new(1, -78, 1, 0) })
	local cannot = Ui.box(b.face, { name = "Cannot", z = 4 }) -- the price, and how much I still need
	Ui.text(cannot, { name = "Price", text = Rules.money(q.price), size = 32, at = UDim2.new(0, 8, 0.5, 3), pin = { 0, 1 }, box = UDim2.new(1, -16, 0, 32) })
	local need = Ui.text(cannot, { name = "Need", size = 23, color = "yellow", at = UDim2.new(0, 6, 0.5, 4), box = UDim2.new(1, -12, 0, 24) })
	local have = Ui.plate(place, { name = "Have", color = "navydark", round = 12, ink = 3, shine = false })
	Ui.icon(have, "check", { at = UDim2.new(0, 8, 0.5, 0), pin = { 0, 0.5 }, box = { 48, 48 }, z = 2 })
	Ui.text(have, { text = p.have, size = 25, at = { 58, 0 }, box = UDim2.new(1, -64, 1, 0), z = 2 })
	gui.rows[q.id] = { gui = row, does = does, can = can, cannot = cannot, need = need, have = have }
end
function Tools.build(root)
	local panel = Ui.panel(root, { title = "TOOLS", icon = "scale", color = "blue", at = UDim2.new(0.5, 0, 0.5, 14), box = UDim2.new(1, -44, 1, -52), close = function() Screens.close("Tools") end })
	Ui.make("UISizeConstraint", panel.gui, { MaxSize = Vector2.new(980, 440) })
	gui.panel = panel
	for i, p in PAGES do
		parts[p.name] = Ui.button(panel.body, { name = p.title, text = p.title, icon = p.icon, isize = 56, size = 28, color = p.color, at = { (i - 1) * 240, 0 }, box = { 230, TAB }, key = p.key, pad = p.pad, click = function() turn(p) end })
		local list = Ui.box(panel.body, { name = p.name, at = { 0, TAB + GAP }, box = UDim2.new(1, 0, 1, -TAB) }) -- the last row has its gap below the window
		gui.lists[p.name] = list
		for n, q in p.list do buildRow(list, p, n, q) end
	end
	gui.note = Ui.text(panel.body, { name = "Note", size = 25, wrap = true, at = { 484, 4 }, box = UDim2.new(1, -490, 0, TAB - 8) })
	for _, key in { "coins", "tools", "snacks", "phase", "extra" } do State.on(key, function() render() end) end -- phase: a new day has begun. extra: his first real auction is over
end

---------------------------------------------------------------- show it
function render()
	if Screens.now ~= "Tools" then return end
	local coins, all, first = State.me.coins or 0, true, nil
	gui.panel.title.Text = string.upper(now.who) .. "'S " .. now.title
	gui.panel.head.Icon.Image = Ui.ICONS[now.icon] or ""
	gui.panel.head.Face.BackgroundColor3, gui.panel.head.Lip.BackgroundColor3 = Ui.color(now.color), Ui.shade(Ui.color(now.color), -0.42)
	for _, p in PAGES do
		gui.lists[p.name].Visible = p == now
		parts[p.name]:set({ color = p == now and p.color or "navylight" })
	end
	for _, q in now.list do
		local row, b, has, enough = gui.rows[q.id], parts[q.id], mine(now, q.id), coins >= q.price
		local can = enough and not useless(q)
		row.does.Text = useless(q) and LATER or q.text
		b.gui.Visible, row.have.Visible = not has, has
		row.can.Visible, row.cannot.Visible = enough, not enough
		row.need.Text = enough and "" or "NEED " .. Rules.money(q.price - coins) .. " MORE"
		if not has then all = false; first = first or can and q.id end
		b:set({ on = can and not busy[q.id], glow = now.name == "tools" and first == q.id and next(busy) == nil }) -- a tool is always worth it, a snack is only for fun
	end
	gui.note.Text = all and now.all or now.note
	gui.note.TextColor3 = Ui.color(all and "yellow" or "white")
end

function Tools.open(which)
	since = os.clock()
	now = which == "snacks" and PAGES[2] or PAGES[1]
	render()
	choose()
end

return Tools
