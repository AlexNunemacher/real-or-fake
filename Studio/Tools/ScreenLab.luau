--[[
	REAL OR FAKE - looks at a screen without starting the game. In Edit mode, through execute_luau:
	    local Lab = <this module>; Lab.show(function(Ui, load) ... build something ... end)      -- then take a picture
	    Lab.clear()
	It loads the files of Studio/Game fresh from the PC every time, like the test bench.
]]
local Http = game:GetService("HttpService")
local BASE = "http://localhost:8766/Studio/Game/"
local Lab = {}
local function get(path) return Http:GetAsync(BASE .. path .. ".luau", true) end
function Lab.loader()
	local done = {}
	local stand = {} -- fake script objects: { path }
	local function node(path)
		if not stand[path] then
			local folder = string.match(path, "^(%a+)/")
			stand[path] = setmetatable({ path = path }, { __index = function(_, k)
				if k == "Parent" then return setmetatable({}, { __index = function(_, name) return name == "WaitForChild" and function(_, n) return node(folder .. "/" .. n) end or node(folder .. "/" .. name) end }) end
				return nil
			end })
		end
		return stand[path]
	end
	local shared = setmetatable({}, { __index = function(_, name) return name == "WaitForChild" and function(_, n) return node("Shared/" .. n) end or node("Shared/" .. name) end })
	local load
	load = function(m)
		if typeof(m) == "Instance" then return require(m) end
		local path = type(m) == "string" and m or m.path
		if done[path] == nil then
			local text = get(path)
			text = string.gsub(text, 'ReplicatedStorage:WaitForChild%("Game"%)', "GAMEFOLDER")
			text = string.gsub(text, "ReplicatedStorage%.Game%f[%W]", "GAMEFOLDER")
			text = string.gsub(text, 'game:GetService%("ReplicatedStorage"%)%.Game%f[%W]', "GAMEFOLDER")
			text = string.gsub(text, 'game:GetService%("ReplicatedStorage"%):WaitForChild%("Game"%)', "GAMEFOLDER")
			local fn, err = loadstring("local script, require, GAMEFOLDER = ...; " .. text, path)
			if not fn then error(err) end
			done[path] = fn(node(path), load, shared)
		end
		return done[path]
	end
	return load
end
function Lab.clear() local old = game:GetService("StarterGui"):FindFirstChild("ScreenLab"); if old then old:Destroy() end end
function Lab.show(fn)
	Lab.clear()
	local home = Instance.new("Folder")
	home.Name, home.Parent = "ScreenLab", game:GetService("StarterGui")
	local load = Lab.loader()
	local Ui = load("Client/Ui")
	Ui.home = home
	return fn(Ui, load)
end
return Lab
