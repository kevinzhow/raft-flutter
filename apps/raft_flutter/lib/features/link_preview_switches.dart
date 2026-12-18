// Web v1.71.2 Settings › App authorizations › Link previews
// (features/settings/appAuthorizations/LinkPreviewSwitches.tsx,
// components/settings/useLinkPreviewSwitch.ts): one switch per App the viewer
// answered the first-view prompt for, naming its domain(s) with an inline
// popover when additional origins are registered.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'app_link_store.dart';
import 'icu_message.dart';
import 'immediate_save.dart';
import 'integrations_views.dart' show integrationInitials;

const _sectionDescription =
    'When it’s on and you see one of the app’s links, Raft tells the app who you are, so it can expand what you’re allowed to see into a card. When it’s off, links stay plain.';

class _AnswerRefused implements Exception {
  const _AnswerRefused(this.result);
  final AppLinkChoice result;
}

class LinkPreviewSwitches extends StatefulWidget {
  const LinkPreviewSwitches({super.key, required this.workspace});

  final WorkspaceController workspace;

  @override
  State<LinkPreviewSwitches> createState() => _LinkPreviewSwitchesState();
}

class _LinkPreviewSwitchesState extends State<LinkPreviewSwitches> {
  AppLinkStore? _store;
  AppLinkStore? _readScheduledFor;
  VoidCallback? _endWorkspace;
  int _scopeEpoch = 0;
  List<AppLinkConsentRow>? _cachedSource;
  List<AppLinkConsentRow> _sorted = const [];

  @override
  void initState() {
    super.initState();
    widget.workspace.addListener(_onWorkspaceChanged);
    _bindClient();
    _attachCurrentStore(read: true);
  }

  @override
  void didUpdateWidget(LinkPreviewSwitches oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.workspace, widget.workspace)) {
      oldWidget.workspace.removeListener(_onWorkspaceChanged);
      widget.workspace.addListener(_onWorkspaceChanged);
      _bindClient();
      _resetScope();
    } else if (_store == null || _store!.disposed || !_store!.current) {
      _resetScope();
    }
  }

  @override
  void dispose() {
    widget.workspace.removeListener(_onWorkspaceChanged);
    _endWorkspace?.call();
    _endWorkspace = null;
    _detachStore();
    super.dispose();
  }

  void _bindClient() {
    _endWorkspace?.call();
    _endWorkspace = widget.workspace.client.whenWorkspaceEnds(() {
      if (!mounted) return;
      _bindClient();
      // Drop the ending workspace's rows/popovers immediately; the next build
      // attaches after `selectServer`/`logout` finishes updating all fields.
      _resetScope();
      setState(() {});
    });
  }

  void _onWorkspaceChanged() {
    if (!mounted) return;
    final current = _store;
    if (current != null && !current.disposed && current.current) return;
    _resetScope();
    setState(() {});
  }

  void _resetScope() {
    _detachStore();
    _readScheduledFor = null;
    _scopeEpoch++;
    _cachedSource = null;
    _sorted = const [];
  }

  void _detachStore() {
    final store = _store;
    _store = null;
    if (store != null && !store.disposed) {
      store.consentChoices.removeListener(_onStoreChanged);
      store.consentChoicesFailed.removeListener(_onStoreChanged);
    }
  }

  AppLinkStore _attachCurrentStore({required bool read}) {
    final existing = _store;
    if (existing != null && !existing.disposed && existing.current) {
      return existing;
    }
    _resetScope();
    final next = AppLinkStore.of(widget.workspace);
    _store = next;
    next.consentChoices.addListener(_onStoreChanged);
    next.consentChoicesFailed.addListener(_onStoreChanged);
    _syncRows();
    if (read && next.hasViewer) {
      _scheduleRead(next);
    }
    return next;
  }

  void _scheduleRead(AppLinkStore store) {
    if (identical(_readScheduledFor, store)) return;
    _readScheduledFor = store;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (identical(_readScheduledFor, store)) {
        _readScheduledFor = null;
      }
      if (!mounted || !identical(_store, store)) return;
      if (store.disposed || !store.current || !store.hasViewer) return;
      unawaited(store.readConsentChoices());
    });
  }

  void _onStoreChanged() {
    if (!mounted) return;
    _syncRows();
    setState(() {});
  }

  void _syncRows() {
    final store = _store;
    if (store == null || store.disposed) {
      _cachedSource = null;
      _sorted = const [];
      return;
    }
    final rows = store.consentChoices.value;
    if (identical(rows, _cachedSource)) return;
    _cachedSource = rows;
    if (rows == null) {
      _sorted = const [];
      return;
    }
    final next = List<AppLinkConsentRow>.of(rows);
    next.sort((a, b) {
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return byName != 0 ? byName : a.id.compareTo(b.id);
    });
    _sorted = next;
  }

  @override
  Widget build(BuildContext context) {
    final store = _attachCurrentStore(read: true);
    if (store.disposed || !store.current || !store.hasViewer) {
      return const SizedBox.shrink();
    }
    final failed = store.consentChoicesFailed.value;
    final rows = store.consentChoices.value;
    final Widget body;
    if (failed) {
      body = RaftListRowGroup(
        children: [
          RaftListRow(
            variant: RaftListRowVariant.plain,
            interactive: false,
            children: [
              const RaftListRowBody(
                children: [
                  RaftListRowDescription(
                    'Couldn’t load your link preview choices.',
                    wrap: true,
                  ),
                ],
              ),
              RaftButton(
                label: raftText(context, 'Retry'),
                uiSize: RaftButtonSize.md,
                uiVariant: RaftButtonVariant.standard,
                onPressed: () => unawaited(store.readConsentChoices()),
              ),
            ],
          ),
        ],
      );
    } else if (rows == null) {
      body = const RaftListRowGroup(
        key: ValueKey('link-preview-switches-loading'),
        children: [
          RaftListRowSkeleton(
            variant: RaftListRowVariant.plain,
            index: 0,
            leading: true,
            description: true,
          ),
          RaftListRowSkeleton(
            variant: RaftListRowVariant.plain,
            index: 1,
            leading: true,
            description: true,
          ),
        ],
      );
    } else if (_sorted.isEmpty) {
      body = const RaftListRowGroup(
        key: ValueKey('link-preview-switches-empty'),
        children: [
          RaftListRow(
            variant: RaftListRowVariant.plain,
            interactive: false,
            children: [
              RaftListRowBody(
                children: [
                  RaftListRowDescription('No link previews yet', wrap: true),
                ],
              ),
            ],
          ),
        ],
      );
    } else {
      body = RaftListRowGroup(
        children: [
          for (final choice in _sorted)
            _LinkPreviewSwitchRow(
              key: ValueKey((
                'link-preview-switch-row',
                _scopeEpoch,
                choice.id,
              )),
              store: store,
              choice: choice,
            ),
        ],
      );
    }
    return RaftGapColumn(
      key: const ValueKey('link-previews'),
      gap: RaftSpace.x3,
      children: [
        RaftDescribedSectionHeader(
          label: raftText(context, 'Link previews'),
          description: raftText(context, _sectionDescription),
        ),
        body,
      ],
    );
  }
}

