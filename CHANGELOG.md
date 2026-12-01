# Changelog

## [0.7.1] - 2026-12-01

### Changed

- Use Map membership for resource projection, return compatibility early for
  equal validated resource surfaces, and reuse one canonical surface encoding
  during resource-contract validation.
- Keep public APIs, adapter/contract bytes and diagnostics unchanged; only the
  generator manifest version advances.

### Validation

- Native: 199/199 tests; JavaScript and wasm-gc: 162/162 tests each.
- Python benchmark corpus unit tests: 19 passed, 1 skipped because PowerShell 7
  is unavailable on this host.
- Alternating A/B measured -6.6% for 128 memory exports, -10.6% for 512 memory
  exports, -3.9% for 512 function exports and -0.9% for 128 memory exports.

## [0.7.0] - 2026-12-01

### Added

- Generated resource adapters support shared memory32 and non-shared memory64
  with 65,536-byte pages, including matching Wasm import probes and Node/Chromium
  positive and negative tests.
- Reproducible `resources-memory64` and `resources-shared-memory` fixtures with
  imported, re-exported, and defined memories.

### Changed

- Precompute imported function type indices and use maps for reachable-type and
  emitted-ID membership while preserving canonical order and diagnostics.
- Run the resource E2E gate on PowerShell 5.1 as well as PowerShell 7.
- Pin the verification and release toolchains to `moonc v1.0.0-rc1+3c0520448`
  (`moon` / `moonrun 0.1.20261126`), including updated Linux/Windows archive
  and installer checksums.
- Regenerate the Wasm fixtures and oracle text for the new compiler; only the
  embedded `processed-by` producer string changes, `abiSha256` is unchanged.
- Refresh the expected fixture hashes in `scripts/verify-spike.ps1` and the
  machine-checked report example in `docs/report-schema.md`.

## [0.6.1] - 2026-11-18

### Changed

- Pin the verification and release toolchains to `moonc v0.10.20+65efd5b93`
  (`moon` / `moonrun 0.1.20261104`), including Linux/Windows archive checksums.
- Migrate 63 `} derive(...)` declarations to `#derive(...)` so the
  `--deny-warn` library gates no longer treat `deprecated_syntax` as an error.
- Regenerate Wasm fixtures, oracle text, expected hashes, the machine-checked
  report example, and vendored parser provenance for the new compiler.
- Fix test isolation: `cleanup_generation_test_directory` now removes the
  scratch `notes.txt`, so a failed assertion cannot poison later runs.
- Record the compatibility check in `docs/TOOLCHAIN-COMPATIBILITY.md`.

## [0.6.0] - 2026-09-29

### Added

- Separate 2,048-type parsing capacity from the 1,024-type canonicalization
  budget, skipping private type equivalence when the public boundary needs none.
- An internal Apache-2.0 parser adapted from `wasm_core@0.14.0`, including
  singleton-recursive and iterative-expression fixes, source provenance, and
  256-frame depth regression cases.
- A package consumer gate using `moon package`, an isolated local registry, and
  a fresh `MOON_HOME` to exercise real downstream installation and execution.
- Alternating paired benchmarks and a rebuilt large compiler-artifact gate.
- Checked Wasm parsing and verification entrypoints with structural budgets,
  expanded-local and public-signature limits, and explicit policy errors.
- Deterministic scale benchmarks with native process timing, output checks,
  exact executable/corpus identities, and Windows peak working-set observations.
- Chromium resource-adapter tests and a compiled MoonBit pricing consumer that
  checks an ABI upgrade before strict TypeScript/Node host execution.

### Changed

- **Source API migration:** `parse_artifact` raises the project-owned
  `ArtifactError` instead of upstream `ParserError`. Parser diagnostic text is
  retained in `InvalidArtifact(detail)`, whose `Show` output adds
  `invalid artifact: `. Callers must update typed error handling and any
  comparisons of rendered errors; unchanged `types.Module` identity does not
  imply source compatibility for the error API.
- Both raw and checked parsing use the bundled internal parser. Normal
  `moon update` / `moon check` setup no longer applies patches to `.mooncakes`;
  the old diffs remain as history. The pinned `wasm_core@0.14.0` types dependency
  remains in use.
- Bound CLI file reads and generated output sizes; preserve input I/O versus
  limit/decoding diagnostics and avoid copying the entire input payload.
- Reuse a parsed module in resource-aware commands and render/hash the final
  resource adapter once, preserving supported output bytes.
