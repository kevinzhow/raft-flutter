class ServerRateLimit {
  const ServerRateLimit(
    this.id, {
    required this.max,
    required this.window,
    required this.key,
    required this.note,
  });
  final String id, key, note;
  final int max;
  final Duration window;
  double get perMinute => max * 60000 / window.inMilliseconds;
}

const _m1 = Duration(minutes: 1);
const _h1 = Duration(hours: 1);

abstract final class ServerRateLimits {
  static const attachments = ServerRateLimit(
    'attachments',
    max: 120,
    window: _m1,
    key: 'user',
    note: 'downloadLimiter, all /api/attachments requests',
  );
  static const messages = ServerRateLimit(
    'messages',
    max: 120,
    window: _m1,
    key: 'user-or-ip',
    note: 'messageLimiter, writes only (GET skipped), across replicas',
  );
  static const uploads = ServerRateLimit(
    'uploads',
    max: 10,
    window: _m1,
    key: 'ip',
    note: 'uploadLimiter',
  );
  static const uploadSessions = ServerRateLimit(
    'upload-sessions',
    max: 10,
    window: _m1,
    key: 'user',
    note: 'directUploadLimiter',
  );
  static const auth = ServerRateLimit(
    'auth',
    max: 200,
    window: _m1,
    key: 'ip',
    note: 'authLimiter, shared by every client behind one IP',
  );
  static const translation = ServerRateLimit(
    'translation',
    max: 120,
    window: _m1,
    key: 'user',
    note: 'translationLimiter, POST /message-translations:batch',
  );
  static const productEvents = ServerRateLimit(
    'product-events',
    max: 60,
    window: _m1,
    key: 'user',
    note: 'productEventsLimiter',
  );
  static const billing = ServerRateLimit(
    'billing',
    max: 5,
    window: _m1,
    key: 'ip',
    note: 'billingLimiter, writes only, not the seat previews',
  );
  static const billingPreview = ServerRateLimit(
    'billing-preview',
    max: 30,
    window: _m1,
    key: 'ip',
    note: 'billingPreviewLimiter, seat-quantity previews',
  );
  static const inviteFlow = ServerRateLimit(
    'invite-flow',
    max: 120,
    window: _m1,
    key: 'ip',
    note: 'inviteFlowLimiter',
  );
  static const search = ServerRateLimit(
    'search',
    max: 300,
    window: _m1,
    key: 'user-or-ip',
    note: 'searchLimiter, /api/search',
  );
  static const objectSummaries = ServerRateLimit(
    'object-summaries',
    max: 300,
    window: _m1,
    key: 'user-or-ip',
    note: 'objectSummariesLimiter, /api/objects',
  );
  static const mentionAudience = ServerRateLimit(
    'mention-audience',
    max: 300,
    window: _m1,
    key: 'user-or-ip',
    note: 'mentionAudienceLimiter, /api/mentions',
  );
  static const feedback = ServerRateLimit(
    'feedback',
    max: 10,
    window: _h1,
    key: 'user',
    note: 'productFeedbackLimiter, writes only',
  );
  static const forgotPassword = ServerRateLimit(
    'forgot-password',
    max: 5,
    window: _h1,
    key: 'ip',
    note: 'forgotPasswordLimiter',
  );

  static const all = <ServerRateLimit>[
    attachments,
    messages,
    uploads,
    uploadSessions,
    auth,
    translation,
    productEvents,
    billing,
    billingPreview,
    inviteFlow,
    search,
    objectSummaries,
    mentionAudience,
    feedback,
    forgotPassword,
  ];

  static ServerRateLimit? byId(String id) {
    for (final limit in all) {
      if (limit.id == id) return limit;
    }
    return null;
  }

  static const _authPrefixes = [
    '/auth',
    '/public',
    '/app-installation',
    '/release-notes',
    '/mobile-download',
    '/desktop-download',
    '/oauth',
    '/computer',
    '/me/account/deletion',
    '/mcp/oauth',
    '/connections',
    '/appsumo',
  ];
  static const _invitePrefixes = [
    '/invites',
    '/external-invites',
    '/server-connect-requests',
  ];

  static List<ServerRateLimit> forRequest(String method, String path) {
    final m = method.toUpperCase();
    final write = m != 'GET' && m != 'HEAD' && m != 'OPTIONS';
    final bare = path.split('?').first;
    final p = bare.startsWith('/') ? bare : '/$bare';
    bool under(String prefix) => p == prefix || p.startsWith('$prefix/');
    if (under('/attachments')) {
      final comment = RegExp(r'^/attachments/[^/]+/comments$').hasMatch(p);
      return [
        attachments,
        if (write && comment) messages,
        if (write &&
            !comment &&
            p != '/attachments/urls' &&
            !p.startsWith('/attachments/upload-sessions'))
          uploads,
        if (write && m == 'POST' && p == '/attachments/upload-sessions')
          uploadSessions,
      ];
    }
    if (under('/messages') || under('/v2/messages') || under('/tasks')) {
      return [if (write) messages];
    }
    if (m == 'POST' && RegExp(r'^/channels/[^/]+/threads/?$').hasMatch(p)) {
      return [messages];
    }
    if (p.startsWith('/message-translations')) return [translation];
    if (under('/product-events')) return [productEvents];
    if (under('/billing')) {
      final preview = RegExp(r'^/billing/(?:seat-)?pack-quantity/preview/?$')
          .hasMatch(p);
      return [if (write) preview ? billingPreview : billing];
    }
    if (under('/search')) return [search];
    if (under('/objects')) return [objectSummaries];
    if (under('/mentions')) return [mentionAudience];
    if (p == '/auth/invite-info' || p == '/auth/accept-invite') {
      return [inviteFlow];
    }
    if (_invitePrefixes.any(under)) return [inviteFlow, auth];
    if (under('/product-feedback')) return [if (write) feedback];
    if (p == '/auth/forgot-password') return [forgotPassword, auth];
    if (_authPrefixes.any(under)) return [auth];
    return const [];
  }
}

final _idSegment = RegExp(
  r'^(?:[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}|[0-9a-fA-F]{16,}|\d+|[A-Za-z0-9_-]{22,})$',
);

String routeTemplate(String path) =>
    (path.startsWith('/api/') ? path.substring(4) : path)
        .split('/')
        .map((s) => _idSegment.hasMatch(s) ? ':id' : s)
        .join('/');
