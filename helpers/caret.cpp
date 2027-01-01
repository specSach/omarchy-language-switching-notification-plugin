// Optional read-only bridge for Wayland text-input clients without AT-SPI.
// No event hooks: inspect only the focused surface's rectangle on request.
#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/desktop/view/WLSurface.hpp>
#include <hyprland/src/managers/SeatManager.hpp>
#include <hyprland/src/managers/SessionLockManager.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/ipc/s1/S1.hpp>
#include <cmath>
#include <format>

namespace {
using namespace IPC::Socket1;
SP<SCommand> command;

SResponse caret(const SRequest&) {
    if (!g_pInputManager || !g_pSeatManager || !g_pSessionLockManager || g_pSessionLockManager->isSessionLocked())
        return "{}";
    auto* text = g_pInputManager->m_relay.getFocusedTextInput();
    if (!text || !text->isEnabled() || !text->hasCursorRectangle())
        return "{}";
    const auto focused = text->focusedSurface();
    if (!focused || focused != g_pSeatManager->m_state.keyboardFocus.lock())
        return "{}";
    const auto surface = Desktop::View::CWLSurface::fromResource(focused);
    if (!surface)
        return "{}";
    const auto box = surface->getSurfaceBoxGlobal();
    const auto rect = text->cursorBox();
    if (!box || rect.h < 1 || rect.h > 500 || rect.x < 0 || rect.x > box->w || rect.y < 0 || rect.y > box->h)
        return "{}";
    return std::format(R"({{"x":{},"y":{},"h":{}}})", std::lround(box->x + rect.x),
                       std::lround(box->y + rect.y), std::lround(rect.h));
}
}

APICALL EXPORT std::string PLUGIN_API_VERSION() { return HYPRLAND_API_VERSION; }

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    if (std::string(__hyprland_api_get_hash()) != __hyprland_api_get_client_hash())
        throw std::runtime_error("Rebuild Language OSD_nt caret bridge for the running Hyprland");
    command = HyprlandAPI::registerHyprCtlCommand(handle, {"language-nt-caret", COMMAND_MATCH_EXACT, caret});
    return {"language-nt-caret", "Focused text-input geometry", "specSach", "2.1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() { command.reset(); }
