--[[
	REAL OR FAKE - the rules of one talk: a customer at the counter, or a thing on a stall. What you may do, what it costs, how it ends.
	Only calculation: it knows no player, no coins and no back room, Desk does all that. The rules in words: HOW THE GAME CODE WORKS.md, section 8.

	local deal = Deal.new({ kind = "counter" or "stall", item = item, tools = data.tools, now = now, rng = rng, ... })
	    hearts = 3            nothing = as many as usual
	    ask = 75, low = 55    first price and secret lowest price. Nothing = by chance
	    fixed = true          no offers, and the price never moves. At a stall it is always so
	    who = "Rusty"         the keeper of the stall
	    FOR THE LESSON AND THE TWO GUESTS AFTER IT (Tutorial)
	    book = { count = "2 eyes" }, only = { "count", "fake", "send" }, patient = true      other words in the Guidebook, only these buttons, no clock
	    short = true          he says only one or two words
	    soft = true           a wrong tap costs no heart and no coins
	    hide = { "offer" }, tip = "worn"      go along in the view: what is not on the screen, and what this talk is there for. Here nothing is refused because of it
	deal:act("wrong", { what = "count" }, now)     -> true, or false and the reason. After a "no" everything is as it was before
	    wrong (what), test (what), stamp, send, cheap, offer (price), buy, refuse
	    late = it is over, or he is caught already      proof = first find a mistake (stamp, send, cheap) or use the tool (weight, uv, serial)      again, unknown, only
	deal:cost("offer", 62)                         -> what he has to pay for this step now (buy, offer, cheap). 0 = nothing
	deal:step(now)                                 looks at the clock
	deal:pause(now)   deal:go(now)                 the clock stands still while the talk is put aside
	deal:view()                                    -> all that the player may know. Desk writes deal.key and deal.full, they go along
	deal.over                                      nil, or how it ended: { how, price, truth, tier, flaws, eye, rep, coins }. Desk adds uid and slot
	deal.item, deal.kind, deal.hearts, deal.say, deal.mood      to read
]]
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules, Lines = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Lines)
local Forge = require(script.Parent.Forge)
local Deal = {}
Deal.__index = Deal

local ROWS = { worn = true } -- all that you can call WRONG!
for _, list in { Config.SEEN, Config.HIDDEN } do for _, what in list do ROWS[what] = true end end
local BUTTON = { test = "tools", stamp = "fake", refuse = "no" } -- these steps have another name in "only"
local REP = { bought = "deal", sent = "sent", left = "gone", offended = "wrong" } -- how it ended -> name in Config.REP
local LAST = { bought = "deal", cheap = "cheapdeal", sent = "sent", refused = "bye", left = "gone", time = "time", offended = "offended" } -- how it ended -> his last words
local MOOD = { nervous = "panic", panic = "panic", cheapdeal = "panic", sent = "panic", fine = "angry", rude = "angry", gone = "angry", offended = "angry", deal = "happy" } -- all others: normal
-- the keeper of a stall has his own words. false = he says nothing: the usual words are about a new price, and his never moves
local KEEPER = { hello = "stall", fine = "stallfine", gone = "stallgone", sent = "stallfake", time = "bye", nervous = false, worn = false }

---------------------------------------------------------------- what can happen
local function tell(self, key) -- key = see Lines
	self.mood = MOOD[key] or "normal"
	if self.kind == "stall" and KEEPER[key] ~= nil then key = KEEPER[key] end
	if key then self.say = Lines.say(self.rng, key, { name = Catalog.items[self.item.id].name, price = Rules.money(self.ask) }, self.short) end
end
local function move(self, k) -- price and lowest price go up or down together
	if not self.fixed then self.ask, self.low = Rules.round(self.ask * k), Rules.round(self.low * k) end
end
local function proven(self) -- did he find a mistake? A scratch is none
	for what in self.found do if what ~= "worn" then return true end end
	return false
end

local function finish(self, how, price)
	local item = self.item
	local over = { how = how, price = price, coins = price and -price or 0, eye = 0, rep = Config.REP[REP[how]] or 0 }
	if how == "sent" then over.coins = self.reward end
	if self.stamped then over.eye = Config.EYE[item.fake.tier] end
	-- who does not buy learns the truth. But never at a stall while the thing stays there: the next player still has to find out
	if self.stamped or how ~= "bought" and self.kind ~= "stall" then
		over.truth = item.fake and "fake" or item.odd and "odd" or "real"
		over.tier = item.fake and item.fake.tier
		over.flaws = Forge.flaws(item)
		over.flaws.worn = item.wear and item.wear.kind or nil -- no mistake, but he wants to know what the brown spots were
	end
	if price then for what in self.tests do item.tested[what] = true end end -- what he has measured stays known
	self.over = over
	tell(self, LAST[how])
end
local function heart(self) -- one less. That was the last one: he leaves
	self.hearts -= 1
	if self.hearts <= 0 then finish(self, "left") end
end

