import 'dart:async';
import 'dart:ffi' as ffi;
import 'dart:isolate';

import 'package:ffi/ffi.dart';

import 'proxy_types.dart';
import 'resolver.dart';

final class _IeProxyConfig extends ffi.Struct {
  @ffi.Int32()
  external int autoDetect;
  external ffi.Pointer<Utf16> autoConfigUrl, proxy, proxyBypass;
}

final class _AutoProxyOptions extends ffi.Struct {
  @ffi.Uint32()
  external int flags, autoDetectFlags;
  external ffi.Pointer<Utf16> autoConfigUrl;
  external ffi.Pointer<ffi.Void> reserved;
  @ffi.Uint32()
  external int reserved2;
  @ffi.Int32()
  external int autoLogonIfChallenged;
}

final class _ProxyInfo extends ffi.Struct {
  @ffi.Uint32()
  external int accessType;
  external ffi.Pointer<Utf16> proxy, proxyBypass;
}

const _autoproxyAutoDetect = 0x1, _autoproxyConfigUrl = 0x2;
const _autoDetectDhcp = 0x1, _autoDetectDnsA = 0x2;
const _accessTypeNoProxy = 1;

class WindowsIeProxy {
  const WindowsIeProxy({
    this.autoDetect = false,
    this.pacUrl,
    this.proxy,
    this.bypass,
  });
  final bool autoDetect;
  final String? pacUrl, proxy, bypass;
}

SystemProxySnapshot windowsSnapshot(WindowsIeProxy ie) {
  final parsed = ie.proxy == null || ie.proxy!.isEmpty
      ? (http: null, https: null, socks: null)
      : parseWinHttpProxy(ie.proxy!);
  final bypassText = ie.bypass ?? '';
  final pac = ie.pacUrl != null && ie.pacUrl!.isNotEmpty ? ie.pacUrl : null;
  final hasStatic =
      parsed.http != null || parsed.https != null || parsed.socks != null;
  return SystemProxySnapshot(
    mode: ie.autoDetect || pac != null
        ? SnapshotMode.pac
        : hasStatic
        ? SnapshotMode.staticProxy
        : SnapshotMode.none,
    http: parsed.http,
    https: parsed.https,
    socks: parsed.socks,
    pacUrl: pac,
    autoDetect: ie.autoDetect,
    bypass: ProxyBypass(
      parseBypassList(bypassText),
      excludeSimpleHostnames: bypassText.toLowerCase().contains('<local>'),
    ),
  );
}

typedef _VoidPtr = ffi.Pointer<ffi.Void>;
typedef _Utf16Ptr = ffi.Pointer<Utf16>;
typedef _GlobalFree = _VoidPtr Function(_VoidPtr);
typedef _ReadIeC = ffi.Int32 Function(ffi.Pointer<_IeProxyConfig>);
typedef _ReadIe = int Function(ffi.Pointer<_IeProxyConfig>);
typedef _WinOpenC = _VoidPtr Function(
  _Utf16Ptr,
  ffi.Uint32,
  _Utf16Ptr,
  _Utf16Ptr,
  ffi.Uint32,
);
typedef _WinOpen = _VoidPtr Function(_Utf16Ptr, int, _Utf16Ptr, _Utf16Ptr, int);
typedef _WinCloseC = ffi.Int32 Function(_VoidPtr);
typedef _WinClose = int Function(_VoidPtr);
typedef _ForUrlC = ffi.Int32 Function(
  _VoidPtr,
  _Utf16Ptr,
  ffi.Pointer<_AutoProxyOptions>,
  ffi.Pointer<_ProxyInfo>,
);
typedef _ForUrl = int Function(
  _VoidPtr,
  _Utf16Ptr,
  ffi.Pointer<_AutoProxyOptions>,
  ffi.Pointer<_ProxyInfo>,
);

class WindowsProxyResolver implements SystemProxyResolver {
  @override
  bool get canResolvePac => true;
  @override
  Future<SystemProxySnapshot> snapshot() async =>
      windowsSnapshot(await Isolate.run(_readIeConfig));
  @override
  Future<List<ProxyEntry>> resolve(Uri url) async =>
      parsePacResult(await Isolate.run(() => _proxyForUrl(url.toString())));
  @override
  Stream<void> get changes => const Stream<void>.empty();

