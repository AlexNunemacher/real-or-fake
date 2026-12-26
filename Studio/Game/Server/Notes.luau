--[[
	REAL OR FAKE - notes for the test day: it counts what the tables in the note "Test Day" ask for, so nobody has to make ticks while his friends play.
	After every auction, and when somebody leaves, one line for each person stands in the log of the server. To read it in the running game press F9
	(on a phone write /console into the chat), then "Server". Only people who may edit the game can open that page.
	It changes nothing in the game and saves nothing: when the server closes the notes are gone.

	    TEST DAY  Ann: here 14:10 | robot 0:41 | shop open 3:20 | slowest step: lot 1:05 | fakes caught: 2 of the first 5, 4 of the last 4 | right: 17 of 23 | own fakes: 2 shown, 1 sold
	    TEST DAY  auction of day 3: 2 fakes of players shown, 1 sold | 9 of 14 calls were right
	    TEST DAY  Cem may not trade with others, Roblox says: no KEEP, no sending, no bids. Only REAL and FAKE      (and in the line of Cem: MAY NOT TRADE)

	When Roblox lets in more people than there are shops, the first line of the server says so.
	right: he has bought something real, stamped a fake, or his call was right. Wrong: he has bought a fake, stamped something real, or his call was wrong. "No thanks" is neither.
	fakes caught: the same, but only the things that were fake, in two halves: does he get better? Who buys everything without looking has 65% right, but he never catches one.
	The lesson and the two arranged guests do not count, there he is told what to do. The steps are those of the funnel (Stats), each time so long after the step before.
	Notes.start()       Notes.lines() -> { text }      what would be written now
]]
local Game = game:GetService("ReplicatedStorage").Game
local Config, Rules = require(Game.Config), require(Game.Rules)
local Bus = require(script.Parent.Bus)
local Notes = { time = os.clock, say = print } -- a test puts its own here
function Notes.room() return game.PlaceId == 0 and 0 or game:GetService("Players").MaxPlayers end -- so many people Roblox lets in. 0 = the file on the PC, there nobody comes in
local MOST, KEEP = 12, 30 -- so many lines at once, so many people it remembers
local WAITING = { joined = true, ready = true, night = true } -- these steps say how long he has waited for something, not where he got stuck
local people, order = {}, {} -- [UserId] = his notes, see who(). order = who came first
local show -- the auction that runs now

local function who(player) -- came = since when he is here, here = seconds of his visits before, at, last = when he has reached a step and its name, ready, robot, open = see step1
	local id = player.UserId
	if not people[id] then
		if #order >= KEEP then
			for i, old in order do if not people[old].came then people[old] = nil; table.remove(order, i) break end end
		end
		people[id] = { name = player.DisplayName, here = 0, steps = {}, calls = {}, fakes = {}, shown = 0, sold = 0 }
		table.insert(order, id)
	end
	return people[id]
end

---------------------------------------------------------------- the lines
local function right(calls, from, to)
	local n = 0
	for i = from, to do n += calls[i] and 1 or 0 end
	return n
end
local function line(q)
	local out, n, f, h = {}, #q.calls, #q.fakes, (#q.fakes + 1) // 2 -- h = the first half of the fakes
	table.insert(out, (q.came and "here " or "gone after ") .. Rules.clock(q.here + (q.came and Notes.time() - q.came or 0)))
	if q.barred then table.insert(out, "MAY NOT TRADE") end
	if q.robot then table.insert(out, "robot " .. Rules.clock(q.robot)) end
	if q.open then table.insert(out, "shop open " .. Rules.clock(q.open)) end
	local slow
	for name, seconds in q.steps do if not WAITING[name] and (not slow or seconds > q.steps[slow]) then slow = name end end
	if slow then table.insert(out, "slowest step: " .. slow .. " " .. Rules.clock(q.steps[slow])) end
	if q.last and q.last ~= "night" and not q.old then table.insert(out, "last step: " .. q.last) end
	if f == 1 then table.insert(out, string.format("fakes caught: %d of 1", right(q.fakes, 1, 1)))
	elseif f > 1 then table.insert(out, string.format("fakes caught: %d of the first %d, %d of the last %d", right(q.fakes, 1, h), h, right(q.fakes, h + 1, f), f - h)) end
	if n > 0 then table.insert(out, string.format("right: %d of %d", right(q.calls, 1, n), n)) end
	if q.shown > 0 then table.insert(out, string.format("own fakes: %d shown, %d sold", q.shown, q.sold)) end
	return q.name .. ": " .. table.concat(out, " | ")
