import 'proxy_types.dart';

abstract interface class SystemProxyResolver {
  Future<SystemProxySnapshot> snapshot();
  bool get canResolvePac;
  Future<List<ProxyEntry>> resolve(Uri url);
  Stream<void> get changes;
}

class NoSystemProxyResolver implements SystemProxyResolver {
  const NoSystemProxyResolver();
  @override
  Future<SystemProxySnapshot> snapshot() async => SystemProxySnapshot.none;
  @override
  bool get canResolvePac => false;
  @override
  Future<List<ProxyEntry>> resolve(Uri url) async => const [];
  @override
  Stream<void> get changes => const Stream<void>.empty();
}
