--[[
	REAL OR FAKE - SETTINGS: how loud the music and the sounds are, 0 to 10. Every tap is heard at once (Sounds listens to State "settings").
	The server hears it once, when the player has stopped pressing, or right away when the window closes. Afterwards only counts what the server says.

	Screens.open("Settings")     shows State.me.settings = { music, sound }
	SettingsScreen.parts         musicless, musicmore, soundless, soundmore, done
]]
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local USUAL = require(game:GetService("ReplicatedStorage").Game.Config).SETTINGS
local Settings = { name = "Settings", mode = false, parts = {} }
local parts = Settings.parts
local MOST = USUAL.most
local REST = 0.6 -- seconds without a tap: now he has found what he likes
local EARLY = 0.3 -- the press that opened this window must not press a button in it too
local BUTTON, GAP = 76, 14
local ROWS = { -- what, title, picture, colour, keys
	{ "music", "MUSIC", "note", "pink", Enum.KeyCode.One, Enum.KeyCode.Two },
	{ "sound", "SOUNDS", "sound", "blue", Enum.KeyCode.Three, Enum.KeyCode.Four },
}
local rows = {}
local mine -- { music, sound } as the player wants it, as long as the server has not answered
local taps, since = 0, 0 -- since = when the window was opened
local flying = 0 -- so many wishes are on their way
local quiet = false -- true while I am the one who tells the listeners
local render

local function real() -- what the server says
	local s = State.me.settings or USUAL
	return { music = s.music or USUAL.music, sound = s.sound or USUAL.sound }
end
local function hear(s)
	quiet = true
	State.set("settings", s)
	State.settings = nil -- the truth stays in State.me
	quiet = false
end

---------------------------------------------------------------- what the player wants
local function push() -- tells the server
	local s, old = mine, real()
	if not s or s.sent then return end
	if flying == 0 and s.music == old.music and s.sound == old.sound then mine = nil return end -- there and back again: nothing to tell
	s.sent = true
	flying += 1
	local ok, answer = State.ask("settings", { music = s.music, sound = s.sound })
	flying -= 1
	if mine ~= s then return end -- he has gone on pressing. That comes with the next one
	mine = nil
	if not ok then
		if answer ~= "offline" then State.say("It is not ready yet. Try again in a moment!", "info", "clock") end
		hear(real())
	end
	render()
end
local function step(what, by)
	if os.clock() - since < EARLY then return end
	local s = mine or real()
	local v = math.clamp(s[what] + by, 0, MOST)
	if v == s[what] then return end
	mine = { music = s.music, sound = s.sound }
	mine[what] = v
	hear(mine)
	if what == "sound" then Ui.sound("pop") end -- so loud is it now
	render()
	taps += 1
	local last = taps
	task.delay(REST, function() if taps == last then push() end end)
end

---------------------------------------------------------------- building
function Settings.build(root)
	local panel = Ui.panel(root, { title = "SETTINGS", icon = "gear", color = "blue", at = UDim2.new(0.5, 0, 0.5, 14), box = UDim2.new(1, -44, 1, -52), close = function() Screens.close("Settings") end })
	Ui.make("UISizeConstraint", panel.gui, { MaxSize = Vector2.new(780, 420) })
	local both = Ui.box(panel.body, { name = "Both", box = UDim2.new(1, 0, 1, -BUTTON - GAP) })
	for i, q in ROWS do
		local what = q[1]
		local f = Ui.plate(both, { name = what, color = "navylight", studs = 0.35, ink = 3.5, at = UDim2.fromScale(0, i - 1), pin = { 0, i - 1 }, box = UDim2.new(1, 0, 0.5, -GAP / 2) })
		Ui.icon(f, q[3], { at = UDim2.new(0, 12, 0.5, 0), pin = { 0, 0.5 }, box = { 78, 78 }, z = 2 })
		local function button(name, x, text, by, key)
			parts[what .. name] = Ui.button(f, { name = name, text = text, size = 60, color = q[4], at = UDim2.new(x, x > 0 and -14 or 104, 0.5, 0), pin = { x, 0.5 }, box = { 84, 84 }, z = 3, key = key, sound = what == "sound" and "none" or nil, click = function() step(what, by) end })
		end
		button("less", 0, "-", -1, q[5])
		button("more", 1, "+", 1, q[6])
		local mid = Ui.box(f, { name = "Middle", at = UDim2.new(0, 204, 0.5, 0), pin = { 0, 0.5 }, box = UDim2.new(1, -316, 0, 92), z = 2 })
		Ui.text(mid, { text = q[2], size = 32, align = "left", box = UDim2.new(0.6, 0, 0, 40), fit = true })
		local number = Ui.text(mid, { name = "Number", size = 38, color = "yellow", align = "right", at = UDim2.fromScale(0.6, 0), box = UDim2.new(0.4, -6, 0, 40), fit = true })
		local bar = Ui.box(mid, { name = "Bar", at = { 0, 50 }, box = UDim2.new(1, 0, 0, 40) })
		local studs = {}
		for n = 1, MOST do studs[n] = Ui.plate(bar, { name = "Stud" .. n, color = "navydark", studs = 0.8, stud = 19, round = 7, ink = 3, at = UDim2.fromScale((n - 1) / MOST, 0), box = UDim2.new(1 / MOST, -5, 1, 0) }) end
		rows[what] = { number = number, studs = studs, color = Ui.color(q[4]) }
	end
	parts.done = Ui.button(panel.body, { name = "Done", text = "DONE", size = 40, color = "green", at = UDim2.fromScale(0.5, 1), pin = { 0.5, 1 }, box = { 420, BUTTON }, key = Enum.KeyCode.E, click = function()
		if os.clock() - since > EARLY then Screens.close("Settings") end
	end })
	State.on("settings", function() -- the server has answered
		if quiet then return end
		if mine then task.defer(function() if mine then hear(mine) end end) end -- maybe the answer to an older wish. He hears what he sees
		render()
	end)
end

---------------------------------------------------------------- show it
function render()
	if Screens.now ~= "Settings" then return end
	local s = mine or real()
	for what, row in rows do
		local v = s[what]
		row.number.Text = v == 0 and "OFF" or tostring(v)
		for n, x in row.studs do x.BackgroundColor3 = n <= v and row.color or Ui.C.navydark end
		parts[what .. "less"]:set({ on = v > 0 })
		parts[what .. "more"]:set({ on = v < MOST })
	end
end
function Settings.open()
	since = os.clock()
	render()
	Ui.choose(parts.musicmore.on and parts.musicmore or parts.musicless)
end
Settings.close = push -- nobody waits for the rest

return Settings
