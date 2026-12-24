--[[
	REAL OR FAKE - uploads the shapes of all collectibles, so they are real assets and show up in the running game.
	Works only in the private place on Roblox (a local file is not allowed to upload). How to do it, step by step: HOW TO BUILD.md, "Shapes".

	local Publish = require(ServerStorage.MapBuilder.Publish)
	Publish.collect()        looks through every item, real, fake and light copy, and writes down which shapes it needs. Makes nothing in the place
	Publish.run(600)         uploads what has no number yet, for at most 600 seconds, four at a time. Call it again until nothing is left
	Publish.text(1)          the finished ShapeIds.luau in pieces of 25000 letters: page 1, 2 ...
	Every upload is written into the module ShapeIds of the place at once, so nothing is lost when something breaks.
]]
local AssetService = game:GetService("AssetService")
local dir = script.Parent
local Items = require(dir.Collection)
local Shapes, Bake, Kit, Layout = require(dir.Shapes), require(dir.Bake), require(dir.Kit), require(dir.Layout)
local Publish = {}
local PAGE = 25000
local list, order, clash = {}, {}, {}

local function keep(name, d, who)
	local h = Shapes.hash(d)
	if list[name] then
		if list[name].hash ~= h then clash[name] = list[name].who .. " and " .. who end -- one name for two different drawings: only the first one would be uploaded
		return
	end
	list[name] = { data = d, hash = h, who = who }
	table.insert(order, name)
end
function Publish.collect()
	list, order, clash = {}, {}, {}
	local f = Instance.new("Folder")
	for _, id in Items.names do
		for _, fake in { {}, { count = true }, { color = true }, { label = true }, { seams = true } } do
			local rec = Items.recorder()
			local inner = rec.shape
			function rec.shape(name, make, crease)
				local d = inner(name, make, crease)
				keep(name, d, id)
				return d
			end
			Items.build(id, Kit.new("Collect", f, CFrame.new()), CFrame.new(), 1, { still = true, record = rec, fake = fake })
			f:ClearAllChildren()
		end
		for _, q in Layout.LOW_FAKES do if q[1] == id then for _, p in Bake.recipe(id, q[2]).pieces do keep(p.name, Shapes.data(p.name, function() return p end), id .. " (light fake)") end end end
		for _, p in Bake.recipe(id).pieces do keep(p.name, Shapes.data(p.name, function() return p end), id .. " (light)") end
		task.wait()
	end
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

function Publish.source()
	local names = {}
	for n in Shapes.IDS do if #order == 0 or list[n] then table.insert(names, n) end end -- shapes that nobody uses any more are left out
	table.sort(names)
	local lines = { "-- made by Publish.luau: name = { asset number on Roblox, check number of the drawing }. A changed drawing gets a new check number and is uploaded again", "return {" }
	for _, n in names do table.insert(lines, string.format("\t[%q] = { %d, %d },", n, Shapes.IDS[n][1], Shapes.IDS[n][2])) end
	table.insert(lines, "}")
	return table.concat(lines, "\n") .. "\n"
end
function Publish.text(page) local s = Publish.source(); return string.sub(s, (page - 1) * PAGE + 1, page * PAGE), math.ceil(#s / PAGE) end

function Publish.run(seconds, limit)
	if #order == 0 then Publish.collect() end
	local t0, nextOne, done, failed, stop, running = os.clock(), 1, 0, {}, false, 0
	local todo = {}
	for _, n in order do local id = Shapes.IDS[n]; if not (id and id[2] == list[n].hash) then table.insert(todo, n) end end
	local function worker()
		running += 1
		while not stop and nextOne <= math.min(#todo, limit or #todo) and os.clock() - t0 < (seconds or 600) do
			local name = todo[nextOne]
			nextOne += 1
			local ok, res
			for try = 1, 5 do
				local em
				ok, res = pcall(function()
					em = Shapes.editable(list[name].data)
					return AssetService:CreatePlatformContentAsync(em, Enum.AssetType.Mesh, { Name = "RoF " .. string.gsub(name, "[^%w]", " "), Description = "Shape for Real or Fake" })
				end)
				if em then em:Destroy() end
				if ok then break end
				local code = type(res) == "table" and tostring(res.Code) or tostring(res)
				if not string.find(code, "Rate") and not string.find(code, "Upload") and not string.find(code, "Time") and try > 1 then break end
				task.wait(math.min(type(res) == "table" and res.RetryAfter or 5 * try, 60))
			end
			local id = ok and tonumber(string.match(tostring(res.Uri), "(%d+)"))
			if id then Shapes.IDS[name] = { id, list[name].hash }; done += 1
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
			local m = dir:FindFirstChild("ShapeIds") or Instance.new("ModuleScript")
			m.Name, m.Source, m.Parent = "ShapeIds", Publish.source(), dir
		end
	end
	return string.format("%d uploaded in %.0f s, %d left. %s", done, os.clock() - t0, #todo - done, #failed > 0 and "PROBLEMS: " .. table.concat(failed, " | ") or "no problems")
end

return Publish
