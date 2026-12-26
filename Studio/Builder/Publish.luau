--[[
	REAL OR FAKE - uploads the shapes of all collectibles, so they are real assets and show up in the running game.
	Works only in the private place on Roblox (a local file is not allowed to upload). How to do it, step by step: HOW TO BUILD.md, "Shapes".

	local Publish = require(ServerStorage.MapBuilder.Publish)
	Publish.all(1500)        the normal way: draws one item after the other (big and light, real and fake) and uploads what is new, ten shapes at a time.
	                         For at most 1500 seconds, then call it again: it goes on where it stopped. A drawing is forgotten as soon as it is uploaded,
	                         because all drawings together need more memory than Studio may have
	Publish.state()          how far it is. Also when Publish.all runs in a task.spawn
	Publish.text(1)          the finished ShapeIds.luau in pages of 90000 letters: 1, 2 ... Between the marks <<<PAGE and PAGE>>> stands the text itself
	Publish.collect()        only looks: which shapes are needed, how many have no number yet, does one name stand for two drawings? Needs much memory when many are new
	Publish.run(600)         uploads what collect() has found
	Publish.one("boltbot")   only this item, after a small change of its drawing. The rest of the list stays as it is. Call it from a :Clone() of MapBuilder, its ShapeIds has the new list then
	Every 25 uploads the list is kept in the text values ShapeIdsNow1, 2 ..., and at the end in the module ShapeIds. So nothing is lost when something breaks.
	(Not in the module each time: Studio checks a changed script in the background and loses memory for every change.)
]]
local AssetService = game:GetService("AssetService")
local dir = script.Parent
local Items = require(dir.Collection)
local Shapes, Bake, Kit, Layout = require(dir.Shapes), require(dir.Bake), require(dir.Kit), require(dir.Layout)
local Publish = {}
local PAGE = 90000
local WAITING = 120 -- so many drawings may wait for their upload. More would only fill the memory
Publish.MANY = 10 -- so many go up at the same time. Each one takes 2 seconds
local list, order, clash = {}, {}, {}
local twins = {} -- the same drawing under another name: one upload is enough
local at, whole = 0, false -- how many items are finished, and is the list complete? Before that no name is left out
-- the list is kept short, one line per shape: name, asset number, check number, size and middle (design units x 10000), with the digits 0 to z. A script may only have 200000 letters
local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
local function short(n) local s = ""; repeat local d = n % 36; s = string.sub(DIGITS, d + 1, d + 1) .. s; n = (n - d) / 36 until n <= 0; return s end
local function num(v) return (v < 0 and "-" or "") .. short(math.floor(math.abs(v) * 10000 + 0.5)) end
local function room(d) return table.concat({ num(d.size.X), num(d.size.Y), num(d.size.Z), num(d.mid.X), num(d.mid.Y), num(d.mid.Z) }, ",") end
local safe = "" -- left from an upload that broke off, in pieces: one text value holds less than 200000 letters
for i = 1, 9 do local v = dir:FindFirstChild("ShapeIdsNow" .. i); safe ..= v and v.Value or "" end
safe = safe ~= "" and Shapes.readList(safe) or {}
for n, q in safe do if not Shapes.IDS[n] then Shapes.IDS[n] = q end end

