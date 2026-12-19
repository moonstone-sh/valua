local issue = require("valua.core.issue")
local dataset_lib = require("valua.core.dataset")

--- Tolerance for decimal factors: `0.3` is a multiple of `0.1` even though
--- `0.3 % 0.1` is not exactly 0 in binary floating point. The quotient may be
--- off a whole step by 1e-9 steps, or by a few ulps for very large quotients.
local EPSILON = 1e-9
local ULP = 2.220446049250313e-16

--- Whether `val` is a whole number of `factor`s, within that tolerance of the
--- quotient. Exact multiples (all integer cases) pass the `%` check first.
---@param val number
---@param factor number
---@return boolean
local function is_multiple(val, factor)
    if val % factor == 0 then return true end
    local q = val / factor
    local nearest = math.floor(q + 0.5)
    return math.abs(q - nearest) <= math.max(EPSILON, 4 * ULP * math.abs(q))
end

local function multiple_of(factor, custom_message)
    return {
        kind = "validation",
        type = "multiple_of",
        expects = "multiple of " .. tostring(factor),
        requirement = factor,
        message = custom_message,
        _run = function(dataset, _config)
            local val = dataset.value
            if type(val) == "number" and not is_multiple(val, factor) then
                local msg = custom_message or ("Expected multiple of " .. tostring(factor) .. ", received " .. tostring(val))
                if dataset_lib.fast_fail(dataset) then return dataset end
                dataset_lib.add_issue(dataset, issue.create({
                    kind = "validation",
                    type = "multiple_of",
                    message = msg,
                    expected = "multiple of " .. tostring(factor),
                    received = tostring(val),
                    path = dataset._path,
                    input = val,
                }))
            end
            return dataset
        end,
    }
end

return multiple_of
