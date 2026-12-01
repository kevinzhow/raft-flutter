import 'client.dart';
import 'second_factor.dart';
import 'second_factor_settings.dart' show StepUpAnswer;
import 'wire_helpers.dart';

const accountDeletionPendingCode = 'account_deletion_pending';
const accountDeletionEventName = 'auth:account-deletion';

class AccountDeletionGate {
  final _listeners = <void Function()>{};
  void addListener(void Function() listener) => _listeners.add(listener);
  void removeListener(void Function() listener) => _listeners.remove(listener);

  void notifyListeners() {
    for (final listener in _listeners.toList()) {
      if (_listeners.contains(listener)) listener();
    }
  }

  bool _pending = false;
  String? _scheduledFor;
  ({String? scheduledFor})? _requested;

  bool get pending => _pending;
  String? get scheduledFor => _scheduledFor;
  bool get requested => _requested != null;
  String? get requestedScheduledFor => _requested?.scheduledFor;
  bool get active => _pending || _requested != null;

  bool noteRefusal(int? status, Object? body) =>
      status == 403 &&
      body is Map &&
      body['code'] == accountDeletionPendingCode &&
      notePending(body['scheduledFor']);

  bool noteSignIn(Object? accountDeletion) =>
      accountDeletion is Map &&
      accountDeletion['status'] == 'scheduled' &&
      notePending(accountDeletion['scheduledFor']);

  bool notePending(Object? scheduledFor) {
    final next = nonEmpty(scheduledFor) ?? _scheduledFor;
    if (_pending && _scheduledFor == next) return false;
    _pending = true;
    _scheduledFor = next;
    notifyListeners();
    return true;
  }

  void markRequested(String? scheduledFor) {
    _requested = (scheduledFor: nonEmpty(scheduledFor));
    notifyListeners();
  }

  void clear() {
    if (!active && _scheduledFor == null) return;
    _pending = false;
    _scheduledFor = null;
    _requested = null;
    notifyListeners();
  }
}

class AccountDeletionServer {
  const AccountDeletionServer({
    required this.id,
    required this.name,
    required this.slug,
  });
  final String id, name, slug;

  static AccountDeletionServer? parse(Object? value) {
    final m = asMap(value);
    if (m == null || m['id'] is! String || m['slug'] is! String) return null;
    final slug = m['slug'] as String;
    return AccountDeletionServer(
      id: m['id'] as String,
      slug: slug,
      name: str(m['name']) ?? slug,
    );
  }
}

class SoleOwnerServer extends AccountDeletionServer {
  const SoleOwnerServer({
    required super.id,
    required super.name,
    required super.slug,
    required this.memberCount,
  });
  final int memberCount;

  static SoleOwnerServer? parse(Object? value) {
    final base = AccountDeletionServer.parse(value);
    if (base == null) return null;
    return SoleOwnerServer(
      id: base.id,
      name: base.name,
      slug: base.slug,
      memberCount: countOf((value as Map)['memberCount']),
    );
  }
}

class PaidServerEnding extends AccountDeletionServer {
  const PaidServerEnding({
    required super.id,
    required super.name,
    required super.slug,
    required this.periodEnd,
  });
  final String? periodEnd;

  static PaidServerEnding? parse(Object? value) {
    final base = AccountDeletionServer.parse(value);
    if (base == null) return null;
    return PaidServerEnding(
      id: base.id,
      name: base.name,
      slug: base.slug,
      periodEnd: nonEmpty((value as Map)['periodEnd']),
    );
  }
}

enum AgentOutcome {
  transferToOwner('transfer_to_owner'),
  archivePersonalAssistant('archive_personal_assistant'),
  closesWithServer('closes_with_server');

  const AgentOutcome(this.wire);
  final String wire;
  static AgentOutcome? parse(Object? value) =>
      byWire(values, (o) => o.wire, value);
}

class AccountDeletionAgent {
  const AccountDeletionAgent({
    required this.id,
    required this.name,
    required this.server,
    required this.outcome,
    required this.toUser,
  });
  final String id, name;
  final AccountDeletionServer server;
  final AgentOutcome outcome;
  final ({String id, String name})? toUser;

  static AccountDeletionAgent? parse(Object? value) {
    final m = asMap(value);
    final outcome = AgentOutcome.parse(m?['outcome']);
    final server = AccountDeletionServer.parse(m?['server']);
    if (m == null || m['id'] is! String || outcome == null || server == null) {
      return null;
    }
    final id = m['id'] as String, to = asMap(m['toUser']);
    return AccountDeletionAgent(
      id: id,
      name: str(m['name']) ?? id,
      server: server,
      outcome: outcome,
      toUser: to != null && to['id'] is String && to['name'] is String
          ? (id: to['id'] as String, name: to['name'] as String)
          : null,
    );
  }
}

