--[[
	REAL OR FAKE - puts the game code (Studio/Game) and the things it needs into the place.
	local GameCode = require(ServerStorage.MapBuilder.GameCode)
	GameCode.assets()     ReplicatedStorage.GameAssets: Figures (24 customers), Items (a light copy of every collectible for the pictures in the menus)
	                      and Show (what people throw at the auction, the OPEN sign and the golden frame for a shop: ShowThings).
	                      Needs ServerStorage.Collectibles (Items.library, part of every full build)
	GameCode.files()      the list of all scripts from Studio/Game/files.txt (without the tests), empty without the file server
	GameCode.scripts()    puts all of them in place. The Roblox version may not read the file server: there they come from the folder
	                      MapBuilder.Code, where Reload keeps a copy of each text
	GameCode.run()        both, called by Install.run()
]]
local dir = script.Parent
local ReplicatedStorage, ServerStorage = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local GameCode = {}
local BASE = "http://localhost:8766/Studio/"
GameCode.HOMES = { Shared = ReplicatedStorage, Server = game:GetService("ServerScriptService"), Client = game:GetService("StarterPlayer").StarterPlayerScripts }

local function quiet(m) -- a pattern to copy from: no tags, or the market's scripts would move it
	for _, x in m:GetDescendants() do
		for _, tag in x:GetTags() do x:RemoveTag(tag) end
		if x:IsA("BasePart") then x.CanCollide, x.CanQuery, x.CanTouch, x.CastShadow, x.Anchored = false, false, false, false, true end
	end
	for _, tag in m:GetTags() do m:RemoveTag(tag) end
	return m
end

function GameCode.assets()
	local Kit, Visitors = require(dir.Kit), require(dir.Visitors)
	local root = Instance.new("Folder")
	root.Name = "GameAssets"
	local figures, items = Instance.new("Folder"), Instance.new("Folder")
	figures.Name, items.Name = "Figures", "Items"
	figures.Parent, items.Parent = root, root
	local b = Kit.new("Workbench", nil, CFrame.new())
	for _, kind in { "bear", "cat", "dog", "pig", "sheep", "panda" } do
		for seed = 1, 4 do
			local m = quiet(Visitors.make(b, CFrame.new(), { kind = kind, seed = seed }).model)
			m.Name, m.Parent = kind .. "_" .. seed, figures
		end
	end
	b.model:Destroy()
	local n = 0
	for _, family in ServerStorage.Collectibles.Shelf:GetChildren() do
		for _, m in family:GetChildren() do
			local id = m:GetAttribute("Item")
			local copy = quiet(m:Clone()) -- its part "Far" is the whole thing in one piece, for people who carry it far away
			copy.Name, copy.Parent = id, items
			n += 1
		end
	end
	for _, m in require(dir.ShowThings).all(root):GetChildren() do quiet(m) end
	local old = ReplicatedStorage:FindFirstChild("GameAssets")
	if old then old:Destroy() end
	root.Parent = ReplicatedStorage
	return string.format("game assets: %d figures, %d items", #figures:GetChildren(), n)
end

function GameCode.files()
	local ok, list = pcall(HttpService.GetAsync, HttpService, BASE .. "Game/files.txt", true)
	local out = {}
	for path in string.gmatch(ok and list or "", "[^\r\n]+") do
		if GameCode.HOMES[string.match(path, "^Game/(%a+)/.+%.luau$")] then table.insert(out, path) end
	end
	return out
end
function GameCode.scripts()
	local texts, from = {}, "the file server" -- ["Server/Shops"] = its text
	for _, path in GameCode.files() do texts[string.match(path, "^Game/(.+)%.luau$")] = HttpService:GetAsync(BASE .. path, true) end
	if not next(texts) then
		from = "MapBuilder.Code"
		for _, v in dir:FindFirstChild("Code") and dir.Code:GetChildren() or {} do texts[v.Name] = v.Value end
	end
	if not next(texts) then return "game code: no file server and no copy, so it stayed as it was" end
	local folders, n = {}, 0
	for kind in GameCode.HOMES do local f = Instance.new("Folder"); f.Name = "Game"; folders[kind] = f end
	for path, text in texts do
		local kind, name = string.match(path, "^(%a+)/(.+)$")
		local class = "ModuleScript"
		if string.sub(name, -7) == ".server" then class, name = "Script", string.sub(name, 1, -8)
		elseif string.sub(name, -7) == ".client" then class, name = "LocalScript", string.sub(name, 1, -8) end
		local s = Instance.new(class)
		s.Name, s.Source, s.Parent = name, text, folders[kind]
		n += 1
	end
	for kind, home in GameCode.HOMES do
		local old = home:FindFirstChild("Game")
		if old then old:Destroy() end
		folders[kind].Parent = home
	end
	return string.format("game code: %d scripts from %s", n, from)
end

function GameCode.run() return GameCode.assets() .. "\n" .. GameCode.scripts() end

return GameCode
