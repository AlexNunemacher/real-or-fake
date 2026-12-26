-- The two big screens on the stage. Everybody on the market reads them from above to below: first the big word, then the small line under it
local Game = game:GetService("ReplicatedStorage").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Device = require(script.Parent.Device)

return function(t)
	local Lines = require(Game.Lines)
	Device.new(t, { screens = {} })
	local Stage = require(Client.Stage)
	local function lot(stage, more)
		local v = { run = "big", n = 2, of = 5, stage = stage, calls = 1, callers = 4 }
		for k, x in more or {} do v[k] = x end
		return v
	end
	local function read(v, hit) return table.concat({ Stage.words(v, hit, "9") }, " / ") end
	t.test("what stands there makes sense from above to below", function()
		for _, q in {
			{ "wait", nil, "9 / TAKE PART! / $ ? / WHO IS IN?" },
			{ "inspect", nil, "9 / ITEM 2/5 / 1/4 / CALLS" },
			{ "inspect", { special = true }, "9 / SPECIAL! / 1/4 / CALLS" },
			{ "bid", nil, "9 / ITEM 2/5 / $ ? / FIRST BID" },
			{ "bid", { top = 1250, topId = "bot1", topName = "Penny Pockets" }, "9 / ITEM 2/5 / $1,250 / BOT PENNY POCKET" },
			{ "bid", { top = 60, topId = 77, topName = "Ann" }, "9 / ITEM 2/5 / $60 / ANN" },
			{ "reveal", { ran = "seller" }, "NO SALE / ITEM 2/5 / BYE! / SELLER LEFT" },
			{ "reveal", { ran = "bidder" }, "NO SALE / ITEM 2/5 / BYE! / BIDDER LEFT" },
			{ "reveal", { top = 60 }, "REAL? / OR FAKE? / $60 / TOP BID" },
			{ "reveal", { top = 60, truth = "fake", price = 60 }, "REAL? / OR FAKE? / $60 / TOP BID" }, -- the truth is here, but the stamp is still in the air
		} do t.equal(read(lot(q[1], q[2]), false), q[3]) end
		for _, q in {
			{ { truth = "fake", price = 60 }, "FAKE! / SAYS THE STAMP / $60 / SOLD!" },
			{ { truth = "real", price = 125000 }, "REAL! / SAYS THE STAMP / $125,000 / SOLD!" },
			{ { truth = "real" }, "REAL! / SAYS THE STAMP / $0 / NO BIDS" },
			{ { truth = "fake", busted = true }, "FAKE! / SAYS THE STAMP / BUSTED / NOBODY PAYS" },
		} do t.equal(read(lot("reveal", q[1]), true), q[2]) end
	end)
	t.test("nothing is too long for the screens", function()
		for _, name in Lines.names do
			local _, _, _, who = Stage.words(lot("bid", { top = 5, topId = "bot1", topName = name }), false, "9")
			t.ok(utf8.len(who) <= 16, who)
		end
		local _, _, _, who = Stage.words(lot("bid", { top = 5, topId = 1, topName = string.rep("ü", 20) }), false, "9")
		t.ok(utf8.len(who), "no letter is cut in the middle")
	end)
end
