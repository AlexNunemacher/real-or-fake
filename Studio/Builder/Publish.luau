--[[
	REAL OR FAKE - uploads the shapes of all collectibles, so they are real assets and show up in the running game.
	Works only in the private place on Roblox (a local file is not allowed to upload). How to do it, step by step: HOW TO BUILD.md, "Shapes".

	local Publish = require(ServerStorage.MapBuilder.Publish)
	Publish.collect()        looks through every item, big and light, real and fake, and writes down which shapes it needs. Makes nothing in the place
	Publish.run(600)         uploads what has no number yet, for at most 600 seconds, four at a time. Call it again until nothing is left
	Publish.text(1)          the finished ShapeIds.luau in pages of 90000 letters: 1, 2 ... Between the marks <<<PAGE and PAGE>>> stands the text itself
	Every 25 uploads the list is kept in the text value ShapeIdsNow, and at the end in the module ShapeIds. So nothing is lost when something breaks.
	(Not in the module each time: Studio checks a changed script in the background and loses memory for every change.)
]]
local AssetService = game:GetService("AssetService")
local dir = script.Parent
local Items = require(dir.Collection)
local Shapes, Bake, Kit, Layout = require(dir.Shapes), require(dir.Bake), require(dir.Kit), require(dir.Layout)
local Publish = {}
local PAGE = 90000
local list, order, clash = {}, {}, {}
-- the list is kept short, one line per shape: name, asset number, check number, size and middle (design units x 10000), with the digits 0 to z. A script may only have 200000 letters
local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
local function short(n) local s = ""; repeat local d = n % 36; s = string.sub(DIGITS, d + 1, d + 1) .. s; n = (n - d) / 36 until n <= 0; return s end
local function num(v) return (v < 0 and "-" or "") .. short(math.floor(math.abs(v) * 10000 + 0.5)) end
local function room(d) return table.concat({ num(d.size.X), num(d.size.Y), num(d.size.Z), num(d.mid.X), num(d.mid.Y), num(d.mid.Z) }, ",") end
local backup = dir:FindFirstChild("ShapeIdsNow")
if backup then for n, q in Shapes.readList(backup.Value) do if not Shapes.IDS[n] then Shapes.IDS[n] = q end end end

local function keep(name, d, who, rank)
	if string.find(name, "%s") then error("shape " .. name .. ": no spaces in names, please") end
	-- rank: 1 = light copy on the shelves, 2 = the big real one, 3 = only in a big fake. The lowest go up first, in case Roblox stops us half way
	local h = Shapes.hash(d)
	if list[name] then
		if list[name].hash ~= h then clash[name] = list[name].who .. " and " .. who end -- one name for two different drawings: only the first one would be uploaded
		return
	end
	list[name] = { data = d, hash = h, who = who, rank = rank }
	table.insert(order, name)
