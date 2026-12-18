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
  late final AppLinkStore store = AppLinkStore.of(widget.workspace);
  late final Listenable _listenable = Listenable.merge([
    store.consentChoices,
    store.consentChoicesFailed,
  ]);
  List<AppLinkConsentRow>? _cachedSource;
  List<AppLinkConsentRow> _sorted = const [];

  @override
  void initState() {
    super.initState();
    _syncRows();
    store.consentChoices.addListener(_syncRows);
    unawaited(store.readConsentChoices());
  }

  @override
  void dispose() {
    store.consentChoices.removeListener(_syncRows);
    super.dispose();
  }

  void _syncRows() {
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
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _listenable,
    builder: (context, _) {
      if (!store.current) return const SizedBox.shrink();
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
                key: ValueKey('link-preview-switch-row-${choice.id}'),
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
    },
  );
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
    if (!mounted) return;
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
    final moreLabel = more.length == 1
        ? raftText(context, '1 more domain')
        : raftFormat(context, '{count} more domains', {'count': more.length});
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
      collisionPadding: 8,
      builder: (_, _, child) => child!,
      popup: RaftDismissScope(
        onDismiss: _popup.close,
        takeFocus: true,
        child: RaftPopoverSurface(
          key: ValueKey('link-preview-sites-${widget.choice.id}'),
          padding: const EdgeInsets.all(RaftSpace.x3),
          child: IntrinsicWidth(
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
