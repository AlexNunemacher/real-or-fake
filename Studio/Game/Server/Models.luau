--[[
	REAL OR FAKE - collectibles that you can see. Whoever wants to show one asks here, nobody else uses the map builder.

	Models.light(item, parent, cf, w, h, d) -> Model     few parts: shelves, stalls, counter. cf = bottom centre of the free room, the front looks to where cf looks (like a marker)
	Models.full(item, parent, cf, w, h, d) -> Model      every detail and the wear: stage, Fake of the Day
	Models.give(player, item) -> key                     a full copy that only this player gets: PlayerGui.Looks[key]. For everything somebody inspects
	Models.drop(player, key)
	Models.world("Shelves", 3) -> Folder                 workspace.GameWorld.Shelves["3"], made when it is missing
	Models.hide(thing, true)                             takes something of the map away. false puts it back
	Models.tag(part, 120)                                writes a price tag of the map. Also a word: "SOLD". nil = nothing on it
	Models.ready("boltbot") -> bool                      are all shapes of this item here?
	Models.start()   Models.step(now)
	Models.off = true                                    tests: all of this answers, but the models stay empty and the map stays as it is

	HOW A MODEL COMES   You get an empty one at once. It waits in a line until the shapes of its item are loaded, then one of the next steps fills it.
	You may move it or destroy it before. Without a parent it counts as given up.
	The last thing it gets is the attribute Parts = so many parts it has. A device shows it only when all of them have arrived:
	a rivet that is still on its way looks exactly like a fake.

	NO SECRETS   The map builder calls the parts of a fake "boltbot.seam.fake", so here everything gets the same name. On a light copy only a wrong color
	can be seen, on a full one every mistake that you find with your eyes. Weight, UV mark and serial number are never in a model.
]]
local CollectionService = game:GetService("CollectionService")
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules, Spots = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Spots)
local MapBuilder = game:GetService("ServerStorage").MapBuilder
local Items, Kit, Shapes, Bake = require(MapBuilder.Collection), require(MapBuilder.Kit), require(MapBuilder.Shapes), require(MapBuilder.Bake)
local Bus = require(script.Parent.Bus)
local Models = { off = false }

local BUDGET = 0.008 -- seconds: so long one step builds. With more the whole server would stand still for a moment
local LOADERS = 24 -- so many shapes are fetched at the same time
local AGAIN = 5 -- seconds until a shape that did not come is asked for again
local FIRST = { "boltbot", "winklo", "skyhoopster1", "rubaduck" } -- the tutorial needs them, so they are loaded before all others
local TURN = CFrame.Angles(0, math.pi, 0) -- a marker looks with its front to -Z, the map builder draws the front to +Z

---------------------------------------------------------------- loading. The running game has to fetch every shape from Roblox
local line, loading = {}, false -- items that wait for their shapes
local needs = {} -- [id] = the names of all shapes that this item can have, also as a fake
local asked, loaded, complete = {}, {}, {} -- [name] = true, [name] = true, [id] = true
local busy, since = 0, 0 -- so many shapes are on their way, since when we calculate without a pause

local function names(id)
	local list, bench = {}, Kit.new("Bench", nil, CFrame.new())
	local function look(fake, low)
		local rec = Items.recorder(true) -- such a build only writes down what it would need
		local shape = rec.shape
		function rec.shape(name, ...)
			list[name] = true
			return shape(name, ...)
		end
		Items.build(id, bench, CFrame.new(), 1, { still = true, record = rec, fake = fake, low = low })
		bench.model:ClearAllChildren()
		if os.clock() - since > BUDGET then
			task.wait()
			since = os.clock()
		end
	end
	for mix = 0, 15 do -- some shapes only exist when two mistakes come together
		local fake = {}
		for i, what in Config.SEEN do fake[what] = bit32.btest(mix, 2 ^ (i - 1)) or nil end
		look(fake)
	end
	for _, fake in { {}, { color = true } } do
		look(fake, true)
		list[Bake.farName(id, fake)] = true
	end
	Items.size(id) -- it is measured once, that takes as long as a build
	return list
end
local function fetch(name)
	Shapes.get(name)
	while Shapes.failed[name] do -- the builder would put a plain block there. That looks like a mistake, so we wait
		task.wait(AGAIN)
		Shapes.get(name)
	end
	loaded[name] = true
end
local function load(id)
	local list = names(id)
	needs[id] = list
	for name in list do
		if asked[name] then continue end
		asked[name] = true
		while busy >= LOADERS do task.wait() end
		busy += 1
		task.spawn(function()
			local ok, err = pcall(fetch, name)
			busy -= 1
			if not ok then warn("Models, shape " .. name .. ": " .. tostring(err)) end
		end)
	end
end
local function loader()
	if loading then return end
	loading, since = true, os.clock()
	while line[1] do
		local id = table.remove(line, 1)
		local ok, err = pcall(load, id) -- one broken item must not stop the others
		if not ok then warn("Models, item " .. id .. ": " .. tostring(err)) end
	end
	loading = false
end

function Models.ready(id)
	if Models.off or complete[id] then return true end
	if not needs[id] then return false end
	for name in needs[id] do if not loaded[name] then return false end end
	complete[id] = true
	return true
end

---------------------------------------------------------------- worn and used
local function piece(parent, cf, size, color, shape) -- one more little part on a finished item
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Shape, p.Size, p.CFrame = Enum.Material.SmoothPlastic, color, shape or Enum.PartType.Block, size, cf
	p.Parent = parent
	return p
end

return Models
