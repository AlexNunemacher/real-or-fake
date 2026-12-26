--[[
	REAL OR FAKE - SETTINGS: how loud the music, the sounds and the voices of the figures are, 0 to 10, and whether a phone may shake. Every tap is heard at once (Sounds listens to State "settings").
	The server hears it once, all four values together, when the player has stopped pressing, or right away when the window closes. Afterwards only counts what the server says.
	TIPS AGAIN: all the small hints come once more, as if he was new. On their plates stands TIP, so the button is called the same.

	Screens.open("Settings")     shows State.me.settings = { music, sound, voice, buzz }
	SettingsScreen.parts         musicless, musicmore, soundless, soundmore, voiceless, voicemore, buzz, done, hints
]]
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local USUAL = require(game:GetService("ReplicatedStorage").Game.Config).SETTINGS
local Settings = { name = "Settings", mode = false, parts = {} }
local parts = Settings.parts
local MOST = USUAL.most
local REST = 0.6 -- seconds without a tap: now he has found what he likes
local EARLY = 0.3 -- the press that opened this window must not press a button in it too
local HIGH, STEP, PRESS = 76, 84, 66 -- how high a row is, from one row to the next, how big - and + are
local SAY = { text = "Nice shop!", who = "cat_1" } -- so loud are the voices now
local ALL = { "music", "sound", "voice", "buzz" }
local ROWS = { -- what, title, picture, colour, keys
	{ "music", "MUSIC", "note", "pink", Enum.KeyCode.One, Enum.KeyCode.Two },
	{ "sound", "SOUNDS", "sound", "blue", Enum.KeyCode.Three, Enum.KeyCode.Four },
	{ "voice", "VOICES", "speech", "teal", Enum.KeyCode.Five, Enum.KeyCode.Six },
}
local rows = {}
local mine -- all four values as the player wants them, as long as the server has not answered
local taps, since = 0, 0 -- since = when the window was opened
local flying = 0 -- so many wishes are on their way
local quiet = false -- true while I am the one who tells the listeners
local asked = false -- TIPS AGAIN is on its way
local render

local function real() -- what the server says
	local s, out = State.me.settings or USUAL, {}
	for _, k in ALL do if s[k] == nil then out[k] = USUAL[k] else out[k] = s[k] end end
	return out
end
local function hear(s)
	quiet = true
	State.set("settings", s)
	State.settings = nil -- the truth stays in State.me
	quiet = false
end
local function early() return os.clock() - since < EARLY end
local function later(why) -- a reason for the player: sentences and "offline" have been shown by State.ask already
	if type(why) == "string" and (why == "offline" or string.find(why, " ")) then return end
	State.say("It is not ready yet. Try again in a moment!", "info", "clock")
end

---------------------------------------------------------------- what the player wants
local function push() -- tells the server
	local s, old, wish, same = mine, real(), {}, true
	if not s or s.sent then return end
	for _, k in ALL do wish[k] = s[k]; same = same and s[k] == old[k] end
	if flying == 0 and same then mine = nil return end -- there and back again: nothing to tell
	s.sent = true
	flying += 1
	local ok, answer = State.ask("settings", wish)
	flying -= 1
	if mine ~= s then return end -- he has gone on pressing. That comes with the next one
	mine = nil
	if not ok then
		later(answer)
		hear(real())
	end
	render()
end
local function change(what, v) -- he hears it at once
	mine = table.clone(mine or real())
	mine[what], mine.sent = v, nil
	hear(mine)
	render()
	taps += 1
	local last = taps
	task.delay(REST, function() if taps == last then push() end end)
end
local function step(what, by)
	if early() then return end
	local old = (mine or real())[what]
	local v = math.clamp(old + by, 0, MOST)
	if v == old then return end
	change(what, v)
	if what == "sound" then Ui.sound("pop") elseif what == "voice" and by > 0 then Ui.sound("talk", SAY) end -- so loud is it now
end
local function again()
	if early() or asked then return end
	asked = true
	render()
	local ok, answer = State.ask("hint", {})
	asked = false
	if ok then State.say("They come back!", "good", "hand") else later(answer) end
	render()
