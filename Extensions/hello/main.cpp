// tRoshan Hello: smallest useful REAPER extension.
// - Registers the action "tRoshan: Hello from C++" (command id _TROSHAN_HELLO; register it without the leading _).
// - Exports tRoshan_HelloExt() to ReaScript (Lua/EEL/Python) so tests can call it.
// Build/test: Extensions/ext test hello

#define REAPERAPI_IMPLEMENT
#define REAPERAPI_MINIMAL
#define REAPERAPI_WANT_ShowConsoleMsg
#define REAPERAPI_WANT_SetExtState
#define REAPERAPI_WANT_plugin_register
#include "reaper_plugin.h"
#include "reaper_plugin_functions.h"

#define HELLO_VERSION "0.1.0"

static int g_cmd = 0;

static const char *HelloExt() { return "tRoshan Hello " HELLO_VERSION; }

// ReaScript calls every exported function through this generic signature.
static void *HelloExt_vararg(void **, int) { return (void *)HelloExt(); }

static bool OnCommand(KbdSectionInfo *, int cmd, int, int, int, HWND)
{
  if (cmd != g_cmd) return false;
  ShowConsoleMsg("Hello from C++\n");
  SetExtState("tRoshan_Hello", "ran", "1", false);
  return true;
}

extern "C" REAPER_PLUGIN_DLL_EXPORT int REAPER_PLUGIN_ENTRYPOINT(
  REAPER_PLUGIN_HINSTANCE, reaper_plugin_info_t *rec)
{
  if (!rec) return 0; // unload: REAPER is quitting
  if (rec->caller_version != REAPER_PLUGIN_VERSION || REAPERAPI_LoadAPI(rec->GetFunc))
    return 0; // too old/new REAPER, or a function we need is missing

  custom_action_register_t act = { 0, "TROSHAN_HELLO", "tRoshan: Hello from C++", nullptr };
  g_cmd = plugin_register("custom_action", &act);
  plugin_register("hookcommand2", (void *)OnCommand);

  plugin_register("API_tRoshan_HelloExt", (void *)HelloExt);
  plugin_register("APIvararg_tRoshan_HelloExt", (void *)HelloExt_vararg);
  // return type \0 arg types \0 arg names \0 help
  plugin_register("APIdef_tRoshan_HelloExt",
    (void *)"const char*\0\0\0Returns the tRoshan Hello extension name and version.");
  return 1;
}
