// Data export (Web v1.45.0 features/settings/dataExport/dataExportApi.ts,
// shared/src/dataExport.ts; server routes/dataExports.ts), each call through
// a mount: the person's own at /api/me/data-exports, a server's at
// /api/servers/:id/data-exports (an owner's).
//
//   GET    <mount>                 { exports, available, nextAllowedAt,
//                                    contextServerIds (personal) | closed (server) };
//                                  404 while data export is off here
//   GET    <mount>/summary         a server's: what its export would hold now
//   POST   <mount>                 { scope, password?, emailCode? } -> 202 { export }
//   POST   <mount>/email-code      -> { sent, expiresAt }
//   DELETE <mount>/<id>            -> { deleted: true }
//   POST   <mount>/<id>/download   { volume } -> { url } (object storage, 300 s),
//                                  or the zip's bytes (a server's own disk)
//
// And the owner's switch: GET/PATCH /api/servers/:id/data-export-settings.
// No `X-Server-Id` on the personal mount: a personal export is the person's,
// not a server's, so a server switch must not fence it.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'client.dart';

/// What a server's slug may not put in a download's file name.
final _notInFileName = RegExp('[^a-zA-Z0-9-]');

/// Which exports a call is about (Web `DataExportMount`).
class DataExportMount {
  /// The person's own exports: their account, and their messages in some or
  /// all of the servers they belong to.
  const DataExportMount.personal()
    : kind = DataExportKind.personal,
      serverId = null,
      who = 'me';

  /// One server's exports: its public channels, for an owner.
  DataExportMount.server({required String id, required String slug})
    : kind = DataExportKind.server,
      serverId = id,
      who = slug.isEmpty ? 'server' : slug.replaceAll(_notInFileName, '-');

  final DataExportKind kind;

  /// The server a server export is of; null on the person's own mount.
  final String? serverId;

  /// The download's file name part, as the server names it: `me`, or the
  /// server's slug.
  final String who;

  String get base => serverId == null
      ? '/me/data-exports'
      : '/servers/${Uri.encodeComponent(serverId!)}/data-exports';
}

enum DataExportKind { personal, server }

/// queued -> running -> ready -> expired (the archive deleted, the row kept)
///                   -> failed (not counted against the limits)
/// any of them -> deleted (the person asked, or an account or server went)
enum DataExportStatus {
  queued,
  running,
  ready,
  failed,
  expired,
  deleted;

  static DataExportStatus? parse(Object? value) => switch (value) {
    'queued' => queued,
    'running' => running,
    'ready' => ready,
    'failed' => failed,
    'expired' => expired,
    'deleted' => deleted,
    _ => null,
  };

  /// The archive is being written: the list is read again while it is.
  bool get preparing => this == queued || this == running;
}

/// One finished part of an archive.
class DataExportVolume {
  const DataExportVolume({required this.index, required this.sizeBytes});
  final int index;
  final int sizeBytes;

  static DataExportVolume? parse(Object? value) {
    if (value is! Map) return null;
    final index = value['index'], size = value['sizeBytes'];
    if (index is! num || size is! num) return null;
    return DataExportVolume(index: index.toInt(), sizeBytes: size.toInt());
  }
}

/// An export as the person who asked for it sees it; never the storage keys.
class DataExportItem {
  const DataExportItem({
    required this.id,
    required this.status,
    required this.createdAt,
    required this.volumes,
    this.expiresAt,
    this.sizeBytes,
    this.errorCode,
  });

  final String id;
  final DataExportStatus status;

  /// When it was asked for; also the day the archive's file name carries.
  final DateTime createdAt;

  /// Ready: when the archive is deleted.
  final DateTime? expiresAt;
  final int? sizeBytes;
  final List<DataExportVolume> volumes;

  /// Failed: why (a stable code).
  final String? errorCode;

