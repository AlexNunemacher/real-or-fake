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
	Models.start()   Models.step()
	Models.off = true                                    tests: all of this answers, but the models stay empty and the map stays as it is.
	                                                     On the test bench it begins like that. A test that wants real models says Models.off = false

	HOW A MODEL COMES   You get an empty one at once. It waits in a line until the shapes of its item are loaded, then one of the next steps fills it.
	Destroy it whenever you like, also before that. A model without a parent counts as given up.
	The last thing it gets is the attribute Parts = so many parts it has. A device shows it only when all of them have arrived:
	a rivet that is still on its way looks exactly like a fake.

	NO SECRETS   The map builder calls the parts of a fake "boltbot.seam.fake", so here everything gets the same name. On a light copy only a wrong color
	can be seen, on a full one everything that you can find with your eyes. Weight, UV mark and serial number are never in a model.
]]
local ServerStorage = game:GetService("ServerStorage")
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules, Spots = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Spots)
local MapBuilder = ServerStorage.MapBuilder
local Items, Kit, Shapes, Bake = require(MapBuilder.Collection), require(MapBuilder.Kit), require(MapBuilder.Shapes), require(MapBuilder.Bake)
local Models = { off = not game:GetService("RunService"):IsRunning() } -- the bench works in the real place, and that is saved later: a forgotten line in a test must not change the map

local BUDGET = 0.008 -- seconds: so long one step builds. With more the whole server would stand still for a moment
local LOADERS = 24 -- so many shapes are fetched at the same time
local AGAIN = 5 -- seconds until a shape that did not come is asked for again
local HANGS = 900 -- so many frames we wait for a free loader. When all of them hang, one more is better than never going on
local FIRST = { "boltbot", "winklo", "skyhoopster1", "rubaduck" } -- the tutorial needs them, so they are loaded before all others
local TURN = CFrame.Angles(0, math.pi, 0) -- a marker looks to -Z, the map builder draws the front to +Z

local GROUPS, SPOTS = 5, 14 -- so many groups of 2 or 3 scratches, so many spots of dirt. Both end at 14 parts
local LINE, SPOT = 0.12, 0.12 -- how long the longest scratch and how wide the biggest spot can be, as part of the radius of the item
local SCRATCH, SHADE = Color3.fromRGB(240, 236, 226), Color3.fromRGB(60, 56, 60) -- the dark line in the middle is for white things
local MUD, DUST = Color3.fromRGB(84, 56, 32), Color3.fromRGB(126, 92, 56)

---------------------------------------------------------------- loading. In the running game every shape comes from Roblox, and building an item would wait for each of them
local line, loading = {}, false -- items that wait for their shapes
local needs = {} -- [id] = { [name of a shape] = true }: all that this item can ever need, also as a fake. false = we are just finding out
local asked, loaded = {}, {} -- [name of a shape] = true
local complete = {} -- [id] = true: all its shapes are here. They never go away again, and in every step many models ask
local busy, since = 0, 0 -- so many shapes are on their way, since when we calculate without a break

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
		for i, what in Config.SEEN do fake[what] = bit32.btest(mix, 2 ^ (i - 1)) end
		look(fake)
	end
	for _, fake in { {}, { color = true } } do
		look(fake, true)
		list[Bake.farName(id, fake)] = true
	end
	return list
end
local function fetch(name)
	busy += 1
	Shapes.failed[name] = nil -- from the time before. Shapes forgets to do that when another name has brought the same shape meanwhile
	local ok = pcall(Shapes.get, name) -- an error in there would keep this loader busy for ever
	busy -= 1
	if ok and not Shapes.failed[name] then loaded[name] = true else task.delay(AGAIN, fetch, name) end -- the builder would put a plain block there, and that looks like a mistake
end
local function load(id)
	needs[id] = false
	local list = names(id)
	needs[id] = list
	for name in list do
		if asked[name] then continue end
		if not Shapes.known(name) then error("the shape " .. name .. " is not uploaded") end
		asked[name] = true
		for _ = 1, HANGS do if busy < LOADERS then break end task.wait() end
		task.spawn(fetch, name)
	end
end
local function loader()
	loading, since = true, os.clock()
	while line[1] do
		local id = table.remove(line, 1)
		local ok, err = pcall(load, id) -- one broken item must not stop the others
		if not ok then warn("Models can not load " .. id .. ": " .. tostring(err)) end
	end
	loading = false
