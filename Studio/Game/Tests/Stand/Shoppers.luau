-- stand-in for Shoppers: only writes down whom it was asked to send
local Shoppers = { came = {} }
function Shoppers.start() end
function Shoppers.step() end
function Shoppers.comeNow(p, uid) table.insert(Shoppers.came, { player = p, uid = uid }) end
return Shoppers