  /// A row the server cannot describe (an unknown status, no id) is dropped,
  /// as the web client drops it.
  static DataExportItem? parse(Object? value) {
    if (value is! Map) return null;
    final id = value['id'], created = value['createdAt'];
    if (id is! String || id.isEmpty || created is! String) return null;
    final createdAt = DateTime.tryParse(created);
    final status = DataExportStatus.parse(value['status']);
    if (createdAt == null || status == null) return null;
    final expires = value['expiresAt'], size = value['sizeBytes'];
    final volumes = value['volumes'];
    return DataExportItem(
      id: id,
      status: status,
      createdAt: createdAt,
      expiresAt: expires is String ? DateTime.tryParse(expires) : null,
      sizeBytes: size is num ? size.toInt() : null,
      volumes: [
        if (volumes is List)
          for (final volume in volumes)
            if (DataExportVolume.parse(volume) case final parsed?) parsed,
      ],
      errorCode: value['errorCode'] is String
          ? value['errorCode'] as String
          : null,
    );
  }
}

/// A mount's exports, and whether it may be asked for one.
class DataExportList {
  const DataExportList({
    required this.exports,
    required this.available,
    this.nextAllowedAt,
    this.contextServerIds = const [],
    this.closed = false,
  });

  final List<DataExportItem> exports;

  /// This kind of export can be asked for here (an owner, a producer for it).
  final bool available;

  /// When the wait lets this person (or server) ask again; null when now. A
  /// deleted export counts toward it and is not in the list.
  final DateTime? nextAllowedAt;

  /// Personal: the person's servers whose owner allows other people's
  /// messages in a member's export.
  final List<String> contextServerIds;

  /// A server's: it is closed, so only its full history may be asked for.
  final bool closed;

  static DataExportList parse(Object? value) {
    final body = value is Map ? value : const {};
    final exports = body['exports'], context = body['contextServerIds'];
    final next = body['nextAllowedAt'];
    return DataExportList(
      exports: [
        if (exports is List)
          for (final row in exports)
            if (DataExportItem.parse(row) case final parsed?) parsed,
      ],
      available: body['available'] == true,
      nextAllowedAt: next is String ? DateTime.tryParse(next) : null,
      contextServerIds: [
        if (context is List)
          for (final id in context)
            if (id is String) id,
      ],
      closed: body['closed'] == true,
    );
  }

  /// An export is being prepared now (the list is read again while one is).
  bool get preparing => exports.any((item) => item.status.preparing);
}

/// What an export covers, as the server parses it.
sealed class DataExportScope {
  const DataExportScope();
  Map<String, Object?> toJson();
}

/// A personal export: the person's own messages, files and account data in
/// [serverIds] (null: every server they belong to). [includeContext] adds the
/// other people's messages of the conversations they can see now, only where
/// the server's owner allows it.
class PersonalDataExportScope extends DataExportScope {
  const PersonalDataExportScope({
    this.serverIds,
    this.includeContext = false,
    this.includeFiles = false,
  });

  /// The servers to export, or null for all of them.
  final List<String>? serverIds;
  final bool includeContext;
  final bool includeFiles;

  @override
  Map<String, Object?> toJson() => {
    'serverIds': serverIds == null ? 'all' : (List.of(serverIds!)..sort()),
    'includeContext': includeContext,
    'includeFiles': includeFiles,
  };
}

/// A server export: its public channels. [fullHistoryAfterClose] asks for the
/// whole history, which only a closed server accepts (and only until it is
/// purged).
class ServerDataExportScope extends DataExportScope {
  const ServerDataExportScope({
    this.includeFiles = false,
    this.fullHistoryAfterClose = false,
  });
  final bool includeFiles;
  final bool fullHistoryAfterClose;

  @override
  Map<String, Object?> toJson() => {
    'includeFiles': includeFiles,
    'fullHistoryAfterClose': fullHistoryAfterClose,
  };
}

/// How the person confirmed it is them, when the server asked.
class DataExportProof {
  const DataExportProof.none() : _password = null, _code = null;
  const DataExportProof.password(String password)
    : _password = password,
      _code = null;
  const DataExportProof.emailCode(String code) : _password = null, _code = code;

