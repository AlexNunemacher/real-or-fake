--[[
	REAL OR FAKE - stand-ins for tests.
	local Fake = require(script.Parent.Fake)
	local ann = Fake.player("Ann")          a player without a device: Name, DisplayName, UserId, attributes
	Fake.leave(ann)                         ann.Parent = nil, like somebody who left
	Fake.sent(Net, ann, "toast")            -> list of what he was sent, public messages too. Without a name: everything
	Fake.secret(value)                      -> path of something a player must never get ("fake", "odd", "low" ...) or nil
	local clock = Fake.clock(1000)          clock.now, clock:run(60, function(now) X.step(now) end)     60 seconds in steps of 0.2
]]
local Fake = {}
local count = 0
local Player = {}
Player.__index = Player
function Player:GetAttribute(k) return self.attributes[k] end
function Player:SetAttribute(k, v) self.attributes[k] = v end
function Player:FindFirstChild() return nil end
function Player:IsA(c) return c == "Player" or c == "Instance" end
function Player:Kick(why) self.kicked = why or true; self.Parent = nil end

function Fake.player(name, id)
	count += 1
	return setmetatable({ Name = name or "Player" .. count, DisplayName = name or "Player" .. count, UserId = id or 1000 + count, Parent = workspace, Character = nil, attributes = {} }, Player)
end
function Fake.leave(p) p.Parent = nil end
function Fake.sent(Net, p, name)
	local out = {}
	for _, q in Net.log do
		if (q[1] == p or q[1] == "all") and (not name or q[2] == name) then
			if name then table.insert(out, q[3]) else table.insert(out, { q[2], q[3] }) end -- q[3] can be false
		end
	end
	return out
end
function Fake.secret(v, path, seen)
	path, seen = path or "", seen or {}
	if type(v) ~= "table" or seen[v] then return nil end
	seen[v] = true
	for k, x in v do
		local p = path .. "." .. tostring(k)
		if k == "fake" and type(x) == "table" or k == "odd" or k == "low" or k == "rng" or k == "seed" or k == "item" and type(x) == "table" and (x.fake or x.serial) then return p end
		local deeper = Fake.secret(x, p, seen)
		if deeper then return deeper end
	end
	return nil
end
function Fake.clock(t)
	local c = { now = t or 1000 }
	function c:run(seconds, fn, breathe)
		local till = self.now + seconds
		while self.now < till - 1e-6 do
			self.now += 0.2
			fn(self.now)
			if breathe then breathe() end
		end
		return self.now
	end
	return c
end
return Fake
