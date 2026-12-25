--[[
	REAL OR FAKE - who did what. Modules tell it here, and whoever wants to know listens. So nobody has to require the modules above him.
	All events and their arguments: HOW THE GAME CODE WORKS.md, section 4.

	local stop = Bus.on("sold", function(player, item, price, by) ... end)
	Bus.fire("sold", player, item, price, "shopper")      all listeners run at once, in the order they came ("leaving": the other way round). They must not wait
	Bus.hello("lot", function(player) return ... end)     what a player gets when his game starts: answer.lot = ...   "me.plot" puts one field into answer.me
]]
local Bus = { errors = 0 } -- errors: a test can look here
local listeners, hellos = {}, {}

local function trouble(e) return debug.traceback(tostring(e), 2) end

function Bus.on(event, fn)
	listeners[event] = listeners[event] or {}
	local q = { fn }
	table.insert(listeners[event], q)
	return function()
		local i = table.find(listeners[event], q)
		if i then table.remove(listeners[event], i) end
	end
end

function Bus.fire(event, ...)
	local list = listeners[event]
	if not list then return end
	local todo = table.clone(list)
	if event == "leaving" then -- backwards: who stands on the shoulders of others cleans up first
		for i = 1, #todo // 2 do todo[i], todo[#todo + 1 - i] = todo[#todo + 1 - i], todo[i] end
	end
	for _, q in todo do
		local ok, err = xpcall(q[1], trouble, ...)
		if not ok then Bus.errors += 1; warn("Bus " .. event .. ": " .. tostring(err)) end -- one broken listener does not stop the others
	end
end

function Bus.hello(key, fn)
	assert(not hellos[key], "two answers for hello." .. key)
	hellos[key] = fn
end
function Bus.helloFor(player)
	local out, parts = {}, {}
	for key, fn in hellos do
		local ok, v = xpcall(fn, trouble, player)
		if not ok then Bus.errors += 1; warn("Bus hello " .. key .. ": " .. tostring(v))
		elseif string.find(key, ".", 1, true) then parts[key] = v
		else out[key] = v end
	end
	for key, v in parts do -- "me.plot"
		local a, b = string.match(key, "(.-)%.(.+)")
		out[a] = out[a] or {}
		out[a][b] = v
	end
	return out
end

return Bus
