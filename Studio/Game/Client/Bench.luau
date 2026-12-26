--[[
	REAL OR FAKE - looking closely: the item floats in the middle, the Guidebook lies on the left, the three tools with their card are at the top right.
	The counter, the stalls, the auction, your own items and the Fake of the Day are all built from this.

	local bench = Bench.new(root, side, {        side = the right column (Frame), the tools take its upper 200 units
		wrong = fn(what) or nil,             the WRONG! buttons on the Guidebook rows and on the tool card. nothing = no such buttons
		test = fn(tool) -> ok,               the player wants to use this tool, ask the server
		has = fn(tool) -> bool or nil,       may he? nothing = only tools that he owns
		missing = fn(tool) or nil,           he may not: say why
	})
	bench:open({ key, id, model, at = CFrame or nil, room = 40, top = 90 })             a new item. nothing happens when the key is the same as before. room, top = more space on the right, above
	                                                                 without a model: only the Guidebook, so the player can read already. Call it again as soon as Inspector.ready(model)
	bench:room("bell", 92 or nil)                                    I need so much space below the item. Several can ask for it, the largest counts (bench.low, only to read). nil = not any more
	bench.top = 90                                                   the space above can change at any time
	bench.asked[what]                                                so often he has tapped this line of the Guidebook, nil = never. Everything begins anew with a new item
	bench:idle() -> seconds                                          so long he has not tapped a line and has not turned the item, or since it lies here
	bench:turned() -> bool                                           has he turned it himself?
	bench:set({ found, tried, tests, book, flaws, off, only })       what is known now. only = { "count" }: no other WRONG! buttons (tutorial)
	bench:tool("scale" or nil)                                       shows the card of this tool, nil puts it away
	bench:tools(bool)                                                shows or hides the tools
	bench:ring(what)                                                 a red ring around this mistake
	bench:close()
	bench.look (Inspector), bench.guide (Guide), bench.buttons[tool], bench.shown
	Bench.LEFT, Bench.RIGHT        how much room the two sides take. Like every number here in the units of a small layer (Ui.layer): Ui.size / Ui.small is the whole screen
	Bench.slam(root, "FAKE", bench, { sound = "slam", done = fn })    my big stamp comes down in the middle, with the look and the effect that I wear (State.me.extra.look)   -> CanvasGroup
	                                   who wears no bought stamp has a frame in the color of his Eye Rank (Config.RANKS)
	                                   sound: nothing = "stamp"       done: it has hit the table. It never comes when the stamp was taken away before
]]
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Catalog, Config, Rules = require(Game:WaitForChild("Catalog")), require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Spots, Marks = require(Game:WaitForChild("Spots")), require(Game:WaitForChild("Marks"))
local Ui, State, Guide, Inspector, Fx = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Guide), require(script.Parent.Inspector), require(script.Parent.Fx)
local Bench = { LEFT = 342, RIGHT = 232 }
local TOP, LOW = 110, 8 -- the speech bubble and the hearts. Nothing below
Bench.__index = Bench
local TOOLS = {} -- scale -> its data
for _, q in Config.TOOLS do TOOLS[q.id] = q end
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }

function Bench.new(root, side, o)
	local self = setmetatable({ root = root, o = o, state = {}, buttons = {}, z = 2, low = LOW, rooms = {}, asked = {}, busy = os.clock() }, Bench)
	self.glass = Ui.make("TextButton", root, { Name = "Glass", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), AutoButtonColor = false, ZIndex = 0, Selectable = false })
	self.guide = Guide.new(root, { at = { 12, 12 }, box = UDim2.new(0, Bench.LEFT - 12, 1, -24), wrong = o.wrong, look = function(what)
		self.asked[what], self.busy = (self.asked[what] or 0) + 1, os.clock()
		self:show(what)
	end, z = 2 })
	local function below() -- the buttons of Roblox lie in the top left corner
		local top = Ui.top(true)
		self.guide.gui.Position, self.guide.gui.Size = UDim2.new(0, 12, 0, top), UDim2.new(0, Bench.LEFT - 12, 0, math.min(Ui.size.Y / Ui.small - top - 12, 540))
	end
	below()
	local stop = Ui.resized(below)
	root.Destroying:Once(stop)

	local bar = Ui.box(side, { name = "Tools", box = UDim2.new(1, 0, 0, 68) })
	self.bar = bar
	for i, q in Config.TOOLS do
		self.buttons[q.id] = Ui.button(bar, { name = q.id, icon = q.id, isize = 52, color = "purple", at = UDim2.new((i - 1) / 3, 0, 0, 0), box = UDim2.new(1 / 3, -6, 1, 0), key = KEYS[i], click = function() self:use(q.id) end })
	end
	local card = Ui.paper(side, { name = "Test", at = { 0, 76 }, box = UDim2.new(1, 0, 0, 124), hide = true })
	self.card = card
	self.title = Ui.text(card, { text = "", size = 20, color = "brown", ink = false, at = { 8, 2 }, box = UDim2.new(1, -16, 0, 22), fit = true })
	self.value = Ui.text(card, { text = "", size = 27, color = "ink", ink = false, at = { 8, 22 }, box = UDim2.new(1, -16, 0, 28), fit = true })
	self.should = Ui.text(card, { text = "", size = 20, color = "ink", ink = false, at = { 8, 47 }, box = UDim2.new(1, -16, 0, 23), fit = true })
	if o.wrong then
		self.wrong = Ui.button(card, { text = "WRONG!", color = "orange", size = 22, at = UDim2.new(0, 8, 1, -6), pin = { 0, 1 }, box = UDim2.new(1, -16, 0, 42), click = function() if self.shown then o.wrong(TOOLS[self.shown].finds) end end })
	else card.Size = UDim2.new(1, 0, 0, 78) end
	return self