class AccountDeletionOthersAgent {
  const AccountDeletionOthersAgent({
    required this.id,
    required this.name,
    required this.owner,
    required this.ownerNotifiedAt,
    required this.ownerNextNotifyAt,
    required this.personalAssistant,
    required this.server,
    required this.computer,
  });
  final String id, name;
  final ({String id, String name})? owner;
  final String? ownerNotifiedAt, ownerNextNotifyAt;
  final bool personalAssistant;
  final AccountDeletionServer server;
  final ({String id, String name}) computer;
}

({String id, String name})? _owner(Object? value) {
  final m = asMap(value);
  if (m == null || m['id'] is! String) return null;
  final id = m['id'] as String;
  return (id: id, name: nonEmpty(m['name']) ?? id);
}

class AccountDeletionBoundAgent {
  const AccountDeletionBoundAgent({
    required this.id,
    required this.name,
    required this.ownedByMe,
    this.owner,
    this.ownerNotifiedAt,
    this.ownerNextNotifyAt,
    this.personalAssistant = false,
  });
  final String id, name;
  final bool ownedByMe, personalAssistant;
  final ({String id, String name})? owner;
  final String? ownerNotifiedAt, ownerNextNotifyAt;
}

class AccountDeletionComputer {
  const AccountDeletionComputer({
    required this.id,
    required this.name,
    required this.server,
    required this.agents,
  });
  final String id, name;
  final AccountDeletionServer server;
  final List<AccountDeletionBoundAgent> agents;

  static AccountDeletionComputer? parse(Object? value) {
    final m = asMap(value);
    final server = AccountDeletionServer.parse(m?['server']);
    if (m == null || m['id'] is! String || server == null) return null;
    final id = m['id'] as String;
    return AccountDeletionComputer(
      id: id,
      name: str(m['name']) ?? id,
      server: server,
      agents: [
        for (final a in mapList(m['agents']))
          if (a['id'] is String)
            a['ownedByMe'] != false
                ? AccountDeletionBoundAgent(
                    id: a['id'] as String,
                    name: str(a['name']) ?? a['id'] as String,
                    ownedByMe: true,
                  )
                : AccountDeletionBoundAgent(
                    id: a['id'] as String,
                    name: str(a['name']) ?? a['id'] as String,
                    ownedByMe: false,
                    owner: _owner(a['owner']),
                    ownerNotifiedAt: validIso(a['ownerNotifiedAt']),
                    ownerNextNotifyAt: validIso(a['ownerNextNotifyAt']),
                    personalAssistant: a['personalAssistant'] == true,
                  ),
      ],
    );
  }
}

class AccountDeletionChecklist {
  const AccountDeletionChecklist({
    this.soleMemberServers = const [],
    this.soleOwnerServers,
    this.paidServersEndingAtPeriodEnd = const [],
    this.agents,
    this.computers,
    this.graceDays,
  });
  final List<AccountDeletionServer> soleMemberServers;
  final List<SoleOwnerServer>? soleOwnerServers;
  final List<PaidServerEnding> paidServersEndingAtPeriodEnd;
  final List<AccountDeletionAgent>? agents;
  final List<AccountDeletionComputer>? computers;
  final int? graceDays;

  static AccountDeletionChecklist parse(Map<String, dynamic> m) =>
      AccountDeletionChecklist(
        soleMemberServers: parseList(
          m['soleMemberServers'],
          AccountDeletionServer.parse,
        ),
        soleOwnerServers: m['soleOwnerServers'] is List
            ? parseList(m['soleOwnerServers'], SoleOwnerServer.parse)
            : null,
        paidServersEndingAtPeriodEnd: parseList(
          m['paidServersEndingAtPeriodEnd'],
          PaidServerEnding.parse,
        ),
        agents: m['agents'] is List
            ? parseList(m['agents'], AccountDeletionAgent.parse)
            : null,
        computers: m['computers'] is List
            ? parseList(m['computers'], AccountDeletionComputer.parse)
            : null,
        graceDays: m['graceDays'] is int && (m['graceDays'] as int) > 0
            ? m['graceDays'] as int
            : null,
      );
}

enum SubscriptionRestoration {
  restored,
  notRestored,
  unknown;

  static SubscriptionRestoration parse(Object? value) => switch (value) {
    'restored' => restored,
    'not_restored' => notRestored,
    _ => unknown,
  };
}

final _requestIdPattern = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

