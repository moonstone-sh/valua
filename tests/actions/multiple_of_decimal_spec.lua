local v = require("valua")

describe("multiple_of with decimal factors", function()
    it("accepts decimal multiples despite binary floating point", function()
        local step = v.pipe(v.number(), v.multiple_of(0.1))
        for _, ok in ipairs({ 0, 0.1, 0.2, 0.3, 0.7, 1.1, 2.5, -0.3, 10 }) do
            assert_true(v.is(step, ok), tostring(ok) .. " is a multiple of 0.1")
        end
        assert_true(0.3 % 0.1 ~= 0, "the case % alone gets wrong")
    end)

    it("still rejects values between steps", function()
        local step = v.pipe(v.number(), v.multiple_of(0.1))
        assert_false(v.is(step, 0.15))
        assert_false(v.is(step, 0.31))
        local quarter = v.pipe(v.number(), v.multiple_of(0.25))
        assert_true(v.is(quarter, 0.75))
        assert_false(v.is(quarter, 0.8))
    end)

    it("keeps exact integer behaviour, large values included", function()
        local m = v.pipe(v.integer(), v.multiple_of(5))
        assert_true(v.is(m, 0))
        assert_true(v.is(m, 1000000000))
        assert_false(v.is(m, 1000000001))
        assert_false(v.is(m, 7))
    end)

    it("reports the same issue shape as before", function()
        local r = v.safe_parse(v.pipe(v.number(), v.multiple_of(0.5)), 0.7)
        assert_false(r.success)
        assert_equal(r.issues[1].type, "multiple_of")
    end)
end)