end

---------------------------------------------------------------- the item
local function spot(self, what) -- where on the item. In studs of the model that floats there
	if what == "count" and self.state and self.state.book then what = "eyes" end -- the first robot of the tutorial: not its rivets, its eyes
	local s = self.look and Spots.get(self.id, what)
	if not s then return nil end
	local unit = self.look.model:GetAttribute("Unit") or 1
	return s.point * unit, s.normal, (s.lift or 0) * unit, s
end
function Bench:show(what) -- he has tapped this line of the Guidebook: turns the place to him
	if not self.look then return end
	local point, normal, _, s = spot(self, what)
	if point then self.look:spot(point, normal, s.zoom) return end
	local found, flaws = self.state.found, self.state.flaws
	self.look:home(what == "worn" and not (found and found.worn or flaws and flaws.worn)) -- scratches and dirt have no place of their own. As long as he has found none it turns once around, and he can look for them
end
function Bench:ring(what)
	local point, normal, lift, s = spot(self, what)
	if point then self.look:sign("ring_" .. what, point, normal, { color = "fake", size = s.size, lift = lift }) end
end
local function rings(self) -- round every mistake that is known. Hidden ones only when he found them himself: at the end nobody understands a ring where nothing can be seen
	for what in self.state.found or {} do self:ring(what) end
	for _, what in Config.SEEN do if self.state.flaws and self.state.flaws[what] then self:ring(what) end end
end
local function glow(self, test) -- what the UV lamp shows
	if not self.look then return end
	self.look:dark(test ~= nil)
	if not test or not test.mark then self.look:sign("uv") return end
	local point, normal, lift = spot(self, test.at == Catalog.items[self.id].uv.at and "uv" or "uvwrong")
	if not point then return end
	self.look:sign("uv", point, normal, { grid = Marks[test.mark], color = "white", lift = lift, glow = true })
	self.look:spot(point, normal, 1.7)
end

function Bench:open(o)
	if o.key == self.key and (self.look or not o.model) then return end
	if o.key ~= self.key then
		self.key, self.id, self.state, self.asked = o.key, o.id, {}, {}
		self:tool(nil)
		if self.look then self.look:close(); self.look = nil end
		self.guide:set(o.id, { found = {}, tried = {}, off = true })
	end
	if not o.model then return end
	local room = o.room or 0
	self.top, self.busy = o.top or TOP, os.clock()
	self.look = Inspector.open({ model = o.model, at = o.at, deep = o.deep, glass = self.glass, up = 0.26, color = o.color, free = function()
		local all = Ui.size / Ui.small
		return (Bench.LEFT + 8) / all.X, self.top / all.Y, (all.X - Bench.RIGHT - 6 - room) / all.X, 1 - self.low / all.Y
	end })
	rings(self)
	if self.shown then self:tool(self.shown) end
end
function Bench:room(name, height)
	self.rooms[name], self.low = height, LOW
	for _, h in self.rooms do self.low = math.max(self.low, h) end
end
function Bench:idle() return os.clock() - math.max(self.busy, self.look and self.look.moved or 0) end
function Bench:turned() return self.look ~= nil and self.look.moved ~= nil and self.look.moved ~= false end
function Bench:close()
	self:tool(nil)
	if self.look then self.look:close() end
	self.look, self.key, self.want = nil, nil, nil
end

