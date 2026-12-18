import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/personal_presentation.dart';
import '../data/rail_side_preference.dart';
import '../platform/app_icon.dart';
import 'app_icon_settings_section.dart';
import 'message_type_scale.dart';
import 'settings_anchor.dart';

/// Component tokens traced to SettingsPanel.tsx AppearanceSection cards p-4,
/// border-line-muted/bg-layer-panel/shadow-raft-sm and14/20,12/16 hierarchy.
class RaftAppearanceSectionRecipe {
  const RaftAppearanceSectionRecipe(this.t);
  final RaftTokens t;
  static const inset = EdgeInsets.all(16);
  static const gap = 16.0;
  static const gapAbove = EdgeInsets.only(top: gap);
  BoxDecoration get card => RaftSettingsCard.decoration(t);

  /// v1.21.23 AppearanceSection: `text-subhead font-semibold` title,
  /// `text-footnote text-foreground-muted` description, `text-caption
  /// text-foreground-hint` note.
  TextStyle get heading => RaftTypography.body(
    t,
    size: t.typeSlot('subhead').fontSize,
    line: t.typeSlot('subhead').lineHeight,
    weight: FontWeight.w600,
    color: t.colors['foreground'],
  );
  TextStyle get description => RaftTypography.body(
    t,
    size: t.typeSlot('footnote').fontSize,
    line: t.typeSlot('footnote').lineHeight,
    color: t.muted,
  );
  TextStyle get annotation => RaftTypography.body(
    t,
    size: t.typeSlot('caption').fontSize,
    line: t.typeSlot('caption').lineHeight,
    color: t.colors['foreground-hint'],
  );

  /// The "Preview" label above the message sample: v1.21.23 draws it
  /// `text-footnote font-bold` (13/18 700).
  TextStyle get previewLabel => RaftTypography.body(
    t,
    size: t.typeSlot('footnote').fontSize,
    line: t.typeSlot('footnote').lineHeight,
    weight: FontWeight.w700,
    color: t.colors['foreground-hint'],
  );
}

class RaftAppearanceSection extends StatelessWidget {
  const RaftAppearanceSection({
    super.key,
    required this.appearance,
    required this.onAppearance,
    required this.presentation,
    this.railSide,
    this.webLinks,
    this.keyboard,
    this.publicSurface = false,
  }) : assert(publicSurface || presentation != null);
  final RaftAppearance appearance;
  final ValueChanged<RaftAppearance> onAppearance;
  final PersonalPresentationStore? presentation;

  /// Web public surfaces offer only the device-local theme picker.
  final bool publicSurface;

  /// The device's rail side choice. Always offered on touch-first platforms
  /// (phones and foldables take it in every layout); on computers only while
  /// a narrow window shows the phone rail. Null hides the row.
  final RailSideStore? railSide;

