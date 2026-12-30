#include "flutter_window.h"

#include <dwmapi.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <optional>

#include "flutter/generated_plugin_registrant.h"

// Redefined in case the developer's machine has a Windows SDK older than
// version 10.0.22000.0, as in win32_window.cpp.
#ifndef DWMWA_USE_IMMERSIVE_DARK_MODE
#define DWMWA_USE_IMMERSIVE_DARK_MODE 20
#endif

namespace {

// F11: smallest client area (the part Flutter draws, without title bar and
// borders), in logical pixels. At this size the three price cards and the
// currency picker fit without scrolling; see docs/ARCHITECTURE.md section 7.
// The widget and integration tests of F11, and the integration test of F12,
// read these two lines by regex: start each at the first column, keep each
// on one line with nothing after the semicolon, and do not repeat either
// of them.
constexpr int kMinClientWidth = 350;
constexpr int kMinClientHeight = 470;

// Converts logical pixels to physical pixels at |dpi|, rounding up.
LONG ToPhysical(int logical, UINT dpi) {
  return static_cast<LONG>(
      (logical * dpi + USER_DEFAULT_SCREEN_DPI - 1) / USER_DEFAULT_SCREEN_DPI);
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());

  // F14: the app says whether its title bar is dark or light; see
  // lib/core/platform/title_bar.dart. The handler stays with the messenger of
  // the engine after |title_bar| goes away.
  flutter::MethodChannel<> title_bar(
      flutter_controller_->engine()->messenger(), "bitcoin_ticker/title_bar",
      &flutter::StandardMethodCodec::GetInstance());
  title_bar.SetMethodCallHandler([this](const auto& call, auto result) {
    const auto* dark = std::get_if<bool>(call.arguments());
    if (call.method_name() != "setDark" || !dark) {
      result->NotImplemented();
      return;
    }
    // BOOL, 4 bytes: Windows refuses a bool without saying so. The HRESULT is
    // ignored: a window that does not take it keeps the title bar it has.
    BOOL value = *dark ? TRUE : FALSE;
    DwmSetWindowAttribute(GetHandle(), DWMWA_USE_IMMERSIVE_DARK_MODE, &value,
                          sizeof(value));
    result->Success();
  });

  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
    case WM_DWMCOLORIZATIONCOLORCHANGED:
      // The base class would set the title bar back to the mode of Windows,
      // over the Light or Dark the app asked for (F14).
      return 0;
    case WM_GETMINMAXINFO: {
      // Sent before every resize (drag, snap, SetWindowPos, DPI change), so
      // the limit follows the DPI of the monitor the window is on.
      UINT dpi = FlutterDesktopGetDpiForHWND(hwnd);
      RECT frame = {0, 0, ToPhysical(kMinClientWidth, dpi),
                    ToPhysical(kMinClientHeight, dpi)};
      AdjustWindowRectExForDpi(
          &frame, static_cast<DWORD>(GetWindowLongPtr(hwnd, GWL_STYLE)),
          FALSE, static_cast<DWORD>(GetWindowLongPtr(hwnd, GWL_EXSTYLE)),
          dpi);
      auto* info = reinterpret_cast<MINMAXINFO*>(lparam);
      info->ptMinTrackSize.x = frame.right - frame.left;
      info->ptMinTrackSize.y = frame.bottom - frame.top;
      return 0;
    }
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