end
function Publish.collect()
	list, order, clash = {}, {}, {}
	local f = Instance.new("Folder")
	for _, id in Items.names do
		local first, more = {}, false
		local function look(mask) -- draws one version again, with no memory of the others: does every name still stand for the same drawing? Bake draws it only once. mask = which of the four mistakes: 1 count, 2 color, 4 label, 8 seams
			Items.forget()
			local fake = {}
			for i, kind in Bake.KINDS do if bit32.btest(mask, 2 ^ (i - 1)) then fake[kind] = true end end
			local rec = Items.recorder()
			local inner = rec.shape
			function rec.shape(name, make, crease)
				local d = inner(name, make, crease)
				local h = Shapes.hash(d)
				if not first[name] then first[name] = h; more = true elseif first[name] ~= h then clash[name] = id end
				return d
			end
			Items.build(id, Kit.new("Collect", f, CFrame.new()), CFrame.new(), 1, { still = true, record = rec, fake = fake })
			f:ClearAllChildren()
			task.wait() -- so Studio stays awake
		end
		for _, mask in { 0, 1, 2, 4, 8 } do look(mask) end
		more = false
		look(15)
		if more then for _, mask in { 3, 5, 6, 7, 9, 10, 11, 12, 13, 14 } do look(mask) end end -- a drawing that hangs on two mistakes at once: look at every mixture
		Items.forget()
		local function melted(p, who, rank) keep(p.name, Shapes.data(p.name, function() return p end), id .. who, rank) end
		for _, fake in Bake.versions(id) do for _, p in Bake.recipe(id, fake, true).pieces do melted(p, next(fake) and " (light fake)" or " (light)", 1) end end
		melted(Bake.far(id), " (far)", 1)
		melted(Bake.far(id, { color = true }), " (far fake)", 1) -- from far away only a wrong color can be seen
		for _, p in Bake.big(id, true).pieces do melted(p, " (big)", (bit32.btest(p.T, 1) or id == Layout.DAILY.item or id == "goldenboltbot") and 2 or 3) end -- the fakes of these two stand on the map: Fake of the Day and the fountain
		task.wait()
	end
	-- shapes that belong to the map and not to an item: paint flakes and wires of the statue on the fountain
	require(dir.Landmark).build(f, CFrame.new())
	for n, u in Shapes.used do if not list[n] then keep(n, u.data, "the map", 2) end end
	f:Destroy()
	table.sort(order)
	local open, tris = 0, 0
	for _, n in order do
		local id = Shapes.IDS[n]
		tris += #list[n].data.f
		if not (id and id[2] == list[n].hash) then open += 1 end
	end
	local double = {}
	for n, who in clash do table.insert(double, n .. " (" .. who .. ")") end
	return string.format("%d shapes, %d of them have no number yet, %.0f thousand triangles. %s", #order, open, tris / 1000,
		#double > 0 and "PROBLEM, one name for two different drawings: " .. table.concat(double, ", ") or "Every name stands for one drawing")
end

local function rows()
	local names = {}
	for n in Shapes.IDS do if #order == 0 or list[n] then table.insert(names, n) end end -- shapes that nobody uses any more are left out
	table.sort(names)
	for i, n in names do
		local q = Shapes.IDS[n]
		names[i] = string.format("%s %s %s %s\n", n, short(q[1]), short(q[2]), room(list[n] and list[n].data or q))
	end
	return table.concat(names)
end
function Publish.source()
	return "-- made by Publish.luau. One line per shape: its name, its asset number on Roblox, the check number of its drawing, its size and its middle (design units x 10000). All numbers with the digits 0 to z.\n-- A changed drawing gets a new check number and is uploaded again. The running game does not draw, it only reads this list (Shapes.luau)\nreturn [[\n"
		.. rows() .. "]]\n"
end
function Publish.text(page) -- a short page gets filler behind the mark, so the tool always writes it into a file instead of showing it
	local s = Publish.source()
	local one = string.sub(s, (page - 1) * PAGE + 1, page * PAGE)
	return string.format("page %d of %d, %d letters, all pages %d letters\n<<<PAGE\n%s\nPAGE>>>\n%s", page, math.ceil(#s / PAGE), #one, #s, one, string.rep("x1 y2 z3 ", math.max(0, math.floor((85000 - #one) / 9))))
end

function Publish.run(seconds, limit)
	if #order == 0 then Publish.collect() end
	local t0, nextOne, done, failed, stop, running = os.clock(), 1, 0, {}, false, 0
	local todo, twins, same = {}, {}, 0
	local function key(n) return list[n].hash .. ":" .. #list[n].data.f .. ":" .. #list[n].data.v end
	for _, n in order do local id = Shapes.IDS[n]; if id and id[2] == list[n].hash then twins[key(n)] = id[1] end end
	for _, n in order do
		local id = Shapes.IDS[n]
		if not (id and id[2] == list[n].hash) then
			if twins[key(n)] then Shapes.IDS[n] = { twins[key(n)], list[n].hash }; same += 1 -- the same drawing under another name: one upload is enough
			else table.insert(todo, n) end
		end
	end
	table.sort(todo, function(a, b) local x, y = list[a].rank, list[b].rank; if x ~= y then return x < y end return a < b end)
	local function worker()
		running += 1
		while not stop and nextOne <= math.min(#todo, limit or #todo) and os.clock() - t0 < (seconds or 600) do
			local name = todo[nextOne]
			nextOne += 1
			if twins[key(name)] then Shapes.IDS[name] = { twins[key(name)], list[name].hash }; done += 1; continue end
			local ok, res
			for try = 1, 5 do
				local em
				ok, res = pcall(function()
					em = Shapes.editable(list[name].data)
					-- a name may have 50 letters. When Roblox does not like it, the next try has a plain one
					local label = try > 2 and "RoF shape" or string.sub("RoF " .. string.gsub(name, "[^%w]", " "), 1, 50)
					return AssetService:CreatePlatformContentAsync(em, Enum.AssetType.Mesh, { Name = label, Description = "Shape for Real or Fake" })
				end)
				if em then em:Destroy() end
				if ok then break end
				local code = type(res) == "table" and tostring(res.Code) or tostring(res)
				if not string.find(code, "Rate") and not string.find(code, "Upload") and not string.find(code, "Time") and try > 3 then break end
				task.wait(math.min(type(res) == "table" and res.RetryAfter or 5 * try, 60))
			end
			local id = ok and tonumber(string.match(tostring(res.Uri), "(%d+)"))
			if id then Shapes.IDS[name] = { id, list[name].hash }; twins[key(name)] = id; done += 1
			else
				table.insert(failed, name .. ": " .. (type(res) == "table" and (tostring(res.Code) .. " " .. tostring(res.Message)) or tostring(res)))
				if #failed > 12 then stop = true end
			end
		end
		running -= 1
	end
	for _ = 1, 4 do task.spawn(worker) end
	local saved = 0
	while running > 0 do
		task.wait(1)
		if done - saved >= 25 or running == 0 then
			saved = done
			local v = dir:FindFirstChild("ShapeIdsNow") or Instance.new("StringValue")
			v.Name, v.Value, v.Parent = "ShapeIdsNow", rows(), dir
		end
	end
	local m = dir:FindFirstChild("ShapeIds") or Instance.new("ModuleScript")
	m.Name, m.Source, m.Parent = "ShapeIds", Publish.source(), dir
	return string.format("%d uploaded in %.0f s, %d were copies of others, %d left. The list has %d of 200000 letters. %s", done, os.clock() - t0, same, #todo - done, #m.Source, #failed > 0 and "PROBLEMS: " .. table.concat(failed, " | ") or "no problems")
end

return Publish