  /// Settings › How web links open (WP-SIDE): it draws nothing, and no gap,
  /// where a page can't open beside the conversation.
  final Widget? webLinks;
  final Widget? keyboard;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: presentation ?? const AlwaysStoppedAnimation(null),
    builder: (context, _) {
      final r = RaftAppearanceSectionRecipe(RaftTokens.of(context)),
          value = presentation?.value ?? const PersonalPresentation(),
          captured = presentation?.key;
      Widget card(List<Widget> children, {double spacing = 0}) => Container(
        padding: RaftAppearanceSectionRecipe.inset,
        decoration: r.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing,
          children: children,
        ),
      );
      Widget title(String heading, String description) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(raftText(context, heading), style: r.heading),
          const SizedBox(height: 4),
          Text(raftText(context, description), style: r.description),
        ],
      );
      RaftSettingsRowSpec toggle(
        String key,
        String label,
        bool current,
        void Function(bool) changed,
        Widget Function(Widget row) wrap,
      ) => RaftSettingsRowSpec(
        title: label,
        wrapNarrow: false,
        control: RaftSwitch(
          key: ValueKey(key),
          value: current,
          semanticLabel: raftText(context, label),
          onChanged: captured == null ? null : changed,
        ),
        wrap: wrap,
      );
      Widget themeCard() => card([
        Padding(
          padding: const EdgeInsets.only(bottom: RaftSpace.x3),
          child: title(
            'Theme',
            'Choose light, dark, or follow your device. Your choice is saved on this device.',
          ),
        ),
        RaftAppearanceModeCards(
          appearance: appearance,
          onChanged: onAppearance,
        ),
      ]);
      if (publicSurface) return themeCard();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Web `Card className="mb-6 p-4"`: the Light / Dark / System
          // preview cards.
          themeCard(),
          const SizedBox(height: RaftSpace.x6),
          const RaftSettingsSectionHeader(
            label: 'Appearance',
            glyph: RaftGlyph.type,
          ),
          // Web v1.71.2 AppearanceSection: two ListRowGroups 12px apart —
          // message font size + attached preview, then the display switches.
          RaftSettingsRowGroup(
            rows: [
              RaftSettingsRowSpec(
                title: 'Message font size',
                wrap: (row) =>
                    RaftSettingsAnchor(id: 'message-font-size', child: row),
                control: RaftSegmentedControl<String>(
                  value: value.font,
                  label: 'Message font size',
                  items: [
                    RaftSegmentedOption(
                      value: 'sm',
                      label: raftText(context, 'Small'),
                    ),
                    RaftSegmentedOption(
                      value: 'md',
                      label: raftText(context, 'Medium'),
                    ),
                    RaftSegmentedOption(
                      value: 'lg',
                      label: raftText(context, 'Large'),
                    ),
                  ],
                  onChanged: captured == null
                      ? null
                      : (font) => presentation!.update(captured, font: font),
                ),
              ),
              RaftSettingsRowSpec(
                attached: true,
                body: [
                  Text(raftText(context, 'Preview'), style: r.previewLabel),
                  IgnorePointer(
                    child: Semantics(
                      label: raftText(context, 'Message font size preview'),
                      child: RaftMessageTile(
                        author: 'Cindy',
                        content: '@Joy #proj-uiux love the new design — doing a `git pull` now to try it locally.',
                        timestamp: '',
                        badge: 'Agent',
                        bodyFontSize: messagePreferenceDisplaySize(
                          context,
                          value.fontSize,
                        ),
                        body: RaftMessageBody(
                          content: '@Joy #proj-uiux love the new design — doing a `git pull` now to try it locally.',
                          fontSize: messagePreferenceDisplaySize(
                            context,
                            value.fontSize,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: RaftSpace.x3),
          RaftSettingsRowGroup(
            rows: [
              toggle(
                'appearance-live-activity',
                'Live agent activity',
                value.liveActivity,
                (show) => presentation!.update(captured, liveActivity: show),
                (row) =>
                    RaftSettingsAnchor(id: 'live-agent-activity', child: row),
              ),
              toggle(
                'appearance-agent-model',
                'Show agent model',
                value.modelName,
                (show) => presentation!.update(captured, modelName: show),
                (row) => RaftSettingsAnchor(id: 'show-agent-model', child: row),
              ),
              toggle(
                'appearance-sender-description',
                'Show member descriptions',
                value.showSenderDescription,
                (show) =>
                    presentation!.update(captured, showSenderDescription: show),
                (row) => RaftSettingsAnchor(
                  id: 'show-sender-description',
                  child: row,
                ),
              ),
              toggle(
                'appearance-hide-empty',
                'Hide empty sidebar sections',
                value.hideEmptySections,
                (hide) =>
                    presentation!.update(captured, hideEmptySections: hide),
                (row) => RaftSettingsAnchor(
                  id: 'hide-empty-sidebar-sections',
                  child: row,
                ),
              ),
            ],
          ),
          ?webLinks,
          ?keyboard,
          if (railSide != null &&
              (railSideFollowsChoice() || railChoiceAvailable(context)))
            Padding(
              padding: RaftAppearanceSectionRecipe.gapAbove,
              child: ListenableBuilder(
                listenable: railSide!,
                builder: (context, _) {
                  final rtl = Directionality.of(context) == TextDirection.rtl;
                  // The options name the side the user sees, in any direction.
                  String visual(bool right) => right
                      ? raftTextZh(context, 'Right', '右侧')
                      : raftTextZh(context, 'Left', '左侧');
                  return card([
                    title(
                      'Navigation rail',
                      'Applies when the screen is wide or in landscape',
                    ),
                    RaftSegmentedControl<RaftRailSide>(
                      key: const ValueKey('appearance-rail-side'),
                      value: railSide!.side,
                      label: raftText(context, 'Navigation rail'),
                      items: [
                        RaftSegmentedOption(
                          value: RaftRailSide.start,
                          label: visual(rtl),
                        ),
                        RaftSegmentedOption(
                          value: RaftRailSide.end,
                          label: visual(!rtl),
                        ),
                      ],
                      onChanged: railSide!.update,
                    ),
                    Text(
                      raftText(context, 'Saved on this device.'),
                      style: r.annotation,
                    ),
                  ], spacing: RaftAppearanceSectionRecipe.gap);
                },
              ),
            ),
          // A product addition that Web v1.21.23 has no counterpart for sits
          // after its sections: on a phone, the app icon.
          if (NativeAppIcon.instance.mobile) ...[
            const SizedBox(height: RaftAppearanceSectionRecipe.gap),
            const RaftSettingsSectionHeader(
              label: 'App icon',
              glyph: RaftGlyph.smartphone,
            ),
            const AppIconSettingsSection(),
          ],
        ],
      );
    },
  );
}

/// Whether this window can show the phone rail on either side. On computers
/// the window decides (size and shape), so the desktop layout does not get a
/// setting that has no effect there; touch-first platforms always get it
/// (see [railSideFollowsChoice]).
bool railChoiceAvailable(BuildContext context) =>
    RaftAdaptiveWorkspace.phoneRailOf(context, side: RaftRailSide.start) ||
    RaftAdaptiveWorkspace.phoneRailOf(context, side: RaftRailSide.end);
