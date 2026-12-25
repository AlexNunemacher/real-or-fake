-- shows how a test looks, and that the bench works
return function(t)
	t.test("adds", function() t.equal(1 + 1, 2) end)
	t.test("compares tables", function() t.equal({ a = { 1, 2 } }, { a = { 1, 2 } }) end)
	t.test("notices a mistake", function() t.throws(function() t.equal({ a = 1 }, { a = 2 }) end) end)
	t.log("t.log writes into the answer", { x = 2 })
end