  final String? _password;
  final String? _code;

  Map<String, Object?> get body => {
    if (_password != null) 'password': _password,
    if (_code != null) 'emailCode': _code,
  };
}

/// What a server export would hold now, shown before it is asked for.
/// Messages and files are counted up to a cap (`...Capped`: more than that).
class ServerDataExportSummary {
  const ServerDataExportSummary({
    required this.publicChannels,
    required this.messages,
    required this.messagesCapped,
    required this.files,
    required this.fileBytes,
    required this.filesCapped,
    this.historyFrom,
  });

  final int publicChannels;
  final int messages;
  final bool messagesCapped;
  final int files;

  /// The counted files' total size.
  final int fileBytes;
  final bool filesCapped;

  /// The plan's window: messages after this. Null: the whole history.
  final DateTime? historyFrom;

  static ServerDataExportSummary parse(Object? value) {
    final body = value is Map ? value : const {};
    int count(String key) => body[key] is num ? (body[key] as num).toInt() : 0;
    final from = body['historyFrom'];
    return ServerDataExportSummary(
      publicChannels: count('publicChannels'),
      messages: count('messages'),
      messagesCapped: body['messagesCapped'] == true,
      files: count('files'),
      fileBytes: count('fileBytes'),
      filesCapped: body['filesCapped'] == true,
      historyFrom: from is String ? DateTime.tryParse(from) : null,
    );
  }
}

/// The owner's data export switch of a server.
class ServerDataExportSettings {
  const ServerDataExportSettings({
    required this.memberContextExportEnabled,
    required this.canManage,
  });

  /// "Allow members to export this server's context": other people's messages
  /// in a member's own export. Off by default.
  final bool memberContextExportEnabled;

  /// The caller may change it (an owner).
  final bool canManage;

  static ServerDataExportSettings parse(Object? value) {
    final body = value is Map ? value : const {};
    return ServerDataExportSettings(
      memberContextExportEnabled: body['memberContextExportEnabled'] == true,
      canManage: body['canManage'] == true,
    );
  }
}

/// Where a volume's bytes are: behind a short-lived link that object storage
/// signed, or in the answer itself (a server that keeps files on its own disk).
/// The answer's `Content-Type` says which (Web `downloadDataExportVolume`).
sealed class DataExportDownload {
  const DataExportDownload();
}

class DataExportDownloadLink extends DataExportDownload {
  const DataExportDownloadLink(this.url);
  final String url;
}

/// The zip itself, as it arrives: up to 1 GiB, so it is written somewhere
/// as it comes, never held whole. Stopping the download ends the stream.
class DataExportDownloadStream extends DataExportDownload {
  const DataExportDownloadStream(this.bytes);
  final Stream<Uint8List> bytes;
}

/// Why a request was refused, in the words the dialog needs.
enum DataExportRefusalKind {
  reauthPassword,
  reauthEmailCode,
  sessionTooNew,
  signInAgain,
  inFlight,
  serverNotFound,
  cooldown,
  ownerOnly,

  /// A closed server past its window, or one being deleted.
  windowOver,
  emailCodeInvalid,
  failed,
}

/// How a refused request reads to the dialog (Web `dataExportRefusalOf`).
class DataExportRefusal {
  const DataExportRefusal(this.kind, {this.retryAt});
  final DataExportRefusalKind kind;

  /// The wait's end, when the server sent one.
  final DateTime? retryAt;

