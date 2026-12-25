-- stand-in for Counter: only writes down what it was asked
local Counter = { brought = {}, paused = {}, cleared = {} }
function Counter.start() end
function Counter.step() end
function Counter.bring(p, item, o) table.insert(Counter.brought, { player = p, item = item, o = o }) end
function Counter.pause(p, is) Counter.paused[p] = is end
function Counter.clear(p) table.insert(Counter.cleared, p) end
return Counter
