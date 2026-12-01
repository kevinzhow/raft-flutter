import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/system_proxy.dart' show SystemProxy;
import 'package:raft_updater/raft_updater.dart' show AppUpdater;

import 'app_root.dart';
import 'features/root_error_boundary.dart';
import 'platform/app_update.dart';
import 'platform/app_update_smoke.dart';
import 'platform/app_services.dart';
import 'platform/desktop_windows.dart';

void runRaftAppRoot(List<String> args, {DesktopWindows? desktopWindows}) {
  RootErrors.instance.install();
  WidgetsBinding.instance.deferFirstFrame();
  var firstFrameAllowed = false;
  void allowFirstFrame() {
    if (firstFrameAllowed) return;
    firstFrameAllowed = true;
    WidgetsBinding.instance.allowFirstFrame();
  }

  void releaseOnError() {
    if (RootErrors.instance.current != null) allowFirstFrame();
  }

  RootErrors.instance.addListener(releaseOnError);
  if (desktopWindows?.isChild == true) {
    runApp(
      RootErrorBoundary(
        child: RaftApp(
          initialLocation: desktopWindows!.initialLocation,
          onStartupReady: allowFirstFrame,
          services: AppServices.updatesDisabledForTestOrPreview(
            desktopWindows: desktopWindows,
          ),
        ),
      ),
    );
    unawaited(
      WidgetsBinding.instance.waitUntilFirstFrameRasterized.then(
        (_) => desktopWindows.frameReady(),
      ),
    );
    return;
  }
  final updateOrigin = updateOriginOverride();
  final appUpdate = AppUpdateService.forThisBuild(origin: updateOrigin);
  AppUpdater.instance.configureAppImage(
    httpClientFactory: (url) async {
      await SystemProxy.instance.ready(url);
      return SystemProxy.instance.createHttpClient();
    },
    origin: updateOrigin,
  );
  runApp(
    RootErrorBoundary(
      child: RaftApp(
        initialArguments: args,
        onStartupReady: allowFirstFrame,
        services: AppServices.withUpdates(
          appUpdate,
          desktopWindows: desktopWindows,
        ),
        ownsAppUpdate: true,
      ),
    ),
  );
  unawaited(
    WidgetsBinding.instance.waitUntilFirstFrameRasterized.then((_) async {
      await appUpdate.start();
      await runAppImageUpdateSmoke(
        appUpdate,
        AppUpdater.instance,
        origin: updateOrigin,
      );
    }),
  );
}
