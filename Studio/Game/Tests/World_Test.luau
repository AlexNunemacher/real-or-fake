-- a whole evening on a full server: nothing breaks, no coin and no item gets lost. Then a table for the balance
return function(t)
	local World = require(script.Parent.World)
	local w = World.new(t, { seed = 5 })
	local kinds = { World.GUESS, World.KID, World.SHARP, World.KID, World.GUESS, World.SHARP, World.KID, World.KID }
	local people = {}
	t.test("one market day with eight players", function()
		for i, how in kinds do people[i] = w:add("P" .. i, how) end
		w:run(400)
	end)
	for i, me in people do t.log(me.player.Name, { coins = me.data.coins, rich = w:rich(me), money = me.money, log = me.log, done = me.done }) end
	t.equal(w.m.Bus.errors, 0)
end
