import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/message_translation_store.dart';
import '../data/display_language_preferences.dart';
import '../data/workspace_controller.dart';
import '../platform/app_services.dart';
import 'account_settings.dart';
import 'appearance_section.dart';
import 'locale_settings_page.dart';
import 'public_language_settings.dart';
import 'public_translation.dart';
import 'settings_page.dart';
import 'source_feedback_view.dart';
import 'workspace_settings.dart';

@immutable
class PublicSettingsAccount {
  const PublicSettingsAccount({
    required this.controller,
    required this.appearance,
    required this.onAppearance,
    this.onLogout,
  });
  final WorkspaceController controller;
  final RaftAppearance appearance;
  final ValueChanged<RaftAppearance> onAppearance;
  final Future<void> Function()? onLogout;
}

List<RaftSettingsDestination> publicSettingsDestinations({
  required Widget Function(BuildContext) about,
  required VoidCallback documentation,
  PublicSettingsAccount? account,
  RaftAppearance? appearance,
  ValueChanged<RaftAppearance>? onAppearance,
  DisplayLanguagePreferences? displayLanguage,
  AppServices? services,
  bool translationEnabled = false,
  PublicLocalPreferences? localPreferences,
  MessageTranslationStore? translations,
}) {
  final w = account?.controller;
  final language = translationEnabled
      ? [
          if (account != null && w != null)
            RaftSettingsDestination(
              'language-region',
              'Language & region',
              RaftGlyph.languages,
              (_) => LocaleSettingsPage(controller: w),
            )
          else if (localPreferences != null && translations != null)
            RaftSettingsDestination(
              'language-region',
              'Language & region',
              RaftGlyph.languages,
              (_) => PublicLanguageRegionPage(
                preferences: localPreferences,
                translations: translations,
                displayLanguage: displayLanguage,
              ),
            ),
        ]
      : const <RaftSettingsDestination>[];
  return [
    if (account != null && w != null) ...[
      RaftSettingsDestination(
        'account',
        'Account',
        RaftGlyph.user,
        (_) => AccountSettings(controller: w, onLogout: account.onLogout),
      ),
    ],
    ...language,
    if ((account?.appearance ?? appearance) != null &&
        (account?.onAppearance ?? onAppearance) != null)
      RaftSettingsDestination(
        'appearance',
        'Appearance',
        RaftGlyph.type,
        (_) => RaftAppearanceSection(
          appearance: (account?.appearance ?? appearance)!,
          onAppearance: (account?.onAppearance ?? onAppearance)!,
          presentation: null,
          publicSurface: true,
        ),
      ),
    RaftSettingsDestination(
      'about',
      'About',
      RaftGlyph.badgeInfo,
      about,
      group: WorkspaceSettings.resources,
    ),
    RaftSettingsDestination.action(
      'documentation',
      'Documentation',
      RaftGlyph.bookOpenText,
      group: WorkspaceSettings.resources,
      onOpen: documentation,
    ),
    if (account != null && w != null) ...[
      RaftSettingsDestination(
        'feedback',
        'Feedback',
        RaftGlyph.messageSquare,
        (_) => SourceFeedbackView(controller: w, onUnreadChanged: (_) {}),
        group: WorkspaceSettings.resources,
        scroll: false,
        ownHeader: true,
        contentColor: RaftSettingsPanelFrame.feedbackSurface,
      ),
      RaftSettingsDestination(
        'release-notes',
        'Release notes',
        RaftGlyph.fileText,
        (_) => ReleaseNotesView(
          controller: w,
          source: services?.appUpdate?.releaseNotes,
          installedTag: services?.appUpdate?.installedTag,
          installedVersion: services?.appUpdate?.currentVersion,
        ),
        group: WorkspaceSettings.resources,
        attached: false,
        scroll: false,
      ),
    ],
  ];
}

class PublicServerSettings extends StatelessWidget {
  const PublicServerSettings({
    super.key,
    required this.tab,
    required this.onTab,
    required this.about,
    required this.documentationUrl,
    this.onBack,
    this.account,
    this.appearance,
    this.onAppearance,
    this.displayLanguage,
    this.translationEnabled = false,
    this.localPreferences,
    this.translations,
    this.banner,
    this.sidebarWidth,
    this.onSidebarResize,
    this.onSidebarResizeEnd,
  });