class AccountDeletionStatus {
  const AccountDeletionStatus({
    required this.checklist,
    required this.scheduled,
    this.requestId,
    this.requestedAt = '',
    this.scheduledFor,
    this.subscriptionCancellationUnconfirmed = false,
    this.subscriptionRestoration = SubscriptionRestoration.unknown,
  });
  final AccountDeletionChecklist checklist;
  final bool scheduled, subscriptionCancellationUnconfirmed;
  final String? requestId, scheduledFor;
  final String requestedAt;
  final SubscriptionRestoration subscriptionRestoration;

  static AccountDeletionStatus parse(Object? data) {
    final m = asMap(data) ?? const <String, dynamic>{};
    final status = m['status'];
    if (status != 'none' && status != 'scheduled') {
      throw const RaftApiException(
        'Account deletion status could not be confirmed',
      );
    }
    final checklist = AccountDeletionChecklist.parse(m);
    if (status == 'scheduled') {
      if (m['scheduledFor'] is! String) {
        throw const RaftApiException(
          'Account deletion status could not be confirmed',
        );
      }
      final id = m['requestId'];
      return AccountDeletionStatus(
        checklist: checklist,
        scheduled: true,
        requestId: id is String && _requestIdPattern.hasMatch(id) ? id : null,
        requestedAt: textOf(m['requestedAt']),
        scheduledFor: m['scheduledFor'] as String,
        subscriptionCancellationUnconfirmed:
            m['subscriptionCancellationUnconfirmed'] == true,
      );
    }
    return AccountDeletionStatus(
      checklist: checklist,
      scheduled: false,
      subscriptionRestoration: SubscriptionRestoration.parse(
        m['subscriptionRestoration'],
      ),
    );
  }
}

class AccountDeletionProof {
  const AccountDeletionProof._(this.body);
  static const none = AccountDeletionProof._({});
  AccountDeletionProof.secondFactor(StepUpAnswer answer)
    : body = {'secondFactor': answer.body};
  AccountDeletionProof.password(String password)
    : body = {'password': password};
  AccountDeletionProof.emailCode(String code) : body = {'emailCode': code};
  final Map<String, Object?> body;
}

sealed class AccountDeletionReauth {
  const AccountDeletionReauth();
  static AccountDeletionReauth? of(Object? methods) {
    final sf = parseSecondFactorMethods(methods);
    if (sf.isNotEmpty) return AccountDeletionSecondFactor(sf);
    final listed = methods is List ? methods : const [];
    if (listed.contains('password')) return const AccountDeletionPassword();
    if (listed.contains('email_code')) return const AccountDeletionEmailCode();
    return null;
  }
}

class AccountDeletionSecondFactor extends AccountDeletionReauth {
  const AccountDeletionSecondFactor(this.methods);
  final List<SecondFactorMethod> methods;
}

class AccountDeletionPassword extends AccountDeletionReauth {
  const AccountDeletionPassword();
}

class AccountDeletionEmailCode extends AccountDeletionReauth {
  const AccountDeletionEmailCode();
}

sealed class AccountDeletionRefusal {
  const AccountDeletionRefusal();
  static AccountDeletionRefusal? of(Object? error) {
    if (error is! RaftApiException) return null;
    return switch ((error.status, error.code)) {
      (409, 'sole_owner_servers') => AccountDeletionSoleOwner(
        parseList(error.details['servers'], SoleOwnerServer.parse),
      ),
      (409, 'others_agents_on_computers') => AccountDeletionOthersAgentsRefused(
        parseList(error.details['agents'], accountDeletionOthersAgentOf),
      ),
      (403, 'session_family_required') => const AccountDeletionSignInAgain(),
      (403, 'reauth_required') || (409, 'email_code_not_available') =>
        switch (AccountDeletionReauth.of(error.details['methods'])) {
          final r? => AccountDeletionReauthRefused(r),
          null => null,
        },
      _ => null,
    };
  }
}

class AccountDeletionReauthRefused extends AccountDeletionRefusal {
  const AccountDeletionReauthRefused(this.reauth);
  final AccountDeletionReauth reauth;
}

class AccountDeletionSoleOwner extends AccountDeletionRefusal {
  const AccountDeletionSoleOwner(this.servers);
  final List<SoleOwnerServer> servers;
}

class AccountDeletionOthersAgentsRefused extends AccountDeletionRefusal {
  const AccountDeletionOthersAgentsRefused(this.agents);
  final List<AccountDeletionOthersAgent> agents;
}

class AccountDeletionSignInAgain extends AccountDeletionRefusal {
  const AccountDeletionSignInAgain();
}