end
local function want(id, now) -- now = somebody waits for it, so it comes before the others
	local at = table.find(line, id)
	if needs[id] ~= nil or at and not now then return end
	if at then table.remove(line, at) end
	table.insert(line, now and 1 or #line + 1, id)
	if not loading then task.spawn(loader) end
end
function Models.ready(id)
	if Models.off or complete[id] then return true end
	if not needs[id] then return false end
	for name in needs[id] do if not loaded[name] then return false end end
	complete[id] = true
	return true
end
function Models.start()
	if Models.off then return end
	for _, id in FIRST do want(id) end
	for _, level in Config.LEVEL_ORDER do -- the cheap ones come to a new shop first
		for _, id in Catalog.launch do if Catalog.items[id].level == level then want(id) end end
	end
end

---------------------------------------------------------------- what is wrong with it, and what it has been through
local function mistakes(item, full) -- only what this copy may show, never item.fake itself
	local fake = {}
	for _, what in full and Config.SEEN or { "color" } do fake[what] = item.odd == what or item.fake ~= nil and item.fake[what] == true end
	if item.fake and item.fake.eyes then fake.count = false end -- his third eye is the wrong number
	return fake
end
local function piece(parent, shape, size, cf, color)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color, p.Material = shape, size, cf, color, Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end
local function thirdEye(model) -- the first robot of the tutorial: in the middle of the face, the same as his left one
	local head, unit = model.Head, model:GetAttribute("Unit")
	local neck, left = head:GetPivot(), head.EyeLeft
	local middle = neck * CFrame.new(0, 0.28 * unit, 0.35 * unit) -- a little in front of the two others, there is no room between them
	for _, p in head:GetChildren() do
		if p == left or p.Name == "egg" and (p.Position - left.Position).Magnitude < 0.6 * unit then -- the egg is the light in his eye
			local copy = p:Clone()
			copy.CFrame = middle * CFrame.Angles(0, math.rad(35), 0) * neck:ToObjectSpace(p.CFrame)
			copy.Parent = head
		end
	end
	local rims = head["walker.rims"]
	local rim = piece(head, Enum.PartType.Cylinder, Vector3.new(0.34, 1.48, 1.48) * unit, middle * CFrame.new(0, 2.62 * unit, 1.98 * unit) * CFrame.Angles(0, math.pi / 2, 0), rims.Color)
	rim.Material, rim.MaterialVariant = rims.Material, rims.MaterialVariant
end
local function wear(model, id, kind, seed) -- the same seed always gives the same scratches
	local chance, scratched = Random.new(seed), kind == "scratched"
	local pivot, unit = model:GetPivot(), model:GetAttribute("Unit")
	local r = Items.size(id).Magnitude / 2 * unit
	for i, place in Spots.skin(id, seed, scratched and GROUPS or SPOTS) do
		local parent = place.limb and model:FindFirstChild(place.limb, true) or model -- a duck rocks a little, and its dirt with it
		local cf = CFrame.lookAlong(pivot * (place[1] * unit), pivot:VectorToWorldSpace(place[2])) * CFrame.Angles(0, 0, chance:NextNumber(-1, 1))
		if scratched then
			for nr, side in i < GROUPS and { 0, 1, -1 } or { 0, 1 } do -- a long line, and shorter ones left and right of it, all a little crooked
				local at = cf * CFrame.new(0.028 * side * r, chance:NextNumber(-0.3, 0.3) * LINE * r, 0) * CFrame.Angles(0, 0, chance:NextNumber(-0.2, 0.2))
				piece(parent, Enum.PartType.Block, Vector3.new(0.015, LINE * (1.25 - 0.25 * nr), 0.012) * r, at, nr == 2 and SHADE or SCRATCH)
			end
		else
			local wide = SPOT * chance:NextNumber(0.35, 1)
			piece(parent, Enum.PartType.Cylinder, Vector3.new(0.01, wide, wide) * r, cf * CFrame.Angles(0, math.pi / 2, 0), i % 3 == 0 and DUST or MUD)
		end
	end
end

---------------------------------------------------------------- building
local first, later = {}, {} -- the models that are still empty. Somebody stands there and waits for those in first
local function build(job)
	local model, item, full = job.model, job.item, job.full
	local bench = Kit.new("Bench", nil, CFrame.new()) -- outside of the world: nobody may see it half finished
	local made = Items.place(bench, item.id, job.cf * TURN, job.w, job.h, job.d, { full = full, fake = mistakes(item, full) })
	if full and item.fake and item.fake.eyes then thirdEye(made) end
	if full and item.wear then wear(made, item.id, item.wear.kind, item.wear.seed) end
	local root, far, n = made.PrimaryPart, made:FindFirstChild("Far"), 0
	for _, x in made:GetDescendants() do
		if x:IsA("PVInstance") and x ~= root and x ~= far then x.Name = "Part" end -- also the pieces that move: a fake without "Star3" has too few stars
		if x:IsA("BasePart") then n += 1 end
	end
	for _, x in made:GetChildren() do x.Parent = model end
	model.PrimaryPart = root
	for name, value in made:GetAttributes() do model:SetAttribute(name, value) end
	model:AddTag("Item") -- from here on ItemIdle moves it
	model:SetAttribute("Parts", n)
	bench.model:Destroy()
end
function Models.step()
	if Models.off then return end
	local t0, n = os.clock(), 0
	for _, jobs in { first, later } do
		local i = 1
		while jobs[i] do
			local job = jobs[i]
			if not job.model.Parent then table.remove(jobs, i)
			elseif not Models.ready(job.item.id) then i += 1
			elseif n > 0 and (job.full or os.clock() - t0 > BUDGET) then return -- a full one can take longer than all the time of a step, so it is always the first
			else
				table.remove(jobs, i) -- before it is built: what goes wrong must not come again and again
				n += 1
				build(job)
			end
		end
	end
end

---------------------------------------------------------------- what the others call
local function order(jobs, item, parent, cf, w, h, d, full)
	local model = Instance.new("Model")
	model.Name, model.ModelStreamingMode = "Item", Enum.ModelStreamingMode.Atomic
	model.Parent = parent
	if not Models.off then
		want(item.id, true)
		table.insert(jobs, { model = model, item = item, cf = cf, w = w, h = h, d = d, full = full })
	end
	return model
end
function Models.light(item, parent, cf, w, h, d) return order(later, item, parent, cf, w, h, d, false) end
function Models.full(item, parent, cf, w, h, d) return order(later, item, parent, cf, w, h, d, true) end

local function looks(player) -- nil = he has no screen (any more)
	local screen = player:FindFirstChild("PlayerGui")
	local box = screen and screen:FindFirstChild("Looks")
	if screen and not box then
		box = Instance.new("ScreenGui")
		box.Name, box.Enabled, box.ResetOnSpawn = "Looks", false, false -- it stays when he gets a new character
		box.Parent = screen
	end
	return box
end
local count = 0
function Models.give(player, item)
	count += 1
	local key, box, room = "k" .. count, looks(player), Config.ROOM.look
	if box then order(first, item, box, CFrame.new(), room[1], room[2], room[3], true).Name = key end
	return key
end
function Models.drop(player, key)
	local box = looks(player)
	local model = box and key and box:FindFirstChild(key)
	if model then model:Destroy() end
end

function Models.world(...)
	local at = workspace
	for _, name in { "GameWorld", ... } do
		local folder = at:FindFirstChild(tostring(name))
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = tostring(name)
			folder.Parent = at
		end
		at = folder
	end
	return at
end

local homes = {} -- [thing of the map] = where it belongs
function Models.hide(thing, away)
	if Models.off or not thing then return end
	if away and thing.Parent and not homes[thing] then
		local store = ServerStorage:FindFirstChild("Hidden") or Instance.new("Folder")
		store.Name, store.Parent = "Hidden", ServerStorage
		homes[thing] = thing.Parent
		thing.Parent = store -- not nil: CollectionService would not find it any more, and then nobody could put it back
	elseif not away and homes[thing] then
		thing.Parent = homes[thing]
		homes[thing] = nil
	end
end
function Models.tag(part, price)
	local label = not Models.off and part and part:FindFirstChildWhichIsA("TextLabel", true)
	if label then label.Text = type(price) == "number" and Rules.short(price) or price or "" end
end

return Models