---------------------------------------------------------------- the steps. Each one -> true, or false and the reason
local acts = {}
function acts.wrong(self, data)
	local what, item = data.what, self.item
	if self.found[what] or self.tried[what] then return false, "again" end
	if Config.TOOL_OF[what] and self.tests[what] == nil then return false, "proof" end
	local words = what == "worn" and item.wear and item.wear.kind or Forge.flaws(item)[what] -- nil = nothing is wrong there
	if not words then
		self.tried[what] = true
		if self.soft then tell(self, "fine") return true end
		move(self, Config.HAGGLE.miss)
		tell(self, "fine")
		heart(self)
	elseif what == "worn" then
		self.found.worn = words
		move(self, item.wear.k)
		tell(self, "worn")
	else
		if not proven(self) then move(self, Config.HAGGLE.flaw) end -- only the first mistake makes it cheaper
		self.found[what] = words
		tell(self, "nervous")
	end
	return true
end
function acts.test(self, data)
	if not self.tools[data.what] then return false, "You do not have this tool yet!" end
	local what = Config.FINDS[data.what]
	self.tests[what] = (Forge.read(self.item, what)) -- only what it shows, not if it is wrong
	tell(self, "tool")
	return true
end
function acts.stamp(self)
	if not proven(self) then return false, "proof" end
	if not self.item.fake then finish(self, "offended") return true end
	self.stamped, self.item.state = true, "fake"
	self.ends = nil -- he is caught, nobody has to hurry now. Otherwise somebody slow would lose his reward
	if self.kind == "stall" then finish(self, "sent") else tell(self, "panic") end
	return true
end
function acts.offer(self, data)
	if self.fixed then return false, "The price is fixed!" end
	if not data.price then return false, "unknown" end
	local cost = self:cost("offer", data.price)
	if cost > 0 then finish(self, "bought", cost) return true end
	if data.price < self.low * Config.HAGGLE.rude then tell(self, "rude")
	else
		self.ask = Rules.round(self.ask - (self.ask - self.low) * Rules.between(self.rng, Config.HAGGLE.step))
		tell(self, "low")
	end
	heart(self)
	return true
end
function acts.buy(self) finish(self, "bought", self.ask) return true end
function acts.cheap(self) finish(self, "cheap", self.cheap) return true end
function acts.send(self) finish(self, "sent") return true end
function acts.refuse(self) finish(self, "refused") return true end

-- why this step is not possible at all right now, nil = it is. The words come from a player, so first look if we know them
local function whyNot(self, act, what)
	if self.over then return "late" end
	if not acts[act] or act == "wrong" and not ROWS[what] or act == "test" and not Config.FINDS[what] then return "unknown" end
	if self.only and not table.find(self.only, act == "wrong" and what or BUTTON[act] or act) then return "only" end
	local caught = act == "send" or act == "cheap" -- the two steps for somebody who is caught
	if self.stamped and not caught then return "late" end
	if caught and not self.stamped then return "proof" end
	return nil
end

---------------------------------------------------------------- for everybody
function Deal.new(o)
	local price, stall = Rules.price(o.item.id), o.kind == "stall"
	local hearts = stall and Config.STALL.hearts or Config.HAGGLE.hearts
	local self = setmetatable({
		kind = stall and "stall" or "counter", item = o.item, tools = o.tools or {}, rng = o.rng, who = o.who, book = o.book, only = o.only,
		short = o.short, soft = o.soft, hide = o.hide, tip = o.tip,
		fixed = stall or o.fixed or nil,
		hearts = o.hearts or hearts, most = math.max(o.hearts or 0, hearts),
		found = {}, tried = {}, tests = {},
		cheap = Rules.round(price * Config.HAGGLE.cheap),
		reward = stall and Rules.round(price * Config.STALL.bounty) or math.max(Rules.round(price * Config.HAGGLE.bounty), Config.HAGGLE.bountyLeast),
	}, Deal)
	-- the same for real and fake, so the price tells nothing
	self.ask = Rules.round(o.ask or price * Rules.between(o.rng, stall and Config.STALL.price or Config.HAGGLE.ask))
	self.low = math.min(Rules.round(o.low or price * Rules.between(o.rng, Config.HAGGLE.low)), self.ask)
	if not o.patient then self.ends = o.now + Config.CUSTOMERS.talk end
	tell(self, "hello")
	return self
end

function Deal:act(act, data, now)
	if self.ends and now >= self.ends then return false, "late" end -- the next step ends it
	data = data or {}
	local reason = whyNot(self, act, data.what)
	if reason then return false, reason end
	return acts[act](self, data)
end

function Deal:cost(act, price)
	if whyNot(self, act) then return 0 end
	if act == "buy" then return self.ask end
	if act == "cheap" then return self.cheap end
	if act == "offer" and not self.fixed and price and price >= self.low then return math.min(price, self.ask) end
	return 0
end

function Deal:step(now)
	if self.ends and now >= self.ends and not self.over then finish(self, "time") end
end
function Deal:pause(now)
	if self.ends then self.left, self.ends = self.ends - now, nil end
end
function Deal:go(now)
	if self.left then self.ends, self.left = now + self.left, nil end
end

function Deal:view()
	return {
		kind = self.kind, id = self.item.id, key = self.key, full = self.full, who = self.who, book = self.book, only = self.only, hide = self.hide, tip = self.tip,
		ask = self.ask, fixed = self.fixed, hearts = self.hearts, most = self.most, ends = self.ends,
		found = table.clone(self.found), tried = table.clone(self.tried), tests = table.clone(self.tests),
		stamped = self.stamped, reward = self.reward, cheap = self.cheap,
		say = self.say, mood = self.mood, over = self.over and table.clone(self.over),
	}
end

return Deal
