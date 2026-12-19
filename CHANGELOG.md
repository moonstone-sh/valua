# Changelog

## Unreleased

- `v.picklist(options, { labels = { [option] = "Label" }, message = ... })`:
  human-facing option labels. Validation is unchanged (a label is not a
  value); `v.inspect` exposes `node.labels` and JSON Schema export adds
  `x-labels` in option order. A string second argument is still the custom
  message.
- `v.multiple_of` accepts decimal factors: `0.3` is now a multiple of `0.1`
  (the check allows 1e-9 steps of floating-point error, or a few ulps for very
  large quotients). Exact integer behaviour is unchanged.

## 0.2.7

- Route the `valua init` CLI through Clingy v0.2 while preserving help and usage behavior.

## 0.2.6

Migrated CLI argument routing and command dispatch to `moonstone/clingy`, integrating declarative options, flags, and help formatting.

## 0.2.1


Restores `v.alias(name, schema)` as the canonical separate-statement alias
declaration. It returns the schema unchanged at runtime and is recognized by
the LuaLS plugin; `---@valua-alias Name Schema` remains an optional zero-runtime
shorthand.

## 0.2.0

Breaking change: `v.alias` is no longer a runtime or deep-import API. Use the
tooling-only directive `---@valua-alias Name SchemaName` after declaring a
schema. The LuaLS plugin emits the corresponding LuaCATS alias without adding
runtime work or dependencies.

`v.assume` remains a runtime identity utility. `SafeParseResult` now exposes a
discriminated success/failure type to LuaLS, so `output` is non-optional after
checking `result.success`.