end
function Notes.lines() -- who is here comes first, then who has left. In both the newest first
	local out = {}
	for _, here in { true, false } do
		for i = #order, 1, -1 do
			local q = people[order[i]]
			if (q.came ~= nil) == here and #out < MOST then table.insert(out, line(q)) end
		end
	end
	if show then table.insert(out, string.format("auction of day %d: %d %s of players shown, %d sold | %d of %d calls were right", show.day, show.shown, show.shown == 1 and "fake" or "fakes", show.sold, show.right, show.calls)) end
	return out
end
local function say(text) Notes.say("TEST DAY  " .. text) end

---------------------------------------------------------------- it only listens
function Notes.start()
	if Notes.room() > Config.PLOTS then say(string.format("ATTENTION: %d people may come in here, but there are only %d shops, everybody else is sent away. In Studio: File, Experience Settings, Places, server size %d", Notes.room(), Config.PLOTS, Config.PLOTS)) end
	Bus.on("ready", function(player, data)
		local q = who(player)
		q.came, q.old = Notes.time(), data.extra.nights > 0 -- old = the first visit was over before he came: no step of it is missing
		if data.left and q.last == "joined" then q.last = nil end -- he was here before, on another server: nobody here knows how far he was
	end)
	Bus.on("barred", function(player)
		who(player).barred = true
		say(player.DisplayName .. " may not trade with others, Roblox says: no KEEP, no sending, no bids. Only REAL and FAKE")
	end)
	Bus.on("step1", function(player, name)
		local q, now = who(player), Notes.time()
		if q.at then q.steps[name] = now - q.at end
		if name == "ready" then q.ready = now elseif q.ready and (name == "robot" or name == "open") then q[name] = now - q.ready end -- so long since he has seen his shop
		q.at = now
		if name ~= "joined" or not q.last then q.last = name end -- he comes back: he was further than that already
	end)
	local function call(player, is, what, fake) -- fake = the thing was one
		if player:GetAttribute("Learning") then return end
		local q = who(player)
		table.insert(q.calls, is)
		if fake then table.insert(q.fakes, is) end
		if show and (what == "lot" or what == "special") then show.calls += 1; show.right += is and 1 or 0 end
	end
	Bus.on("over", function(player, deal)
		local how = deal.over.how
		if deal.tip then return end
		if how == "bought" then call(player, not deal.item.fake, nil, deal.item.fake)
		elseif how == "sent" or how == "cheap" then call(player, true, nil, true)
		elseif how == "offended" then call(player, false) end
	end)
	Bus.on("called", function(player, is, item, what) call(player, is, what, item.fake) end)
	Bus.on("stage", function(player, item, sold)
		if not item.fake then return end
		local q, n = who(player), sold and 1 or 0
		q.shown += 1; q.sold += n
		if show then show.shown += 1; show.sold += n end
	end)
	Bus.on("phase", function(phase, _, day)
		if phase == "Auction" then show = { day = day, shown = 0, sold = 0, calls = 0, right = 0 }
		elseif phase == "Results" and show then
			for _, text in Notes.lines() do say(text) end
			show = nil
		end
	end)
	Bus.on("leaving", function(player)
		local q = who(player)
		if not q.came then return end
		q.here += Notes.time() - q.came
		q.came, q.at, q.ready = nil, nil, nil
		say(line(q))
	end)
end

return Notes