  static DataExportRefusal of(Object? error, {DateTime? now}) {
    if (error is! RaftApiException) {
      return const DataExportRefusal(DataExportRefusalKind.failed);
    }
    switch (error.code) {
      case 'reauth_required':
      case 'email_code_not_available':
        final inner = error.details['details'];
        final listed =
            (inner is Map ? inner['methods'] : null) ??
            error.details['methods'];
        final methods = [
          if (listed is List)
            for (final method in listed)
              if (method is String) method,
        ];
        if (methods.contains('password')) {
          return const DataExportRefusal(DataExportRefusalKind.reauthPassword);
        }
        if (methods.contains('email_code')) {
          return const DataExportRefusal(DataExportRefusalKind.reauthEmailCode);
        }
        return const DataExportRefusal(DataExportRefusalKind.failed);
      case 'data_export_session_too_new':
        return const DataExportRefusal(DataExportRefusalKind.sessionTooNew);
      case 'session_family_required':
        return const DataExportRefusal(DataExportRefusalKind.signInAgain);
      case 'data_export_in_flight':
        return const DataExportRefusal(DataExportRefusalKind.inFlight);
      case 'data_export_server_not_found':
        return const DataExportRefusal(DataExportRefusalKind.serverNotFound);
      case 'data_export_cooldown':
        // The wait the body names, and no other: a 429 without one carries
        // the client's own default, which would name a day the server never
        // said (Web reads `retryAfterSeconds` alone).
        final seconds = error.details['retryAfterSeconds'];
        return DataExportRefusal(
          DataExportRefusalKind.cooldown,
          retryAt: seconds is num && seconds > 0
              ? (now ?? DateTime.now()).add(Duration(seconds: seconds.toInt()))
              : null,
        );
      case 'data_export_owner_only':
        return const DataExportRefusal(DataExportRefusalKind.ownerOnly);
      case 'data_export_window_over':
        return const DataExportRefusal(DataExportRefusalKind.windowOver);
      case 'email_code_invalid':
        return const DataExportRefusal(DataExportRefusalKind.emailCodeInvalid);
      default:
        return const DataExportRefusal(DataExportRefusalKind.failed);
    }
  }
}

/// The archive's file name; the server's `Content-Disposition` names it the same.
String dataExportFileName(
  DataExportMount mount,
  DataExportItem item,
  int volume,
) {
  final day = item.createdAt.toUtc().toIso8601String().substring(0, 10);
  return item.volumes.length > 1
      ? 'raft-export-${mount.who}-$day-$volume.zip'
      : 'raft-export-${mount.who}-$day.zip';
}

/// The most a download's JSON answer (the signed link) may be.
const _linkAnswerLimit = 64 * 1024;

extension RaftDataExports on RaftClient {
  Future<dynamic> _read(DataExportMount mount, String path) {
    final serverId = mount.serverId;
    return serverId == null
        ? getForAccount(path)
        : getForServer(serverId, path);
  }

  /// A write here answers 429 with the refusal to show: the cooldown, a code
  /// that went out a moment ago, a locked second step. Waiting the server's
  /// `Retry-After` out and asking again would hold the dialog for half a
  /// minute and send the same proof twice more (Web asks once).
  Future<dynamic> _write(
    String method,
    DataExportMount mount,
    String path, {
    Object? data,
  }) {
    final serverId = mount.serverId;
    return serverId == null
        ? requestForAccount(method, path, data: data, waitOut429: false)
        : requestForServer(
            method,
            serverId,
            path,
            data: data,
            waitOut429: false,
          );
  }

  /// The mount's exports; null while data export is off here (the 404 every
  /// one of its routes answers then).
  Future<DataExportList?> listDataExports([
    DataExportMount mount = const DataExportMount.personal(),
  ]) async {
    try {
      return DataExportList.parse(await _read(mount, mount.base));
    } on RaftApiException catch (error) {
      if (error.status == 404) return null;
      rethrow;
    }
  }

  /// Asks for an export; the answer is the queued job. [proof] carries the
  /// password or emailed code when the server asked for one.
  Future<DataExportItem?> requestDataExport(
    DataExportMount mount,
    DataExportScope scope, {
    DataExportProof proof = const DataExportProof.none(),
  }) async {
    final body = await _write(
      'POST',
      mount,
      mount.base,
      data: {'scope': scope.toJson(), ...proof.body},
    );
    return DataExportItem.parse(body is Map ? body['export'] : null);
  }

