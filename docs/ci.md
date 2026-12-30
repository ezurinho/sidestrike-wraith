# Continuous integration

The workflow YAML is kept at `docs/ci-workflow.yml` (a copy of the intended
`.github/workflows/ci.yml`) until the repository token has GitHub `workflow`
scope; once copied there it runs the local check suite on GitHub Actions for
every push and pull request.

## Runner and tools

- Runner: `windows-latest`, Python 3.12 via `actions/setup-python@v5`.
- Python dependency: `luaparser` only (`tests/check.py` requires it; the other
  tools use the standard library).
- Luau CLI: official release `0.751` from
  `https://github.com/luau-lang/luau/releases/download/0.751/luau-windows.zip`.
  The workflow extracts `luau.exe` and `luau-compile.exe` into `tools/`.
- The workflow exports both `LUAU_BIN` (`tests/check.py`, `tools/func_test.py`,
  `tools/ui_mount.py`) and `LUAU_EXE` (`tools/run_harness.py`) pointing at
  `tools\luau.exe`. `tests/check.py` resolves `luau-compile.exe` beside it.

## Line endings

`tests/check.py` and `tools/func_test.py` hash `sidestrike.luau` bytes against
the loader pin, while `loader.luau` stores LF. Windows Git defaults can check
the file out as CRLF and break the hash without any code change. The workflow
therefore sets `core.autocrlf false` and runs `git checkout-index --force
--all` before the checks so the files match the repository blobs byte for
byte. Do not remove that step without adding a `.gitattributes` rule instead.

## Commands

The workflow runs these from the repository root, in order, and fails on the
first non-zero exit:

1. `python tests/check.py` - parse, compile, version/pin, feature needles,
   `func_test.py`, `ui_mount.py`, `match_sim.py --smoke`.
2. `python tools/run_harness.py` - offline controller harness.
3. `python tests/test_match_sim.py` - match simulator physics tests.
