#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <cstdio>

#include "flutter_window.h"
#include "utils.h"
#include "windows_notifications.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();
  NormalizeWindowsNotificationArguments(command_line_arguments);
  if (command_line_arguments.empty() && ForwardWindowsTrayLaunch()) {
    ::CoUninitialize();
    return EXIT_SUCCESS;
  }
  if (ForwardWindowsNotificationActivation(command_line_arguments)) {
    ::CoUninitialize();
    return EXIT_SUCCESS;
  }

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"Rafft", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ShutdownWindowsNotifications();
  ::CoUninitialize();
  // The app has already shut down in order: WindowsExit saved its state and the
  // engine went with the window. Returning would now run the static destructors
  // of every plugin DLL after Windows has ended all other threads. The WebView
  // plugin releases its Direct3D device there, and an Intel driver then waits
  // for a dead thread for ever: an invisible process that holds one core and
  // keeps the installer from replacing files. End the process here instead.
  std::fflush(nullptr);
  ::TerminateProcess(::GetCurrentProcess(), EXIT_SUCCESS);
  return EXIT_SUCCESS;
}