---------------------------------------------------------------- the tools
local function owned(tool) return (State.me.tools or {})[tool] == true end
function Bench:use(tool)
	local what = TOOLS[tool].finds
	if self.shown == tool then self:tool(nil) return end
	if self.state.tests and self.state.tests[what] ~= nil then self:tool(tool) return end -- known already
	if not (self.o.has or owned)(tool) then
		Ui.sound("no")
		if self.o.missing then self.o.missing(tool) else State.say("Buy the " .. TOOLS[tool].name .. " at the TOOLS stall!", "info", tool) end
		return
	end
	self.want = tool -- the answer comes with the next news from the server
	if self.o.test(tool) then
		Ui.sound(tool)
		if self.state.tests and self.state.tests[what] ~= nil then self:tool(tool) end
	else self.want = nil end
end
function Bench:tool(tool)
	self.shown, self.want = tool, nil
	for id, b in self.buttons do b:set({ color = id == tool and "pink" or (self.o.has or owned)(id) and "purple" or "gray" }) end
	if not tool then self.card.Visible = false; glow(self, nil) return end
	local item, what = Catalog.items[self.id], TOOLS[tool].finds
	local t = self.state.tests and self.state.tests[what]
	if t == nil then self.shown = nil return end
	self.value.AutoLocalize = what ~= "serial" or t == "" -- its letters are a clue: nobody may translate them
	if what == "weight" then self.head, self.value.Text, self.should.Text = "WEIGHT", t, "Book: " .. Rules.weight(item.weight[1])
	elseif what == "serial" then
		self.head, self.value.Text = "NUMBER", t == "" and "no number" or t
		self.should.Text = item.serial[1] == "" and "Book: has no number" or "Book: starts with " .. item.serial[1]
	else self.head, self.value.Text, self.should.Text = "UV LIGHT", t.mark and "It glows!" or "Nothing glows", "Book: " .. Rules.uv(item.uv) end
	glow(self, what == "uv" and t or nil)
	if not self.card.Visible then Ui.show(self.card, true) end
	self:paint()
end
function Bench:paint() -- colour of the card
	if not self.shown then return end
	local s, what = self.state, TOOLS[self.shown].finds
	local bad = s.found and s.found[what] ~= nil or s.flaws and s.flaws[what] ~= nil
	local good = s.tried and s.tried[what]
	self.card.BackgroundColor3 = bad and Ui.C.fake:Lerp(Ui.C.white, 0.72) or good and Ui.C.real:Lerp(Ui.C.white, 0.72) or Ui.C.paper
	self.title.Text = bad and "WRONG!" or good and "THIS IS RIGHT" or self.head
	if self.wrong then self.wrong.gui.Visible = not bad and not good and not s.off and (not s.only or table.find(s.only, what) ~= nil) end
end
function Bench:tools(on)
	self.bar.Visible = on
	if not on then self:tool(nil) end
end

function Bench:set(s)
	if not self.id then return end -- nothing lies here
	self.state = s
	self.guide:set(self.id, { found = s.found or {}, tried = s.tried or {}, book = s.book, flaws = s.flaws, off = s.off, only = s.only })
	rings(self)
	for id, b in self.buttons do b:set({ color = self.shown == id and "pink" or (self.o.has or owned)(id) and "purple" or "gray" }) end
	if self.want and s.tests and s.tests[TOOLS[self.want].finds] ~= nil then self:tool(self.want) else self:paint() end
end

---------------------------------------------------------------- the stamp comes down
Bench.SLAM = 0.16 -- seconds: so long the small stamp falls
function Bench.slam(root, word, bench, o)
	local look = State.me.extra and State.me.extra.look or {}
	local _, rank = Rules.rank(State.me.eye or 0)
	local at = UDim2.new(0.5, (Bench.LEFT - Bench.RIGHT) / 2, 0.56, 0)
	local s = Ui.stamp(root, word, { look = look.stamp, frame = rank.stamp, at = at, pin = { 0.5, 0.5 }, box = look.stamp == "kit" and { 330, 256 } or { 320, 128 }, z = 6 })
	local k = Ui.make("UIScale", s, { Name = "Move", Scale = Ui.calm() and 1.2 or 2.6 })
	s.GroupTransparency = 1
	Ui.tween(s, 0.1, { GroupTransparency = 0 })
	Ui.tween(k, Bench.SLAM, { Scale = 1 }, "Quad", "In").Completed:Once(function()
		if not s.Parent then return end
		Ui.sound(o and o.sound or "stamp")
		if bench and bench.look then bench.look:shake() end
		Ui.shake(s)
		if look.fx then Fx.screen(root, look.fx, at) end
		if o and o.done then o.done() end
	end)
	return s
end

return Bench