class _LinkPreviewSwitchRow extends StatefulWidget {
  const _LinkPreviewSwitchRow({
    super.key,
    required this.store,
    required this.choice,
  });

  final AppLinkStore store;
  final AppLinkConsentRow choice;

  @override
  State<_LinkPreviewSwitchRow> createState() => _LinkPreviewSwitchRowState();
}

class _LinkPreviewSwitchRowState extends State<_LinkPreviewSwitchRow> {
  late final ImmediateSave<bool> _save = ImmediateSave<bool>(() {
    if (mounted) setState(() {});
  });
  ({bool value, bool over})? _flipped;

  Future<void> _onToggle(bool next) async {
    final choice = widget.choice;
    final recorded = choice.allowed;
    final unavailableText = raftFormat(
      context,
      '{app} can’t show link previews on this server.',
      {'app': choice.name},
    );
    final failedText = raftFormat(
      context,
      next
          ? 'Couldn’t allow {app}. Check your connection and try again.'
          : 'Couldn’t revoke {app}. Check your connection and try again.',
      {'app': choice.name},
    );
    setState(() => _flipped = (value: next, over: recorded));
    final stored = await _save.run(
      next,
      () async {
        final result = await widget.store.answerApp(choice.id, allow: next);
        if (result != AppLinkChoice.failed) {
          await widget.store.readConsentChoices();
        }
        if (result == AppLinkChoice.failed ||
            result == AppLinkChoice.unavailable) {
          throw _AnswerRefused(result);
        }
      },
      (error) =>
          error is _AnswerRefused && error.result == AppLinkChoice.unavailable
          ? unavailableText
          : failedText,
    );
    if (!mounted || widget.store.disposed) return;
    final now = widget.store.consentChoices.value
        ?.where((row) => row.id == choice.id)
        .firstOrNull;
    if (!stored || now?.allowed == next) {
      setState(() => _flipped = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final choice = widget.choice;
    final recorded = choice.allowed;
    final flipped = _flipped;
    final checked = flipped != null && flipped.over == recorded
        ? flipped.value
        : recorded;
    final failure = _save.state.failure;
    return RaftListRow(
      variant: RaftListRowVariant.plain,
      interactive: false,
      children: [
        ExcludeSemantics(
          child: RaftAppLogo(
            initials: integrationInitials(choice.name),
            logoUrl: choice.icon,
            size: RaftAppLogoSize.sm,
          ),
        ),
        RaftListRowBody(
          children: [
            RaftListRowTitle(choice.name, localize: false),
            _LinkPreviewSitesDescription(choice: choice, checked: checked),
            if (failure != null)
              RaftSaveStatus(
                failure,
                key: ValueKey('link-preview-switch-status-${choice.id}'),
              ),
          ],
        ),
        RaftSwitch(
          key: ValueKey('link-preview-switch-${choice.id}'),
          value: checked,
          onChanged: _save.state.saving
              ? null
              : (next) => unawaited(_onToggle(next)),
          semanticLabel: raftFormat(context, 'Link previews from {app}', {
            'app': choice.name,
          }),
        ),
      ],
    );
  }
}

class _LinkPreviewSitesDescription extends StatefulWidget {
  const _LinkPreviewSitesDescription({
    required this.choice,
    required this.checked,
  });

  final AppLinkConsentRow choice;
  final bool checked;

  @override
  State<_LinkPreviewSitesDescription> createState() =>
      _LinkPreviewSitesDescriptionState();
}

class _LinkPreviewSitesDescriptionState
    extends State<_LinkPreviewSitesDescription> {
  final _popup = MenuController();
  final _anchor = GlobalKey();
  ScrollPosition? _scrollPosition;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context)?.position;
    if (!identical(next, _scrollPosition)) {
      _scrollPosition?.isScrollingNotifier.removeListener(_closeOnScroll);
      _scrollPosition = next;
      _scrollPosition?.isScrollingNotifier.addListener(_closeOnScroll);
    }
  }

