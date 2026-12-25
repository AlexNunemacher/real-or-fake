-- stand-in for Models: answers at once, but every model stays empty and the map stays as it is. The same as the real one with Models.off
local Models = { off = true, given = {} } -- given[key] = { player, item }: what somebody is looking at now
local n = 0
local function model(_, parent)
	local m = Instance.new("Model")
	m.Name, m.ModelStreamingMode = "Item", Enum.ModelStreamingMode.Atomic
	m.Parent = parent
	return m
end
Models.light, Models.full = model, model
function Models.start() end
function Models.step() end
function Models.give(p, item) n += 1; local key = "k" .. n; Models.given[key] = { p, item }; return key end
function Models.drop(_, key) if key then Models.given[key] = nil end end
function Models.world(...)
	local at = workspace
	for _, name in { "GameWorld", ... } do
		local f = at:FindFirstChild(tostring(name)) or Instance.new("Folder")
		f.Name, f.Parent = tostring(name), at
		at = f
	end
	return at
end
function Models.ready() return true end
function Models.hide() end
function Models.tag() end
return Models
