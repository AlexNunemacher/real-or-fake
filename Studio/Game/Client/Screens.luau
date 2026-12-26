--[[
	REAL OR FAKE - opens and closes the screens. Only one is open at a time.

	A screen is a module:
	    local Stock = { name = "Stock", mode = false }      mode = true: fills the whole screen (counter, auction). HUD and windows stay away, nobody walks around
	    function Stock.build(root) ... end                  once, right before it opens for the first time. root = empty Frame over the whole screen (Ui.layer)
	    function Stock.open(args) ... end                   every time. The window itself (root.Panel, or everything) pops in by itself
	    function Stock.close() ... end                      tidy up. Optional
	    return Stock

	Screens.add(require(script.Parent.StockScreen))
	Screens.open("Stock", args)    closes what is open. false: not possible now (a mode is running)      Screens.close("Stock" or nothing)
	Screens.toggle("Stock")        Screens.now -> name or nil      Screens.busy() -> true while a mode runs
	Screens.on(fn)                 fn(name or nil, mode) after every change: HUD and prompts hide themselves
	Screens.walk(bool)             may the player walk? The modes turn it off
	Screens.cross() -> gui or nil  the red cross of the window that is open now
]]
local Players = game:GetService("Players")
local Ui = require(script.Parent.Ui)
local Screens = { now = nil }
local all, built, listeners = {}, {}, {}

function Screens.add(screen) all[screen.name] = screen end
function Screens.get(name) return all[name] end
function Screens.busy() return Screens.now ~= nil and all[Screens.now].mode == true end
function Screens.on(fn) table.insert(listeners, fn); fn(Screens.now, Screens.busy()) end
local function tell() for _, fn in listeners do task.spawn(fn, Screens.now, Screens.busy()) end end

local controls
function Screens.walk(on)
	task.spawn(function()
		if controls == nil then
			local ok, c = pcall(function() return require(Players.LocalPlayer.PlayerScripts:WaitForChild("PlayerModule", 5)):GetControls() end)
			controls = ok and c or false
		end
		if controls then if on then controls:Enable() else controls:Disable() end end
	end)
end

local function root(screen)
	if not built[screen.name] then
		local r, g = Ui.layer(screen.name .. "Screen", screen.mode and 20 or 40, screen.mode and "device" or nil, screen.mode) -- a mode stands around an item, so it is drawn a little smaller
		g.Enabled = false
		built[screen.name] = { root = r, gui = g }
		screen.build(r)
	end
	return built[screen.name]
end

function Screens.close(name, quiet) -- quiet: the next one opens in the same moment, that sound is enough
	local screen = Screens.now and all[Screens.now]
	if not screen or name and name ~= screen.name then return end
	Screens.now = nil
	local b = built[screen.name]
	local panel = b.root:FindFirstChild("Panel")
	if screen.close then task.spawn(screen.close) end
	if screen.mode then Screens.walk(true); b.gui.Enabled = false
	else
		if not quiet then Ui.sound("close") end
		if panel then
			Ui.show(panel, false)
			task.delay(0.15, function() if Screens.now ~= screen.name then b.gui.Enabled = false end end)
		else b.gui.Enabled = false end
	end
	Ui.choose(nil)
	tell()
end

function Screens.open(name, args)
	local screen = assert(all[name], "no screen " .. tostring(name))
	if Screens.now == name then if screen.open then screen.open(args) end return true end
	if Screens.busy() and not screen.mode then return false end
	if Screens.now then Screens.close(nil, true) end
	local b = root(screen)
	Screens.now = name
	b.gui.Enabled = true
	if screen.mode then Screens.walk(false)
	else
		Ui.sound("open")
		local panel = b.root:FindFirstChild("Panel")
		if panel then panel.Visible = false; Ui.show(panel, true) end
	end
	tell()
	screen.open(args)
	return true
end
function Screens.cross()
	local b = Screens.now and built[Screens.now]
	local panel = b and b.root:FindFirstChild("Panel")
	return panel and panel:FindFirstChild("Close", true) or nil
end
function Screens.toggle(name, args)
	if Screens.now == name then Screens.close() else Screens.open(name, args) end
end

return Screens