  @override
  void dispose() {
    _scrollPosition?.isScrollingNotifier.removeListener(_closeOnScroll);
    _scrollPosition = null;
    if (_popup.isOpen) _popup.close();
    super.dispose();
  }

  void _closeOnScroll() {
    if (_scrollPosition?.isScrollingNotifier.value == true && _popup.isOpen) {
      _popup.close();
    }
  }

  void _toggle() {
    if (_popup.isOpen) {
      _popup.close();
    } else {
      _popup.open();
    }
  }

  @override
  Widget build(BuildContext context) {
    final site = linkPreviewChoiceSite(widget.choice);
    final more = linkPreviewChoiceMoreSites(widget.choice);
    final template = raftText(
      context,
      widget.checked
          ? '{site} links expand into cards'
          : '{site} links show only the address',
    );
    if (more.isEmpty) {
      return RaftListRowDescription(
        template.replaceAll('{site}', site),
        wrap: true,
      );
    }
    final t = RaftTokens.of(context);
    final baseStyle = t.scale(
      RaftTypeScale.footnote,
      color: t.ui.foregroundMuted,
    );
    final moreLabel = icuText(
      context,
      '{count, plural, one {# more domain} other {# more domains}}',
      {'count': more.length},
    );
    final siteAndMore = raftText(context, '{site} and {more}');
    final combined = template.replaceAll('{site}', siteAndMore);
    final marker = combined.indexOf('{more}');
    final prefix = marker >= 0
        ? combined.substring(0, marker).replaceAll('{site}', site)
        : '$site ';
    final suffix = marker >= 0
        ? combined
              .substring(marker + '{more}'.length)
              .replaceAll('{site}', site)
        : '';
    final domains = [site, ...more];
    final popoverTitle = raftText(context, 'Domains');
    final trigger = RaftPopoverAnchor(
      controller: _popup,
      anchorKey: _anchor,
      gap: 6,
      collisionPadding: 16,
      builder: (_, _, child) => child!,
      popup: RaftDismissScope(
        onDismiss: _popup.close,
        takeFocus: true,
        child: RaftPopoverSurface.item(
          key: ValueKey('link-preview-sites-${widget.choice.id}'),
          padding: const EdgeInsets.all(RaftSpace.x3),
          maxWidth: RaftPopoverSurface.compactWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: RaftSpace.x2,
            children: [
              Text(
                popoverTitle,
                style: t.scale(
                  RaftTypeScale.subhead,
                  weight: FontWeight.w600,
                  color: t.ui.foreground,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: RaftSpace.x1,
                children: [
                  for (final host in domains)
                    Text(
                      host,
                      style: t.scale(
                        RaftTypeScale.monoCode,
                        color: t.ui.foreground,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      child: KeyedSubtree(
        key: _anchor,
        child: RaftTextLink(
          key: ValueKey('link-preview-more-sites-${widget.choice.id}'),
          variant: RaftTextLinkVariant.strong,
          scale: RaftTypeScale.footnote,
          label: moreLabel,
          onPressed: _toggle,
        ),
      ),
    );
    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          if (prefix.isNotEmpty) TextSpan(text: prefix),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: trigger,
          ),
          if (suffix.isNotEmpty) TextSpan(text: suffix),
        ],
      ),
    );
  }
}
