const _allProviders = 3;
final _seen = <String, int>{};

int expectedAuthProviders(String origin) => _seen[origin] ?? _allProviders;

void rememberAuthProviders(String origin, int count) =>
    _seen[origin] = count.clamp(0, _allProviders);
