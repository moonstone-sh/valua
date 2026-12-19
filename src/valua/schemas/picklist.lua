local issue = require("valua.core.issue")
local dataset_lib = require("valua.core.dataset")
local standard_schema = require("valua.core.standard_schema")

--- A value from a fixed list.
--- The second argument is a custom message (string) or an options table:
--- `{ message = string?, labels = { [option] = string }? }`. Labels are
--- human-facing names for the options (enum value labels); they never change
--- validation and are exposed by reflection (`node.labels`) and JSON Schema
--- export (`x-labels`).
---@param options (string|number)[]
---@param opts? string|{ message?: string, labels?: table<string|number, string> }
local function picklist(options, opts)
    local custom_message, labels
    if type(opts) == "table" then
        custom_message = opts.message
        labels = opts.labels
        if labels ~= nil and type(labels) ~= "table" then
            error("v.picklist labels must be a table of option -> label", 2)
        end
    else
        custom_message = opts
    end
    local allowed = {}
    local options_str_buf = {}
    for _, opt in ipairs(options) do
        allowed[opt] = true
        table.insert(options_str_buf, tostring(opt))
    end
    local expected_str = table.concat(options_str_buf, " | ")

    return standard_schema.attach({
        kind = "schema",
        type = "picklist",
        expects = expected_str,
        options = options,
        labels = labels,
        message = custom_message,
        _run = function(dataset, _config)
            if dataset.value ~= nil and allowed[dataset.value] then
                dataset.typed = true
            else
                local msg = custom_message or ("Expected picklist (" .. expected_str .. "), received " .. tostring(dataset.value))
                if dataset_lib.fast_fail(dataset) then return dataset end
                dataset_lib.add_issue(dataset, issue.create({
                    kind = "schema",
                    type = "picklist",
                    message = msg,
                    expected = expected_str,
                    received = tostring(dataset.value),
                    input = dataset.value,
                }))
            end
            return dataset
        end,
    })
end

return picklist