  /// Sends the code to the person's email (someone with neither a password
  /// nor two-step verification).
  Future<void> sendDataExportEmailCode(DataExportMount mount) async {
    await _write('POST', mount, '${mount.base}/email-code', data: const {});
  }

  /// Deletes the export and its archive, through its own mount.
  Future<void> deleteDataExport(DataExportMount mount, String id) async {
    await _write('DELETE', mount, '${mount.base}/${Uri.encodeComponent(id)}');
  }

  /// What a server export would hold now (a server's mount, owners).
  Future<ServerDataExportSummary> serverDataExportSummary(
    DataExportMount mount,
  ) async => ServerDataExportSummary.parse(
    await _read(mount, '${mount.base}/summary'),
  );

  /// The owner's context switch; null while data export is off for the server.
  Future<ServerDataExportSettings?> serverDataExportSettings(
    String serverId,
  ) async {
    try {
      return ServerDataExportSettings.parse(
        await getForServer(
          serverId,
          '/servers/${Uri.encodeComponent(serverId)}/data-export-settings',
        ),
      );
    } on RaftApiException catch (error) {
      if (error.status == 404) return null;
      rethrow;
    }
  }

  Future<ServerDataExportSettings> setServerMemberContextExport(
    String serverId,
    bool enabled,
  ) async => ServerDataExportSettings.parse(
    await requestForServer(
      'PATCH',
      serverId,
      '/servers/${Uri.encodeComponent(serverId)}/data-export-settings',
      data: {'memberContextExportEnabled': enabled},
    ),
  );

  /// Where one volume of a ready export is. Object storage answers a link
  /// that works for five minutes, as JSON; a server that keeps files on its
  /// own disk answers the zip. Anything else (a proxy's error page) is
  /// neither, and is refused rather than saved as a zip. [cancellation]
  /// stops the request, and the zip's stream while it is being read.
  Future<DataExportDownload> downloadDataExportVolume(
    DataExportMount mount,
    String id,
    int volume, {
    UploadCancellation? cancellation,
  }) async {
    final answer = await postStream(
      '${mount.base}/${Uri.encodeComponent(id)}/download',
      data: {'volume': volume},
      forServer: mount.serverId,
      waitOut429: false,
      cancellation: cancellation,
    );
    final type = (answer.headers['content-type']?.firstOrNull ?? '')
        .toLowerCase();
    if (type.startsWith('application/zip') ||
        type.startsWith('application/octet-stream')) {
      return DataExportDownloadStream(answer.stream);
    }
    if (!type.startsWith('application/json')) {
      unawaited(answer.stream.listen(null).cancel());
      throw const RaftApiException('The server did not return a file.');
    }
    // A link is a few hundred bytes; a body far past that is not one.
    final read = BytesBuilder(copy: false);
    await for (final chunk in answer.stream) {
      read.add(chunk);
      if (read.length > _linkAnswerLimit) {
        throw const RaftApiException('The server did not return a file.');
      }
    }
    final Object? body;
    try {
      body = jsonDecode(utf8.decode(read.takeBytes()));
    } on FormatException {
      throw const RaftApiException('The server did not return a file.');
    }
    final url = body is Map ? body['url'] : null;
    final parsed = url is String && url.trim().isNotEmpty
        ? Uri.tryParse(url.trim())
        : null;
    final base = Uri.parse(origin);
    // Only a link to a store over https, or to this server: never another
    // scheme or host an answer could name, never a link with no host, and
    // never one carrying a name and password. A link without a host belongs
    // to this server, as Web reads it against the page it is on (Web
    // `data_export_download_url_invalid`); an empty one is no link at all.
    final link = parsed == null ? null : base.resolveUri(parsed);
    final allowed =
        link != null &&
        link.hasAuthority &&
        link.host.isNotEmpty &&
        link.userInfo.isEmpty &&
        (link.isScheme('https') ||
            (link.isScheme('http') && link.origin == base.origin));
    if (!allowed) {
      throw const RaftApiException(
        'That download link cannot be opened. Try again.',
      );
    }
    return DataExportDownloadLink(link.toString());
  }
}