  final String tab;
  final ValueChanged<String> onTab;
  final Widget Function(BuildContext) about;
  final String documentationUrl;
  final VoidCallback? onBack;
  final PublicSettingsAccount? account;
  final RaftAppearance? appearance;
  final ValueChanged<RaftAppearance>? onAppearance;
  final DisplayLanguagePreferences? displayLanguage;

  final bool translationEnabled;
  final PublicLocalPreferences? localPreferences;
  final MessageTranslationStore? translations;

  final Widget? banner;

  final double? sidebarWidth;
  final ValueChanged<double>? onSidebarResize;
  final VoidCallback? onSidebarResizeEnd;

  @override
  Widget build(BuildContext context) {
    final destinations = publicSettingsDestinations(
      about: about,
      documentation: () => unawaited(
        launchUrl(
          Uri.parse(documentationUrl),
          mode: LaunchMode.externalApplication,
        ),
      ),
      account: account,
      appearance: appearance,
      onAppearance: onAppearance,
      displayLanguage: displayLanguage,
      services: AppServicesScope.maybeOf(context),
      translationEnabled: translationEnabled,
      localPreferences: localPreferences,
      translations: translations,
    );
    final pages = destinations.where((d) => d.builder != null).toList();
    final active = pages.where((d) => d.id == tab).firstOrNull ?? pages.first;
    final groups = [
      for (final group in destinations.map((d) => d.group).toSet())
        RaftSettingsNavGroup(group, [
          for (final d in destinations.where((d) => d.group == group))
            RaftSettingsNavEntry(
              id: d.id,
              label: d.label,
              glyph: d.glyph,
              onTap: d.onOpen ?? () => onTab(d.id),
            ),
        ]),
    ];
    final t = RaftTokens.of(context);
    final header = RaftSettingsPanelHeader(
      title: active.title ?? active.label,
      glyph: active.glyph,
      mobile: raftBreakpointWidth(context) < 768,
      onMobileBack: onBack,
      backKey: const ValueKey('public-settings-back'),
    );
    Widget page() => active.scroll
        ? ListView(
            key: ValueKey('public-settings-page-${active.id}'),
            primary: false,
            padding: raftScrollPadding(
              context,
              RaftSettingsPanelFrame.contentInsetFor(context),
            ),
            children: [
              KeyedSubtree(
                key: ValueKey(active.id),
                child: active.builder!(context),
              ),
            ],
          )
        : KeyedSubtree(
            key: ValueKey(active.id),
            child: active.builder!(context),
          );
    final width = sidebarWidth;
    final sideBySide = raftBreakpointWidth(context) >= 640;
    final banner = this.banner;
    Widget panel(Widget frame) => sideBySide && banner != null
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: frame),
              banner,
            ],
          )
        : frame;
    final columns = Row(
      key: const ValueKey('public-server-settings-surface'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftPublicSettingsSidebar(
          title: raftText(context, 'Settings'),
          width: sidebarWidth,
          child: RaftSettingsSidebarList(groups: groups, activeId: active.id),
        ),
        Expanded(
          child: panel(
            RaftSettingsPanelFrame(
              attached: active.attached,
              contentColor: active.contentColor?.call(t),
              header: active.ownHeader ? null : header,
              child: active.ownHeader
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        header,
                        Expanded(child: page()),
                      ],
                    )
                  : page(),
            ),
          ),
        ),
      ],
    );
    final body = !sideBySide && banner != null
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: columns),
              banner,
            ],
          )
        : columns;
    if (width == null || onSidebarResize == null) return body;
    return Stack(
      fit: StackFit.expand,
      children: [
        body,
        Positioned(
          left: width - RaftPanelResizeHandle.hitExtent / 2,
          top: 0,
          bottom: 0,
          width: RaftPanelResizeHandle.hitExtent,
          child: RaftPanelResizeHandle(
            key: const ValueKey('public-server-settings-sidebar-resize-handle'),
            label: raftText(context, 'Resize sidebar'),
            value: width,
            hairline: true,
            onChanged: onSidebarResize!,
            onChangeEnd: onSidebarResizeEnd,
          ),
        ),
      ],
    );
  }
}