end

---------------------------------------------------------------- building
local function row(body, i, q)
	local what = q[1]
	local f = Ui.plate(body, { name = what, color = "navylight", studs = 0.35, ink = 3.5, at = { 0, (i - 1) * STEP }, box = UDim2.new(1, 0, 0, HIGH) })
	Ui.icon(f, q[3], { at = UDim2.new(0, 10, 0.5, 0), pin = { 0, 0.5 }, box = { 62, 62 }, z = 2 })
	local function button(name, at, pin, text, by, key)
		local own = what == "sound" or what == "voice" and by > 0 -- step makes its own sound
		parts[what .. name] = Ui.button(f, { name = name, text = text, size = 50, color = q[4], at = at, pin = { pin, 0.5 }, box = { PRESS, PRESS }, z = 3, key = key, sound = own and "none" or nil, click = function() step(what, by) end })
	end
	button("less", UDim2.new(0, 84, 0.5, 0), 0, "-", -1, q[5])
	button("more", UDim2.new(1, -8, 0.5, 0), 1, "+", 1, q[6])
	local mid = Ui.box(f, { name = "Middle", at = { 166, 4 }, box = UDim2.new(1, -166 - 90, 1, -10), z = 2 })
	Ui.text(mid, { text = q[2], size = 26, align = "left", box = UDim2.new(0.6, 0, 0, 30) })
	local number = Ui.text(mid, { name = "Number", size = 28, color = "yellow", align = "right", at = UDim2.fromScale(0.6, 0), box = UDim2.new(0.4, -6, 0, 30) })
	local bar = Ui.box(mid, { name = "Bar", at = UDim2.fromScale(0, 1), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 32) })
	local studs = {}
	for n = 1, MOST do studs[n] = Ui.plate(bar, { name = "Stud" .. n, color = "navydark", studs = 0.8, stud = 19, round = 7, ink = 3, at = UDim2.fromScale((n - 1) / MOST, 0), box = UDim2.new(1 / MOST, -5, 1, 0) }) end
	rows[what] = { number = number, studs = studs, color = Ui.color(q[4]) }
end

function Settings.build(root)
	local panel = Ui.panel(root, { title = "SETTINGS", icon = "gear", color = "blue", at = UDim2.new(0.5, 0, 0.5, 14), box = UDim2.new(1, -44, 1, -52), close = function() Screens.close("Settings") end })
	Ui.make("UISizeConstraint", panel.gui, { MaxSize = Vector2.new(780, 420) })
	for i, q in ROWS do row(panel.body, i, q) end
	local function low(name, x, pin, o)
		o.name, o.at, o.pin, o.box = name, UDim2.fromScale(x, 1), { pin, 1 }, UDim2.new(1 / 3, -10, 0, HIGH)
		parts[name] = Ui.button(panel.body, o)
	end
	low("buzz", 0, 0, { text = "SHAKE: OFF", size = 28, color = "orange", click = function() if not early() then change("buzz", not (mine or real()).buzz) end end })
	low("done", 0.5, 0.5, { text = "DONE", size = 40, color = "green", key = Enum.KeyCode.E, click = function() if not early() then Screens.close("Settings") end end })
	low("hints", 1, 1, { text = "TIPS AGAIN", size = 28, color = "blue", click = again })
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
	for what, q in rows do
		local v = s[what]
		q.number.Text = v == 0 and "OFF" or tostring(v)
		for n, x in q.studs do x.BackgroundColor3 = n <= v and q.color or Ui.C.navydark end
		parts[what .. "less"]:set({ on = v > 0 })
		parts[what .. "more"]:set({ on = v < MOST })
	end
	parts.buzz:set({ text = s.buzz and "SHAKE: ON" or "SHAKE: OFF", color = s.buzz and "orange" or "navylight" })
	parts.hints:set({ on = not asked })
end
function Settings.open()
	since = os.clock()
	render()
	Ui.choose(parts.musicmore.on and parts.musicmore or parts.musicless)
end
Settings.close = push -- nobody waits for the rest

return Settings
