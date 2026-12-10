# REAPER C++ extensions

Native extensions live here, one folder per extension. Everything is opt-in: the
toolchain and SDK are fetched the first time `ext` runs, so JSFX and Lua work never
pays for them.

```bash
Extensions/ext test hello          # build Linux .so, load it in headless REAPER, run hello/test.lua (~3s)
Extensions/ext build hello all     # Linux .so + Windows .dll into Extensions/build/ (git-ignored)
Extensions/ext new my_tool         # start a new extension from hello
```

Output is one line per step. A failed build prints only the compiler's error lines.

## What `ext` sets up

| Piece | Where | Cost |
|---|---|---|
| REAPER SDK headers (`reaper_plugin.h`, `reaper_plugin_functions.h`) | `~/.cache/reaper-ext-sdk/sdk` | first run, ~1s |
| SWELL headers + `swell-modstub-generic.cpp` from WDL | `~/.cache/reaper-ext-sdk/WDL/swell` | same fetch |
| Linux compiler | system `g++` | already installed |
| Windows cross compiler (mingw-w64) | apt, only for `build <name> win/all` | once per container, ~10s |

`ext setup --update` refetches the SDK from the upstream `main` branches.

## How an extension works

- REAPER loads every `reaper_*.dll` / `reaper_*.dylib` / `reaper_*.so` in its
  `UserPlugins` folder at startup and calls the exported `ReaperPluginEntry`. There is
  no unload or hot reload, so each change means a REAPER restart. The sandbox restarts
  REAPER on every `ext test`, which takes about 2 seconds.
- `rec->GetFunc` hands out every API function. `REAPERAPI_MINIMAL` plus
  `REAPERAPI_WANT_<name>` loads only the ones you use, which keeps builds under a second.
- `plugin_register` adds things to REAPER:
  - Actions: `custom_action` plus a `hookcommand2` callback. Register the id without
    the leading `_`; scripts look it up with `NamedCommandLookup("_ID")`.
  - Script functions: `API_`, `APIvararg_` and `APIdef_` together make a C++ function
    callable from Lua, EEL and Python. The tests call these.
  - Timers (`timer`), project hooks, control surfaces and more. See the comments in
    `reaper_plugin.h`.
- UI: Linux and macOS use SWELL, a Win32 API layer that REAPER provides. Linking
  `swell-modstub-generic.cpp` lets an extension call it. For new UI, ReaImGui can be
  used from C++ too (its `reaper_imgui_functions.h`), which matches the ImGui scripts.

## Platforms

- **Linux x86_64**: built with `g++` and tested in the headless REAPER sandbox.
- **Windows x64**: cross-built with mingw-w64. This is fine for the C API: actions,
  script functions, timers and hooks. REAPER's C++ class interfaces
  (`IReaperControlSurface`, `PCM_source`, ...) expect the MSVC ABI. An extension that
  subclasses those needs an MSVC or clang-cl build on Windows.
- **macOS**: needs Apple's SDK, which the cloud machine does not have. Build it on a Mac
  when we need it.

## Shipping through ReaPack (not used yet)

ReaPack installs extensions from a metapackage: a `.ext` file whose header points
at prebuilt binaries for each platform, for example:

```
// @description tRoshan Hello
// @version 0.1.0
// @author tRoshan
// @provides
//   [win64] reaper_troshan_hello-x64.dll https://github.com/thareeqroshan/ReaperStuff/releases/download/hello-v$version/$path
//   [linux64] reaper_troshan_hello-x86_64.so https://github.com/thareeqroshan/ReaperStuff/releases/download/hello-v$version/$path
```

`Extensions/` is in `.reapack-index.conf`'s ignore list, so nothing here is published
until a `.ext` file is added outside it on purpose.