- Execute JS and Wasm-GC library tests in the existing verification gate.
- Remove dead branches, private wrappers, duplicate dependency/browser setup,
  and repeated runner configuration; reuse existing aggregate and heap-type
  helpers while retaining regression assertions and parser provenance checks.

### Notes

- The new default input policies reject some valid large/deep Wasm inputs.
  See [input limits](docs/input-limits.md) for exact budgets and trusted-input
  API boundaries.
- Regenerate adapters into a new directory after upgrading. `--update` requires
  the exact current generator manifest version and cannot update older outputs.
- See the [API migration guide](docs/library-api.md#parser-distribution-and-error-migration)
  before upgrading from `0.5.1`. Historical benchmark and CI results retain
  their original version and commit identities; publication availability is
  listed on [Mooncakes](https://mooncakes.io/docs/0717lee/moonhostabi) and
  [GitHub releases](https://github.com/0717lee/moonhostabi/releases).

## [0.5.1] - 2026-09-27

### Fixed

- Preserve opaque resource JSON semantics, including nested `__proto__` keys,
  when generating caller-guarded TypeScript adapters.
- Publish validated release archives without overwriting a destination created
  after preflight, and track rollback before post-publication checks.
- Keep concurrent `generate --update` failures as structured JSON by checking
  owned directory entries with a quiet, single-pass native scan.

### Changed

- Strengthen canonicalization and invalid-resource regression tests with
  independent expected values, input permutations, and matching fingerprints.
- Remove redundant compilation, JSON parsing, sorting, duplicate CLI coverage,
  and unused private verification plumbing without changing public APIs.

## [0.5.0] - 2026-09-20

### Added

- Resource surface and lockfile v4 with resolved tag parameter/result types,
  imported and exported resource declarations, and re-export handling.
- `resource-lock-v4` and `resource-contract` commands; the latter emits resource
  contract v5 from the compiled artifact.
- Resource comparison report v1 with per-field changes, classifications,
  recommendations, and JSON, text, or Markdown output.
- Artifact-bound resource adapters with typed imports/exports, SHA-256 checks,
  and Wasm type probes for memory, table, global, and tag bindings. Both generated
  instantiation entrypoints run the checks.
- Reproducible resource fixtures and a Node.js/TypeScript E2E gate in
  `scripts/verify-resources.ps1`.

### Changed

- `resource-verify` accepts legacy v3 and new v4 locks. Legacy tag indices and
  unresolved metadata return `unknown` with exit code `3` and require a new lock.
- `generate --resource-contract` validates contract v5 against the artifact;
  legacy v4 contracts can be lifted only when they have no tags or unresolved
  type evidence. Invalid or unsupported resource generation fails closed.
- Resource-aware output directories reject `--update`; regenerate into a fresh
  directory with an explicit resource contract.

### Notes

- Use `0717lee/moonhostabi@0.5.0` for these APIs; they are not included in the
  `0.4.1` package. Check the
  [GitHub releases](https://github.com/0717lee/moonhostabi/releases) and
  [Mooncakes package](https://mooncakes.io/docs/0717lee/moonhostabi) for publication
  status.
- Resource generation supports non-shared memory32 with 65,536-byte pages,
  table32 with `funcref`/`externref` elements, and scalar/`externref` globals and
  tag parameters. Analysis can record more types than generation supports.
- The function-only `verify` report and default generation path keep their
  existing behavior. See the [resource protocol](docs/resource-protocol.md) for
  the separate resource versions and runtime requirements.

## [0.1.1] - 2026-09-07

### Added

- Compiled MoonBit Wasm-GC imports/exports and recursive type projection.
- Canonical ABI lockfiles with stable fingerprints.
- Semantic compatibility reports with stable diagnostics and exit codes.
- Strict TypeScript/ESM adapter and contract manifest generation.
- Deterministic reproduction bundles and platform release package checks.
- Linux/Windows verification, Node/Chromium boundary tests, and a judge demo.

### Notes

- The default JavaScript adapter supports function imports/exports. Unsupported
  tables, memories, globals, tags, typed GC transport, and `v128` values fail
  closed and remain explicit follow-up scope.
- `Milky2018/wasm_core@0.14.0` is pinned with a guarded compatibility patch;
  upstream tracking is in [wasmoon#512](https://github.com/Milky2018/wasmoon/issues/512).

## [0.1.0] - 2026-09-04

Initial public development baseline for the MoonHostABI toolchain.
