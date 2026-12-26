--[[
	REAL OR FAKE - one page of the Guidebook: how the REAL item looks. Used at the counter, at the stalls, for your own items and at the auction.

	local guide = Guide.new(parent, { at =, box =, wrong = fn(what) or nil, look = fn(what) or nil })
	    wrong   every row gets a WRONG! button, what = "count", "color", "label", "seams", "worn"
	    look    somebody tapped a row: show him this place on the item
	guide:set(id, { found = { count = "Only 5 rivets" }, tried = { color = true }, book = { count = "2 eyes" }, flaws = {...} or nil, off = true })
	    found   red rows, with what is wrong         tried   green rows, that was fine         off   no more buttons         only = { "count" }   only these rows have a button
	guide:row("count") -> the row (Frame), for the arrow of the tutorial        guide:glow("count" or nil)
	guide.gui
]]
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Catalog, Rules = require(Game:WaitForChild("Catalog")), require(Game:WaitForChild("Rules"))
local Ui = require(script.Parent.Ui)
local Guide = {}
Guide.__index = Guide
local ROWS = { { "count", "COUNT" }, { "color", "COLOR" }, { "label", "NAME" }, { "seams", "DETAIL" }, { "worn", "LIKE NEW?", "IT IS LIKE NEW" } } -- the last one is a question, so it has its own words when all is fine there
local HEAD, GAP = 84, 5

function Guide.new(parent, o)
	local self = setmetatable({ rows = {}, o = o, state = {} }, Guide)
	local gui = Ui.paper(parent, { at = o.at, box = o.box, pin = o.pin, name = "Guide", z = o.z })
	self.gui = gui
	gui.Active = true
	self.name = Ui.text(gui, { text = "", size = 31, color = "ink", ink = false, align = "left", at = { 16, 6 }, box = UDim2.new(1, -32, 0, 40), font = "sign", fit = true })
	self.tag = nil
	self.price = Ui.text(gui, { text = "", size = 25, color = "ink", ink = false, align = "right", at = UDim2.new(0, 150, 0, 46), box = UDim2.new(1, -166, 0, 30), fit = true })
	for i, q in ROWS do
		local what = q[1]
		local row = Ui.plate(gui, { color = "cream", round = 10, ink = 2, inkcolor = "paperdark", studs = 0.12, stud = 16, shine = false, name = what,
			at = UDim2.new(0, 9, (i - 1) / #ROWS, HEAD - (i - 1) * (HEAD + 4) / #ROWS), box = UDim2.new(1, -18, 1 / #ROWS, -(HEAD + 4) / #ROWS - GAP) })
		local line = row:FindFirstChildOfClass("UIStroke")
		local tap = Ui.make("TextButton", row, { Name = "Tap", Text = "", BackgroundTransparency = 1, Size = o.wrong and UDim2.new(1, -110, 1, 0) or UDim2.fromScale(1, 1), AutoButtonColor = false })
		if o.look then Ui.icon(tap, "glass", { at = { 8, 1 }, box = { 26, 26 }, name = "Look" }) end -- says: tap here, I show you the place
		local title = Ui.text(tap, { text = q[2], size = 19, color = "brown", ink = false, align = "left", at = { o.look and 38 or 12, 3 }, box = UDim2.new(1, o.look and -44 or -18, 0, 22), fit = true })
		local text = Ui.text(tap, { text = "", size = 21, color = "ink", ink = false, align = "left", at = { 12, 25 }, box = UDim2.new(1, -16, 1, -28), wrap = true, line = 0.86, fit = true, raw = what == "label" })
		local button
		if o.wrong then
			button = Ui.button(row, { text = "WRONG!", color = "orange", size = 20, at = UDim2.new(1, -4, 0, 4), pin = { 1, 0 }, box = UDim2.new(0, 104, 1, -8), sound = "tap", click = function() o.wrong(what) end })
		end
		local sign = Ui.icon(row, "check", { at = UDim2.new(1, o.wrong and -56 or -32, 0.5, 0), pin = { 0.5, 0.5 }, box = { 46, 46 }, z = 5, hide = true })
		tap.Activated:Connect(function()
			if o.look then Ui.sound("page"); Ui.pop(row, 1.04); o.look(what) end
		end)
		self.rows[what] = { gui = row, line = line, title = title, text = text, button = button, sign = sign, word = q[2], good = q[3] or q[2] .. " IS RIGHT" }
	end
	return self
end

function Guide:set(id, s)
	s = s or {}
	local item = Catalog.items[id]
	if self.id ~= id then
		self.id = id
		self.name.Text = item.name
		if self.tag then self.tag:Destroy() end
		self.tag = Ui.level(self.gui, item.level, { at = { 16, 48 } })
		self.price.Text = "worth " .. Rules.money(Rules.price(id))
		self.state = {}
	end
	for what, row in self.rows do
		local real = what == "worn" and "Like new" or s.book and s.book[what] or item[what][1]
		local bad = s.found and s.found[what] or s.flaws and s.flaws[what]
		if what == "worn" and bad then bad = bad == "dirty" and "It is dirty" or bad == "scratched" and "It has scratches" or bad end
		local state = bad and "bad" or s.tried and s.tried[what] and "good" or "open"
		row.text.Text = bad or real
		row.title.Text = bad and "WRONG!" or state == "good" and row.good or row.word
		if self.state[what] ~= state then
			local before = self.state[what]
			self.state[what] = state
			row.gui.BackgroundColor3 = state == "bad" and Ui.C.fake:Lerp(Ui.C.white, 0.72) or state == "good" and Ui.C.real:Lerp(Ui.C.white, 0.72) or Ui.C.cream
			row.line.Color = state == "bad" and Ui.C.fake or state == "good" and Ui.C.real or Ui.C.paperdark
			row.title.TextColor3 = state == "bad" and Ui.C.fake or state == "good" and Ui.shade(Ui.C.real, -0.35) or Ui.C.brown
			if before then Ui.pop(row.gui, state == "open" and 1 or 1.08) end
		end
		row.sign.Visible = state ~= "open"
		if not self.o.wrong then -- the words end before the sign. With buttons they do that anyway
			local free = state == "open" and 0 or 48
			row.text.Size, row.title.Size = UDim2.new(1, -16 - free, 1, -28), UDim2.new(1, (self.o.look and -44 or -18) - free, 0, 22)
		end
		row.sign.Image = Ui.ICONS[state == "bad" and "cross" or "check"] or ""
		if row.button then row.button.gui.Visible = state == "open" and not s.off and (not s.only or table.find(s.only, what) ~= nil) end
	end
end

function Guide:row(what) return self.rows[what].gui end
function Guide:glow(what)
	for k, row in self.rows do if row.button then row.button:set({ glow = k == what }) end end
end
function Guide:shake(what) Ui.shake(self.rows[what].gui) end

return Guide
