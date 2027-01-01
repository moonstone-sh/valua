# Valua — Valibot-Inspired Modular Schema Validation for Lua

> Documentation map: [`docs/README.md`](docs/README.md) · contributor guidance:
> [`AGENTS.md`](AGENTS.md)

**Valua** is a modular, zero-dependency schema validation library for Lua inspired by [Valibot](https://valibot.dev). It brings composable validation actions, structured error reporting, a strictly decomposed module graph, Standard Schema v1 conformance, and an in-memory LuaLS static type compiler to Lua.

The pure-Lua runtime supports Lua 5.1–5.5 and LuaJIT 2.1. Moonstone publishes
one portable executable artifact per Valua version; it does not require a separate
Valua release for each Lua ABI. See [runtime compatibility](docs/COMPATIBILITY.md)
and the [benchmark protocol](benchmarks/README.md).

---

## 1. Quick Start

### Installation

```sh
moon add moonstone/valua
```

### Basic Usage

```lua
local v = require("valua")

local UserSchema = v.object({
    name = v.pipe(
        v.string(),
        v.non_empty(),
        v.min_length(2)
    ),
    age = v.integer(),
    role = v.picklist({ "admin", "user" }),
    profile = v.object({
        bio = v.optional(v.string()),
    }),
})

local result = v.safe_parse(UserSchema, {
    name = "Max",
    age = 24,
    role = "admin",
    profile = {},
})

if result.success then
    print("Welcome, " .. result.output.name)
else
    for _, issue in ipairs(result.issues) do
        print("Error at " .. issue.path .. ": " .. issue.message)
    end
end
```

---

## 2. Key Features

- **Valibot-Style Functional Composition:** Modular schemas and actions (`v.pipe(v.string(), v.min_length(3))`).
- **Standard Schema v1 Interoperability:** Every schema implements the `~standard` validation contract (`validate(value, options?) -> { value } | { issues }`).
- **One Primitive Per File Architecture:** Extreme modularity — deep imports (`require("valua.schemas.string")`) work without loading the root namespace.
- **Decoupled Architecture:** One primitive per file, clean dependency boundaries, zero runtime registration, and zero global side effects.
- **Structured Error Pathing:** Issues retain structured paths (`{ { key = "profile" } }`) formatted on demand.
- **LuaLS Automatic Type Inference:** Includes an in-memory AST analyzer and LuaCATS emitter (`tooling/luals/`) that synthesizes IDE class annotations and generic schema bindings without mutating files on disk.

---

## 3. LuaLS IDE Plugin — Automatic Type Inference

Valua includes a language server plugin for [LuaLS](https://github.com/LuaLS/lua-language-server). It analyzes schema declarations in memory and synthesizes precise LuaCATS `---@class` structures and `valua.BaseSchema<I, O>` annotations without modifying files on disk.

### Project-level `.luarc.json` (Recommended)

After installing Valua, let its CLI update the project configuration:

```sh
moon exec -- valua init --config ./.luarc.json --yes
```

The command reads the active Moonstone runtime, preserves JSONC comments and existing plugins, migrates a legacy string plugin setting to an array when needed, and is idempotent. Omit `--config` to use the project-root `.luarc.json`; use it when the configuration lives elsewhere.

### Manual `.luarc.json` configuration

If you configure LuaLS yourself, both the LuaLS runtime version and the Moonstone Lua directory must match your selected interpreter ABI/version. The values below are for Lua 5.4 only. For another runtime, change **both** `runtime.version` and every `share/lua/5.4` path to the corresponding values from your project's Moonstone environment. LuaJIT in particular uses its own LuaLS runtime label and ABI directory; prefer the command above if unsure.

```json
{
  "runtime": {
    "version": "Lua 5.4",
    "plugin": [
      ".moonstone/env/share/lua/5.4/valua/tooling/luals/plugin.lua"
    ]
  },
  "workspace": {
    "library": [
      ".moonstone/env/share/lua/5.4"
    ]
  }
}
```

### Option 2: Neovim (`nvim-lspconfig`)

```lua
require("lspconfig").lua_ls.setup({
  settings = {
    Lua = {
      runtime = {
        version = "Lua 5.4",
        plugin = vim.fn.getcwd() .. "/.moonstone/env/share/lua/5.4/valua/tooling/luals/plugin.lua",
      },
      workspace = {
        library = {
          vim.fn.getcwd() .. "/.moonstone/env/share/lua/5.4",
        },
      },
    },
  },
})
```

### Option 3: VS Code (`.vscode/settings.json`)

```json
{
  "Lua.runtime.version": "Lua 5.4",
  "Lua.runtime.plugin": ".moonstone/env/share/lua/5.4/valua/tooling/luals/plugin.lua",
  "Lua.workspace.library": [
    "${workspaceFolder}/.moonstone/env/share/lua/5.4"
  ]
}
```

---

## 4. Standard Schema v1 Interoperability

Valua implements the [Standard Schema v1](https://standardschema.dev) interface for ecosystem-wide validator interoperability:

```lua
local standard = UserSchema["~standard"]
assert(standard.version == 1)
assert(standard.vendor == "valua")

local res = standard.validate(payload)
if res.issues then
    for _, issue in ipairs(res.issues) do
        print(issue.message)
    end
else
    print("User authenticated:", res.value.name)
end
```

---

## 5. Explicit Contract Exports

Use `v.contracts` when a schema is a serialized boundary shared with another
runtime. The `exports` table is intentionally the complete public surface:
Valua does not scan modules or treat every `v.alias()` as public API.

```lua
local v = require("valua")

return v.contracts({
    namespace = "todo",
    exports = {
        CreateTodo = v.export("CreateTodo", v.object({
            title = v.pipe(v.string(), v.non_empty()),
        })),
        Todo = v.export("Todo", v.object({
            id = v.integer(),
            title = v.string(),
            done = v.optional(v.boolean()),
        })),
    },
})
```

`v.export(name, schema)` is the primitive: an explicitly named, serialized
value type. Normal schemas use that one shape for both input and output;
separate input/output is reserved for a real transforming adapter.

For no runtime call at all, use namespaced comments and return the named
schemas. The second name links the public contract name to its local schema for
LuaLS as well as the build:

```lua
---@valua-contract-namespace todo
---@valua-contract Todo TodoSchema
local TodoSchema = v.object({ id = v.integer(), title = v.string() })

return { Todo = TodoSchema }
```

`valua contract build` reads these directives at build time, checks that each
public name is returned, and evaluates only the module needed to reflect its
schemas. Valua's LuaLS plugin treats `---@valua-contract Todo TodoSchema` as a
synthetic `---@alias Todo …`, so hovers, completions, and `safe_parse` results
retain the contract type without a runtime call. LuaLS itself does not need to
understand the custom tag. Comments do not affect runtime execution. A future
Ballad/Vite transform may erase `v.export()` calls too; today it is already an
identity function.

`v.contract_typescript.render(bundle)` produces deterministic TypeScript types
for every export in key order. It is a deliberately narrow first boundary:
opaque checks, transforms, `nil`, non-string records, unresolved lazy schemas,
and recursion fail instead of being silently weakened. A later contract compiler
will add atomic file output, manifests, JSON Schema bundles, Bun adapters, and
Meteorite/OpenAPI composition around this same explicit export shape.

Put the declaration in an explicit `contracts.lua` module and invoke it from a
Bun/Vite prebuild step:

```sh
moon exec -- valua contract build \
  --input contracts.lua \
  --typescript js/src/generated/contracts.d.ts \
  --json-schema .contracts/contracts.json
```

The command evaluates only that named module, writes both artifacts atomically,
and reports whether either generated file changed.

---

## 6. Architecture & Type System

Valua keeps value-producing work in Lua APIs and offers two forms of tooling
metadata. `v.alias(name, schema)` is the general ordinary-Lua form;
`---@valua-alias Name Schema` is its zero-runtime shorthand. At a serialized
boundary, use the more specific `---@valua-contract Name Schema`: it is also
recognized by the contract builder. Standard Schema interoperability and deep
modular exports remain runtime concerns.

```mermaid
flowchart TD
    schema["v.object({ ... })"] --> analyzer["Valua Schema AST Analyzer"]
    analyzer --> type_ir["Type Intermediate Representation (IR)"]
    type_ir --> cats["LuaCATS Synthetic Classes"]
    cats --> base_schema["BaseSchema<Input, Output>"]
    base_schema --> luals["LuaLS Generic Propagation"]
    luals --> parse["v.parse() → Output"]
    luals --> safe_parse["v.safe_parse() → SafeParseResult<Output>"]

    classDef source fill:#1d4ed8,stroke:#93c5fd,color:#eff6ff
    classDef plan fill:#7c3aed,stroke:#c4b5fd,color:#f5f3ff
    classDef product fill:#047857,stroke:#6ee7b7,color:#ecfdf5
    classDef effect fill:#b45309,stroke:#fcd34d,color:#fffbeb
    class schema source
    class analyzer,type_ir plan
    class cats,base_schema product
    class luals,parse,safe_parse effect
```

- **Runtime Execution:** Pure Lua tables and closures with zero global state. `v.assume` remains an identity function because it participates in value flow. `v.alias` returns its schema unchanged and has negligible runtime cost.
- **Alias Declarations:** `v.alias("User", UserSchema)` is the canonical, discoverable form. A Valua-aware production optimizer may erase this standalone identity call; `---@valua-alias User UserSchema` is the equivalent comment shorthand.
- **Type Propagation:** `v.safe_parse` produces `valua.SafeParseResult<O>`: success has `success = true` and `output = O`; failure has `success = false` and `issues = Issue[]`. `v.parse` returns non-nullable `O` directly.
- **Zero-Copy Standard Schema:** Native issues already satisfy the `{ message, path = { { key } } }` contract, enabling zero-copy standard validation results.

---

## 7. Decoupled Module Architecture & Deep Imports

Valua's dependency graph is architecturally decomposed: every primitive lives in its own file with minimal core dependencies and zero global side effects. You can import individual primitives directly without loading the root module table, making codebases clean and keeping future module bundling and dead-code elimination straightforward:

```lua
local string = require("valua.schemas.string")
local min_length = require("valua.actions.min_length")
local pipe = require("valua.methods.pipe")
local parse = require("valua.methods.parse")

local schema = pipe(string(), min_length(3))
local value = parse(schema, "hello")
```

---

## 8. Available Primitives

### Schemas
`any`, `unknown`, `never`, `nil_`, `boolean`, `number`, `integer`, `string`, `literal`, `picklist`, `array`, `tuple`, `object`, `loose_object`, `strict_object`, `record`, `union`, `optional`, `lazy`, `custom`.

### Actions & Pipelines
- `v.non_empty()`, `v.length(n)`, `v.min_length(n)`, `v.max_length(n)`
- `v.min_value(n)`, `v.max_value(n)`, `v.multiple_of(n)`
- `v.starts_with(str)`, `v.ends_with(str)`, `v.pattern(lua_pattern)`
- `v.check(predicate, message)`: Custom validation rule.
- `v.transform(fn)`: Transforms parsed values into a new output representation (e.g. `v.pipe(v.string(), v.transform(tonumber))` $\rightarrow$ `BaseSchema<string, number>`).

### Methods
- `v.pipe(schema, ...actions)`: Composes a base schema with validation/transformation stages.
- `v.parse(schema, input, opts?)`: Parses and validates input, throwing `ValidationError` on failure.
- `v.safe_parse(schema, input, opts?)`: Parses input returning `{ success = true, output = val }` or `{ success = false, issues = [...] }`.
- `v.safe_parse(schema, input, { abort_early = true })`: Stops after the first issue when complete diagnostics are unnecessary.
- `v.is(schema, input)`: Fast boolean check.
- `v.alias(name, schema)`: Declares a reusable LuaLS output alias and returns `schema` unchanged.
- `v.assume(schema, value)`: Unchecked type assertion returning `value` typed as the schema output type without runtime validation.

---

## 9. Static Typing Helpers (`v.alias` & `v.assume`)

Valua provides two explicit helpers to bridge runtime schemas with static annotations:

```lua
local UserSchema = v.object({
    name = v.string(),
    age = v.integer(),
})

-- 1. Reusable Type Alias (canonical, ordinary Lua)
v.alias("User", UserSchema)

-- `v.safe_parse(UserSchema, value)` is synthesized as
-- `valua.SafeParseResult<User>` by the LuaLS plugin.
-- Inside `if result.success`, `result.output` is a non-optional User.

`v.alias(Name, Schema)` has no validation semantics: it returns the exact same
schema and is deliberately written as a standalone declaration. A future
Valua-aware optimizer can erase that statement trivially. If a codebase prefers
comment-only metadata, `---@valua-alias Name Schema` is an equivalent optional
tooling shorthand and has zero runtime cost.

---@param user User
local function greet(user)
    print(user.name)
end

-- 2. Unchecked Type Assertion
-- Asserts that an existing runtime value satisfies the schema output type without validation.
local trusted_user = v.assume(UserSchema, cache:get("user"))
```

> **Warning on `v.assume`:** `v.assume` performs **zero runtime validation or transformation** (identity cost). It is designed strictly for trusted/internal boundaries. Use `v.parse` or `v.safe_parse` for untrusted inputs.

---

## 10. Testing & Benchmarking

Run tests:
```bash
moon exec -- lua tests/runner.lua
```

Run benchmarks:
```bash
moon exec -- lua benchmarks/bench.lua
```

## Working from source with Moonstone Next

```sh
moon sync
moon run tests/runner.lua
moon exec -- ballad play partiture.lua
```
