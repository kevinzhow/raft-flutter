import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'management_support.dart'
    show
        cachedServerFlag,
        managementMap,
        managementRows,
        pageIdentity,
        readPageSnapshot,
        rememberServerFlag,
        writePageSnapshot;
import 'settings_anchor.dart';

/// Settings > Server Profile: SettingsPanel.tsx PublicVisibilitySection.
/// Owner only, behind `public_server_v0`. GET/PATCH
/// /servers/:id/public-visibility. The Guest-join switch is gone: server
/// v1.24.0 removed PATCH /servers/:id/public-guest-join and Web 1.24 no
/// longer offers it. The "Allow search engines" switch is gone the same way:
/// server 1.63 removed PATCH /servers/:id/public-search and Web 1.63 removed
/// the switch. The readback still carries `publicSearchEnabled`, a constant
/// the server keeps so mobile apps 1.30.0-1.34.0 can parse this page; it is
/// not read here.
/// Turning public on asks for confirmation with the exposed channel
/// list. The server list carries `publicPageLive` (the globe after the server
/// name and on public channels), so it is reloaded after the visibility
/// changes: the owner who just flipped it should not wait.
class PublicVisibilitySection extends StatefulWidget {
  const PublicVisibilitySection({
    super.key,
    required this.controller,
    required this.webOrigin,
  });
  final WorkspaceController controller;

  /// `shareableWebOrigin()` for the public page URL.
  final String webOrigin;
  @override
  State<PublicVisibilitySection> createState() =>
      _PublicVisibilitySectionState();
}

class _PublicVisibilitySectionState extends State<PublicVisibilitySection> {
  static const publicFlag = RaftFeatureFlags.publicServer;
  static const snapshotKey = 'server:public-visibility';
  WorkspaceController get w => widget.controller;
  late bool publicEnabled = cachedServerFlag(w, publicFlag) ?? false;
  Map<String, dynamic>? readback;
  bool loading = false, saving = false, copied = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Clears when the read starts or a change starts (Web setError('') at submit); the page is remounted on server/account change.
  String? error;
  Timer? copiedTimer;

  bool get owner => w.server?.string('role') == 'owner';
  String get base => '/servers/${w.server!.id}';

  @override
  void initState() {
    super.initState();
    readback =
        readPageSnapshot(w, snapshotKey)?['readback'] as Map<String, dynamic>?;
    // The remembered flag shows the card at once; without a readback it
    // renders its loading state instead of a wrong "off" first frame.
    loading = owner && publicEnabled && readback == null;
    if (owner) unawaited(start());
  }

  @override
  void dispose() {
    copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> start() async {
    final identity = pageIdentity(w);
    try {
      final result = managementMap(
        await w.client.post(
          '/feature-flags/evaluate',
          data: featureFlagEvaluateBody(
            keys: [publicFlag],
            serverId: w.server?.id,
          ),
        ),
      );
      bool on(String key) =>
          managementRows(result['evaluations'])
              .any((f) => f['key'] == key && f['enabled'] == true);
      final public = on(publicFlag);
      rememberServerFlag(w, publicFlag, public, identity);
      if (!mounted || identity != pageIdentity(w)) return;
      setState(() {
        publicEnabled = public;
      });
    } catch (_) {
      // An unresolved flag keeps the section hidden.
      if (mounted && loading) setState(() => loading = false);
      return;
    }
    if (!publicEnabled) {
      if (mounted && loading) setState(() => loading = false);
      return;
    }
    setState(() {
      loading = readback == null;
      error = null;
    });
    try {
      final data = managementMap(await w.query('$base/public-visibility'));
      if (!mounted || identity != pageIdentity(w)) return;
      setState(() {
        readback = data;
        loading = false;
      });
      writePageSnapshot(w, snapshotKey, identity, {'readback': data});
    } catch (e) {
      if (mounted && identity == pageIdentity(w)) {
        setState(() {
          loading = false;
          error = _error(e, 'Failed to load public access settings');
        });
      }
    }
  }

  static String _error(Object e, String fallback) =>
      userErrorText(e, fallback: fallback, where: 'public visibility');

  Future<void> patch(
    String path,
    Map<String, dynamic> body,
    String failure,
  ) async {
    final identity = pageIdentity(w);
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final data = managementMap(await w.command('PATCH', path, data: body));
      if (!mounted || identity != pageIdentity(w)) return;
      setState(() => readback = {...?readback, ...data});
      writePageSnapshot(w, snapshotKey, identity, {'readback': readback});
    } catch (e) {
      if (mounted && identity == pageIdentity(w)) {
        setState(() => error = _error(e, failure));
      }
      rethrow;
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  /// PATCH public-visibility, then the globe's source of truth.
  Future<void> setVisibility(bool visible) async {
    await patch('$base/public-visibility', {
      'publiclyVisible': visible,
    }, 'Failed to update public access');
    unawaited(w.loadServerDirectory().catchError((_) => false));
  }

  List<RaftPublicChannel> get channels => [
    for (final c in managementRows(readback?['exposedChannels']))
      RaftPublicChannel(
        name: '${c['name'] ?? ''}',
        description: c['description'] as String?,
      ),
  ];

  Future<void> makePublic() async {
    await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        surfaceKey: const ValueKey('public-visibility-confirm'),
        confirmKey: const ValueKey('public-visibility-confirm-button'),
        title: 'Make this server public?',
        confirmLabel: 'Make public',
        loadingLabel: 'Making public…',
        confirmVariant: RaftButtonRecipeVariant.accent,
        maxWidth: 512,
        content: RaftPublicVisibilityConfirmBody(channels: channels),
        onConfirm: () => setVisibility(true),
      ),
    );
  }

  Future<void> copy(String url) async {
    try {
      await Clipboard.setData(ClipboardData(text: url));
    } catch (_) {
      if (mounted) setState(() => error = 'Failed to copy the public page URL');
      return;
    }
    if (!mounted) return;
    setState(() => copied = true);
    copiedTimer?.cancel();
    copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!owner || !publicEnabled) return const SizedBox.shrink();
    final r = readback;
    final visible = r?['publiclyVisible'] == true;
    final url = visible
        ? '${widget.webOrigin}/s/${r?['slug'] ?? w.server!.string('slug')}'
        : null;
    final idle = !loading && !saving && r != null;
    return RaftSettingsAnchor(
      id: 'public-access',
      child: RaftAdminSection(
        regionKey: const ValueKey('public-visibility-section'),
        label: 'Public access',
        glyph: RaftGlyph.globe2,
        child: RaftPublicVisibilityCard(
          publiclyVisible: visible,
          onPublic: idle
              ? (on) {
                  if (on) {
                    makePublic();
                  } else {
                    setVisibility(false).catchError((_) {});
                  }
                }
              : null,
          publicUrl: url,
          copied: copied,
          onCopy: url == null ? null : () => copy(url),
          loading: loading,
          channels: channels,
          error: error,
        ),
      ),
    );
  }
}