AccountDeletionOthersAgent? accountDeletionOthersAgentOf(Object? value) {
  final m = asMap(value);
  if (m == null || m['id'] is! String) return null;
  final server = AccountDeletionServer.parse(m['server']);
  final machine = asMap(m['computer']);
  if (server == null || machine == null || machine['id'] is! String) {
    return null;
  }
  final id = m['id'] as String, mid = machine['id'] as String;
  return AccountDeletionOthersAgent(
    id: id,
    name: str(m['name']) ?? id,
    owner: _owner(m['owner']),
    ownerNotifiedAt: validIso(m['ownerNotifiedAt']),
    ownerNextNotifyAt: validIso(m['ownerNextNotifyAt']),
    personalAssistant: m['personalAssistant'] == true,
    server: server,
    computer: (id: mid, name: str(machine['name']) ?? mid),
  );
}

List<AccountDeletionOthersAgent> accountDeletionOthersAgents(
  AccountDeletionChecklist? checklist,
) {
  final seen = <String>{};
  return [
    for (final c in checklist?.computers ?? const [])
      for (final a in c.agents)
        if (!a.ownedByMe && seen.add(a.id))
          AccountDeletionOthersAgent(
            id: a.id,
            name: a.name,
            owner: a.owner,
            ownerNotifiedAt: a.ownerNotifiedAt,
            ownerNextNotifyAt: a.ownerNextNotifyAt,
            personalAssistant: a.personalAssistant,
            server: c.server,
            computer: (id: c.id, name: c.name),
          ),
  ]..sort(accountDeletionOthersAgentOrder);
}

int _byName(({String name, String id}) a, ({String name, String id}) b) {
  final c = a.name.compareTo(b.name);
  return c != 0 ? c : a.id.compareTo(b.id);
}

int accountDeletionOthersAgentOrder(
  AccountDeletionOthersAgent a,
  AccountDeletionOthersAgent b,
) {
  for (final c in [
    a.server.name.compareTo(b.server.name),
    a.server.id.compareTo(b.server.id),
    _byName(a.computer, b.computer),
  ]) {
    if (c != 0) return c;
  }
  return _byName((name: a.name, id: a.id), (name: b.name, id: b.id));
}

class TransferCandidate {
  const TransferCandidate({required this.userId, required this.name});
  final String userId, name;
}

const _base = '/me/account/deletion';
const accountDeletionNotifyPath = '$_base/notify-agent-owners';

extension AccountDeletionApi on RaftClient {
  Future<AccountDeletionStatus> accountDeletionStatus({
    String? requestId,
  }) async => AccountDeletionStatus.parse(
    requestId == null
        ? await getForAccount(_base)
        : await request('GET', _base, query: {'requestId': requestId}),
  );

  Future<AccountDeletionStatus> requestAccountDeletion(
    AccountDeletionProof proof, {
    List<String>? forceAgentIds,
  }) async => AccountDeletionStatus.parse(
    await post(
      _base,
      data: {
        ...proof.body,
        if (forceAgentIds != null) 'forceAgentIds': forceAgentIds,
      },
    ),
  );

  Future<SubscriptionRestoration> cancelAccountDeletion(
    String requestId,
  ) async {
    if (requestId.isEmpty) {
      throw const RaftApiException(
        'The deletion request has not been confirmed',
      );
    }
    final data = await delete(
      '$_base/requests/${Uri.encodeComponent(requestId)}',
    );
    if (data is! Map || data['status'] != 'none') {
      throw const RaftApiException(
        'Account deletion cancellation could not be confirmed',
      );
    }
    return data['subscriptionNotResumed'] == true
        ? SubscriptionRestoration.notRestored
        : SubscriptionRestoration.parse(data['subscriptionRestoration']);
  }

  Future<void> sendAccountDeletionEmailCode() =>
      post('$_base/email-code', data: const {});

  Future<List<TransferCandidate>> accountDeletionTransferCandidates(
    String serverId,
    String? selfUserId,
  ) async {
    final data = await getForServer(
      serverId,
      '/servers/${Uri.encodeComponent(serverId)}/members',
    );
    if (data is! List) return const [];
    return [
      for (final e in data)
        if (e is Map &&
            e['userId'] is String &&
            e['userId'] != selfUserId &&
            e['role'] != 'guest')
          TransferCandidate(
            userId: e['userId'] as String,
            name: switch ((e['displayName'], e['name'])) {
              (final String d, _) when d.trim().isNotEmpty => d,
              (_, final String n) => n,
              _ => e['userId'] as String,
            },
          ),
    ];
  }

  Future<void> makeServerOwner(
    String serverId,
    String userId,
  ) => requestForServer(
    'PATCH',
    serverId,
    '/servers/${Uri.encodeComponent(serverId)}/members/${Uri.encodeComponent(userId)}',
    data: const {'role': 'owner'},
  );

  Future<void> archiveAgentForDeletion(String serverId, String agentId) =>
      requestForServer(
        'DELETE',
        serverId,
        '/agents/${Uri.encodeComponent(agentId)}',
        data: const {'workspace': 'keep'},
      );
}
