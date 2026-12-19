-- Add src to package.path
package.path = "src/?.lua;src/?/init.lua;" .. package.path

local passed = 0
local failed = 0
local errors = {}

local current_suite = ""

function describe(name, fn)
    current_suite = name
    print("\n--- " .. name .. " ---")
    fn()
end

function it(name, fn)
    local ok, err = pcall(fn)
    if ok then
        passed = passed + 1
        print("  ✓ " .. name)
    else
        failed = failed + 1
        print("  ✗ " .. name)
        table.insert(errors, "[" .. current_suite .. "] " .. name .. ":\n    " .. tostring(err))
    end
end

function assert_equal(actual, expected, msg)
    if actual ~= expected then
        error((msg or "Assertion failed") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
    end
end

function assert_true(cond, msg)
    if not cond then
        error(msg or "Expected true, got false/nil", 2)
    end
end

function assert_false(cond, msg)
    if cond then
        error(msg or "Expected false, got true", 2)
    end
end

function execute_success(...)
    local ok, _, code = ...

    if ok == true then
        return true
    end

    if type(ok) == "number" then
        return ok == 0
    end

    return code == 0
end

-- Run all spec files
local specs = {
    "tests.schemas.primitives_spec",
    "tests.schemas.object_spec",
    "tests.schemas.union_spec",
    "tests.actions.actions_spec",
    "tests.actions.multiple_of_decimal_spec",
    "tests.schemas.picklist_labels_spec",
    "tests.methods.methods_spec",
    "tests.methods.alias_spec",
    "tests.methods.assume_spec",
    "tests.integration.integration_spec",
    "tests.integration.standard_schema_acceptance_spec",
    "tests.tooling.tooling_spec",
    "tests.tooling.capabilities_spec",
    "tests.tooling.naming_spec",
    "tests.tooling.enhanced_parser_spec",
    "tests.tooling.alias_tooling_spec",
    "tests.tooling.assume_tooling_spec",
    "tests.tooling.lsp_integration_spec",
    "tests.tooling.lsp_jsonrpc_integration_spec",
    "tests.modularity_spec",
    "tests.standard_schema.presence_spec",
    "tests.standard_schema.version_spec",
    "tests.standard_schema.vendor_spec",
    "tests.standard_schema.primitive_success_spec",
    "tests.standard_schema.primitive_failure_spec",
    "tests.standard_schema.object_success_spec",
    "tests.standard_schema.object_failure_spec",
    "tests.standard_schema.nested_path_spec",
    "tests.standard_schema.array_path_spec",
    "tests.standard_schema.transformed_output_spec",
    "tests.standard_schema.pipe_spec",
    "tests.standard_schema.optional_spec",
    "tests.standard_schema.union_spec",
    "tests.standard_schema.lazy_spec",
    "tests.standard_schema.custom_spec",
    "tests.standard_schema.library_options_spec",
    "tests.standard_schema.deep_import_spec",
    "tests.standard_schema.native_equivalence_spec",
    "tests.reflection.primitives_spec",
    "tests.reflection.composition_spec",
    "tests.reflection.constraints_spec",
    "tests.reflection.reuse_cycles_spec",
    "tests.reflection.metadata_spec",
    "tests.reflection.json_schema_spec",
    "tests.reflection.cadence_spike_spec",
    "tests.reflection.meteorite_spike_spec",
    "tests.reflection.visitor_spec",
    "tests.reflection.hardened_contracts_spec",
    "tests.contracts.typescript_spec",
    "tests.contracts.directives_spec",
}

-- The runtime-compatibility matrix deliberately tests Valua without Moonstone
-- development dependencies. Alter-backed CLI integration belongs to the
-- Moonstone-aware suite, where both packages are installed.
local has_alter = pcall(require, "alter")
local has_alter_jsonc = pcall(require, "alter_jsonc")
if has_alter and has_alter_jsonc then
    table.insert(specs, 10, "tests.cli.init_spec")
end

for _, spec_mod in ipairs(specs) do
    require(spec_mod)
end

print("\n=========================================")
print(string.format("Test Results: %d Passed, %d Failed", passed, failed))
print("=========================================")

if failed > 0 then
    print("\nFailures:")
    for _, err in ipairs(errors) do
        print(err)
    end
    os.exit(1)
else
    print("All tests passed successfully!")
    os.exit(0)
end
