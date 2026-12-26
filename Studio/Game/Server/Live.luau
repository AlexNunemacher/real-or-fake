--[[
	REAL OR FAKE - what every device may know, as folders with attributes in ReplicatedStorage.Live. See HOW THE GAME CODE WORKS.md, section 6.
	It describes how things ARE, not what happened, so somebody who joins later sees the same market.
	Never write anything here that is a secret (is it fake, how low would he go).

	Live.start()
	Live.shop(plot), Live.stall(name)      -> Folder, for :SetAttribute
	Live.set(folder, { Id = "boltbot", Price = false })      writes only what changed. false = take it away
	local f = Live.figure(plot, { role = "seller", look = "bear_2", item = "boltbot" })     one customer. The devices draw him and let him walk
	f:go("counter")   f:say("Hello!", "happy")   f:item("winklo" or nil)   f:leave("angry")
	Live.board("Eyes", { { "Mia", 812 }, { "Ben", 640 } })      the signs of the market: Richest, Bluff, Collectors, Eyes, Next (names only)
	Live.text("Headline", "BEN FOOLED 5 BIDDERS!")
	Live.step(now)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Game.Config)
local Live = { looks = {}, rng = Random.new() }
local root, now = nil, 0
local gone = {} -- figures that walk away: { folder, time }
local count = 0
local STAY = 6 -- seconds until a figure that walked away is forgotten

local KINDS, SEEDS = { "bear", "cat", "dog", "pig", "sheep", "panda" }, 4 -- the figures in GameAssets.Figures, made by MapBuilder.GameCode
for _, k in KINDS do for i = 1, SEEDS do table.insert(Live.looks, k .. "_" .. i) end end
Live.stalls = { "Toys", "Lost", "Antiques", "Gadgets" }

local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name, f.Parent = name, parent
	return f
end

function Live.start()
	if root then return end
	now = workspace:GetServerTimeNow()
	local f = Instance.new("Folder")
	f.Name = "Live"
	local shops, stalls = folder("Shops", f), folder("Stalls", f)
	for i = 1, Config.PLOTS do
		local s = folder(tostring(i), shops)
		s:SetAttribute("Owner", 0)
		folder("Folk", s)
	end
	local boards = folder("Boards", f)
	for _, name in { "Richest", "Bluff", "Collectors", "Eyes", "Next" } do folder(name, boards) end
	for _, name in Live.stalls do
		local s = folder(name, stalls)
		for i = 1, 6 do folder(tostring(i), s) end
	end
	root = f
	f.Parent = ReplicatedStorage
end

function Live.shop(plot) return root.Shops[tostring(plot)] end
function Live.stall(name) return root.Stalls:FindFirstChild(name) end
function Live.board(name, rows)
	local x = root.Boards[name]
	for i = 1, name == "Next" and 4 or 8 do
		local q = rows[i] or {}
		if x:GetAttribute("Name" .. i) ~= q[1] then x:SetAttribute("Name" .. i, q[1]) end
		if x:GetAttribute("Value" .. i) ~= q[2] then x:SetAttribute("Value" .. i, q[2]) end
	end
end
function Live.text(key, text) if root.Boards:GetAttribute(key) ~= text then root.Boards:SetAttribute(key, text) end end
function Live.set(x, props)
	for k, v in props do
		if v == false and k ~= "Special" and k ~= "Sold" then v = nil end
		if x:GetAttribute(k) ~= v then x:SetAttribute(k, v) end
	end
end

local Figure = {}
Figure.__index = Figure
function Live.figure(plot, o)
	count += 1
	local f = Instance.new("Folder")
	f.Name = "f" .. count
	local me = setmetatable({ folder = f, plot = plot, id = f.Name, look = o.look or Live.looks[Live.rng:NextInteger(1, #Live.looks)] }, Figure)
	Live.set(f, { Look = me.look, Role = o.role or "seller", Item = o.item, Mood = "normal", Spot = "out", At = now })
	f.Parent = Live.shop(plot).Folk
	return me
end
function Figure:go(spot)
	if self.gone or self.spot == spot then return end
	self.spot = spot
	Live.set(self.folder, { At = now, Spot = spot })
end
function Figure:say(text, mood)
	if self.gone then return end
	Live.set(self.folder, { Say = text, SayAt = now, Mood = mood })
end
function Figure:item(id) self.folder:SetAttribute("Item", id) end
function Figure:leave(mood)
	if self.gone then return end
	self.gone = true
	Live.set(self.folder, { At = now, Spot = "out", Mood = mood })
	table.insert(gone, { self.folder, now + STAY })
end
function Figure:remove() self.gone = true; self.folder:Destroy() end -- at once, when a shop is given up

function Live.step(t)
	now = t
	for i = #gone, 1, -1 do
		if t >= gone[i][2] then gone[i][1]:Destroy(); table.remove(gone, i) end
	end
end

return Live
