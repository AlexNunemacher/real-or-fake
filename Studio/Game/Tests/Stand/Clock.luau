-- stand-in for Clock: stands still. A test changes the phase itself: Clock.set("Bell", 1200)
local Bus = require(script.Parent.Bus)
local Clock = { phase = "Shop", ends = 1e9, day = 1, soons = {} } -- soons: when somebody has asked for the auction to be near
function Clock.start(now) Clock.set("Shop", (now or 0) + 165, 1) end
function Clock.step() end
function Clock.skip() end
function Clock.soon(now) table.insert(Clock.soons, now) end
function Clock.set(phase, ends, day) Clock.phase, Clock.ends, Clock.day = phase, ends or Clock.ends, day or Clock.day; Bus.fire("phase", phase, Clock.ends, Clock.day) end
return Clock