  static WindowsIeProxy _readIeConfig() {
    final winhttp = ffi.DynamicLibrary.open('winhttp.dll');
    final kernel = ffi.DynamicLibrary.open('kernel32.dll');
    final read = winhttp.lookupFunction<_ReadIeC, _ReadIe>(
      'WinHttpGetIEProxyConfigForCurrentUser',
    );
    final globalFree = kernel.lookupFunction<_GlobalFree, _GlobalFree>(
      'GlobalFree',
    );
    final config = calloc<_IeProxyConfig>();
    try {
      if (read(config) == 0) return const WindowsIeProxy();
      String? text(_Utf16Ptr p) => p == ffi.nullptr ? null : p.toDartString();
      final ie = WindowsIeProxy(
        autoDetect: config.ref.autoDetect != 0,
        pacUrl: text(config.ref.autoConfigUrl),
        proxy: text(config.ref.proxy),
        bypass: text(config.ref.proxyBypass),
      );
      for (final p in [
        config.ref.autoConfigUrl,
        config.ref.proxy,
        config.ref.proxyBypass,
      ]) {
        if (p != ffi.nullptr) globalFree(p.cast());
      }
      return ie;
    } finally {
      calloc.free(config);
    }
  }

  static String _proxyForUrl(String url) {
    final winhttp = ffi.DynamicLibrary.open('winhttp.dll');
    final kernel = ffi.DynamicLibrary.open('kernel32.dll');
    final open = winhttp.lookupFunction<_WinOpenC, _WinOpen>('WinHttpOpen');
    final close = winhttp.lookupFunction<_WinCloseC, _WinClose>(
      'WinHttpCloseHandle',
    );
    final forUrl = winhttp.lookupFunction<_ForUrlC, _ForUrl>(
      'WinHttpGetProxyForUrl',
    );
    final globalFree = kernel.lookupFunction<_GlobalFree, _GlobalFree>(
      'GlobalFree',
    );
    final agent = 'Raft'.toNativeUtf16();
    final session = open(
      agent,
      _accessTypeNoProxy,
      ffi.nullptr,
      ffi.nullptr,
      0,
    );
    calloc.free(agent);
    if (session == ffi.nullptr) return '';
    final ie = _readIeConfig();
    final options = calloc<_AutoProxyOptions>();
    final info = calloc<_ProxyInfo>();
    final target = url.toNativeUtf16();
    var pacNative = ffi.nullptr.cast<Utf16>();
    try {
      var flags = 0;
      if (ie.autoDetect) {
        flags |= _autoproxyAutoDetect;
        options.ref.autoDetectFlags = _autoDetectDhcp | _autoDetectDnsA;
      }
      if (ie.pacUrl != null && ie.pacUrl!.isNotEmpty) {
        flags |= _autoproxyConfigUrl;
        pacNative = ie.pacUrl!.toNativeUtf16();
        options.ref.autoConfigUrl = pacNative;
      }
      if (flags == 0) return '';
      options.ref.flags = flags;
      options.ref.autoLogonIfChallenged = 1;
      if (forUrl(session, target, options, info) == 0) return '';
      final proxy = info.ref.proxy == ffi.nullptr
          ? ''
          : info.ref.proxy.toDartString();
      final direct = info.ref.accessType == _accessTypeNoProxy || proxy.isEmpty;
      for (final p in [info.ref.proxy, info.ref.proxyBypass]) {
        if (p != ffi.nullptr) globalFree(p.cast());
      }
      if (direct) return 'DIRECT';
      final parsed = parseWinHttpProxy(proxy);
      final chosen = url.startsWith('https')
          ? (parsed.https ?? parsed.http)
          : parsed.http;
      if (chosen != null) return 'PROXY ${chosen.authority}';
      if (parsed.socks != null) return 'SOCKS ${parsed.socks!.authority}';
      return 'DIRECT';
    } finally {
      if (pacNative != ffi.nullptr) calloc.free(pacNative);
      calloc.free(target);
      calloc.free(options);
      calloc.free(info);
      close(session);
    }
  }
}