local function keep(name, d, who, rank)
	if string.find(name, "%s") then error("shape " .. name .. ": no spaces in names, please") end
	-- rank: 1 = light copy on the shelves, 2 = the big real one, 3 = only in a big fake. The lowest go up first, in case Roblox stops us half way
	local h = Shapes.hash(d)
	if list[name] then
		if list[name].hash ~= h then clash[name] = list[name].who .. " and " .. who end -- one name for two different drawings: only the first one would be uploaded
		return
	end
	local q = { hash = h, who = who, rank = rank, key = h .. ":" .. #d.f .. ":" .. #d.v, room = room(d), tris = #d.f }
	if safe[name] and safe[name][2] == h then Shapes.IDS[name] = safe[name] end
	local id = Shapes.IDS[name]
	if id and id[2] == h then twins[q.key] = twins[q.key] or id[1] else q.data = d end -- data = still to be uploaded
	list[name] = q
	table.insert(order, name)
end
local function forget() list, order, clash, twins, at, whole = {}, {}, {}, {}, 0, false end
local function item(id)
	local f = Instance.new("Folder")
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
	Bake.release(id)
	Items.forget()
	f:Destroy()
	task.wait()
end
local function ofTheMap() -- shapes that belong to the map and not to an item: paint flakes and wires of the statue on the fountain
	local f = Instance.new("Folder")
	require(dir.Landmark).build(f, CFrame.new())
	for n, u in Shapes.used do if not list[n] and u.data then keep(n, u.data, "the map", 2) end end
	f:Destroy()
end
local function report()
	local open, tris = 0, 0
	for _, n in order do
		tris += list[n].tris
		if list[n].data then open += 1 end
	end
	local double = {}
	for n, who in clash do table.insert(double, n .. " (" .. who .. ")") end
	return string.format("%d of %d items: %d shapes, %d of them have no number yet, %.0f thousand triangles. %s", math.min(at, #Items.names), #Items.names, #order, open, tris / 1000,
		#double > 0 and "PROBLEM, one name for two different drawings: " .. table.concat(double, ", ") or "Every name stands for one drawing")
end
Publish.state = report
function Publish.collect()
	forget()
	for i, id in Items.names do item(id); at = i end
	ofTheMap()
	whole = true
	table.sort(order)
	return report()
end

local function rows()
	local names = {}
	for n in Shapes.IDS do if not whole or list[n] then table.insert(names, n) end end -- shapes that nobody uses any more are left out
	table.sort(names)
	for i, n in names do
		local q = Shapes.IDS[n]
		names[i] = string.format("%s %s %s %s\n", n, short(q[1]), short(q[2]), list[n] and list[n].room or room(q))
	end
	return table.concat(names)
end
local function keepNow() -- the safety copy. While the list is not whole it also holds the old shapes, so it may be longer than one text value or one script
	local s = rows()
	for i = 1, 9 do
		local v = dir:FindFirstChild("ShapeIdsNow" .. i)
		local piece = string.sub(s, (i - 1) * 150000 + 1, i * 150000)
		if piece ~= "" then
			v = v or Instance.new("StringValue")
			v.Name, v.Value, v.Parent = "ShapeIdsNow" .. i, piece, dir
		elseif v then v:Destroy() end
	end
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

function Publish.send(em, label) return AssetService:CreatePlatformContentAsync(em, Enum.AssetType.Mesh, { Name = label, Description = "Shape for Real or Fake" }) end -- a test puts its own function here
local function upload(name) -- one shape. Gives back nil, or what went wrong
	local q = list[name]
	local ok, res
	for try = 1, 5 do
		local em
		ok, res = pcall(function()
			em = Shapes.editable(q.data)
			-- a name may have 50 letters. When Roblox does not like it, the next try has a plain one
			local label = try > 2 and "RoF shape" or string.sub("RoF " .. string.gsub(name, "[^%w]", " "), 1, 50)
			return Publish.send(em, label)
		end)
		if em then em:Destroy() end
		if ok then break end
		local code = type(res) == "table" and tostring(res.Code) or tostring(res)
		if not string.find(code, "Rate") and not string.find(code, "Upload") and not string.find(code, "Time") and try > 3 then break end
		task.wait(math.min(type(res) == "table" and res.RetryAfter or 5 * try, 60))
	end
	local id = ok and tonumber(string.match(tostring(res.Uri), "(%d+)"))
	if not id then return name .. ": " .. (type(res) == "table" and (tostring(res.Code) .. " " .. tostring(res.Message)) or tostring(res)) end
	Shapes.IDS[name], twins[q.key], q.data = { id, q.hash }, id, nil
	return nil
end
local function pool(seconds, take) -- MANY at a time. take() gives the next name, nil = wait a moment, false = that was the last one
	local t0, running, done, same, failed, saved = os.clock(), 0, 0, 0, {}, 0
	for _ = 1, Publish.MANY do
		running += 1
		task.spawn(function()
			while #failed <= 12 and os.clock() - t0 < seconds do
				local name = take()
				if name == false then break end
				local q = name and list[name]
				if not q then task.wait(0.2)
				elseif twins[q.key] then Shapes.IDS[name], q.data = { twins[q.key], q.hash }, nil; same += 1
				else
					local err = upload(name)
					if err then table.insert(failed, err) else done += 1 end
				end
			end
			running -= 1
		end)
	end
	while running > 0 do
		task.wait(1)
		if done - saved >= 25 or running == 0 then
			saved = done
			keepNow()
		end
	end
	local left, new = 0, Publish.source()
	if #new < 200000 then
		local m = dir:FindFirstChild("ShapeIds") or Instance.new("ModuleScript")
		m.Name, m.Source, m.Parent = "ShapeIds", new, dir
	end
	for _, n in order do if list[n].data then left += 1 end end
	return string.format("%d uploaded in %.0f s, %d were copies of others, %d left. The list has %d of 200000 letters. %s", done, os.clock() - t0, same, left, #new, #failed > 0 and "PROBLEMS: " .. table.concat(failed, " | ") or "no problems")
end
local function waiting()
	local todo = {}
	for _, n in order do if list[n].data then table.insert(todo, n) end end
	table.sort(todo, function(a, b) local x, y = list[a].rank, list[b].rank; if x ~= y then return x < y end return a < b end)
	return todo
end

function Publish.run(seconds, limit)
	if #order == 0 then Publish.collect() end
	local todo, i = waiting(), 0
	return pool(seconds or 600, function() i += 1; return i <= math.min(#todo, limit or #todo) and todo[i] or false end)
end
function Publish.one(id, seconds)
	forget()
	item(id)
	local todo, i = waiting(), 0
	return #todo .. " new: " .. table.concat(todo, ", ") .. "\n" .. pool(seconds or 300, function() i += 1; return todo[i] or false end)
end
function Publish.all(seconds)
	if whole and #waiting() == 0 then forget() end -- everything was finished: look at it once more
	seconds = seconds or 600
	local t0, queue, first, drawing, trouble = os.clock(), waiting(), 1, true, nil
	task.spawn(function()
		local ok, err = pcall(function()
			while not whole and os.clock() - t0 < seconds do
				if #queue - first > WAITING then task.wait(0.3); continue end
				local before = #order
				if at < #Items.names then item(Items.names[at + 1]); at += 1 else ofTheMap(); whole = true end
				for i = before + 1, #order do if list[order[i]].data then table.insert(queue, order[i]) end end
			end
		end)
		if not ok then trouble = tostring(err) end
		drawing = false
	end)
	local r = pool(seconds, function()
		local name = queue[first]
		if name then first += 1; return name end
		if drawing then return nil end
		return false
	end)
	while drawing do task.wait(0.2) end -- it may still be in the middle of an item
	return report() .. "\n" .. r .. (trouble and "\nSTOPPED: " .. trouble or "") .. (whole and "" or "\nNot finished: call Publish.all again")
end

return Publish
