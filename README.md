# UI

The executor panel. Pure UI: it draws widgets and calls back into the host.

## Contract

The library does **not** contain this file. At spawn it reads
`files/gloop/workspace/ui.lua` (falling back to `files/gloop/ui.lua`) and runs
it as a normal chunk in the executor env. If neither file exists it runs a tiny
loader that fetches the URL in `ui.cfg`, if that file exists.

So: editing `ui.lua` and re-running the panel needs **no rebuild** of
`libgloop64_2746.so`.

## What may live here

- ScreenGui/Frame/TextButton construction, layout, animation, input.
- Calls to the surface the executor already installs: `loadstring`, `task`,
  `gethui`, `Instance.new`, `game`, `workspace`.
- Local state for the panel itself.

## What must NOT live here

- The session cookie, any auth token, any request that carries one.
- Module installs, hooks, `hookfunction`/`hookmetamethod`, patch logic.
- Detection-relevant strings: the executor's name, library names, marker
  paths. `identifyexecutor()` answers `unknown`/`0.0` unless
  `/data/local/tmp/gloop_ident_on` exists, and nothing here should contradict
  that.

The panel is parented to `gethui()` (CoreGui) and named `UiOverlay`, so a place
script cannot enumerate it. Do not move it to `PlayerGui`.

## Publishing

```sh
sh ui/publish.sh                 # emulator-5554 by default
SERIAL=emulator-5556 sh ui/publish.sh
```

Restart the client (or wait for the next spawn) to pick the new file up.

## Files

| File | Purpose |
|---|---|
| `ui.lua` | the panel |
| `ui.cfg` | optional, first line = https URL to fetch the panel from when no local copy exists |
| `publish.sh` | push `ui.lua` to the device workspace |
