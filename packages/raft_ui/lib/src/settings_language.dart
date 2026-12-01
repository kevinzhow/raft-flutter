import 'raft/segmented_control.dart'
    show RaftSegmentedControl, RaftSegmentedOption;

import 'package:flutter/material.dart';

import 'error_presentation.dart';
import 'icons.dart';
import 'localization.dart';
import 'notification_settings_rows.dart';
import 'save_status.dart';
import 'select_field.dart';
import 'settings_layout.dart';
import 'theme.dart';

typedef RaftLanguageOption = (String value, String label);

class RaftLanguageRegionView extends StatelessWidget {
  const RaftLanguageRegionView({
    super.key,
    required this.displayLanguage,
    required this.displayLanguageOptions,
    required this.translationMode,
    required this.translationNotice,
    required this.translationTarget,
    required this.translationTargetOptions,
    this.anchor,
    required this.translationDisplay,
    required this.timezone,
    required this.timezoneOptions,
    required this.timezoneUnlisted,
    required this.timeFormat,
    required this.displayLanguageSave,
    required this.translationModeSave,
    required this.translationTargetSave,
    required this.translationDisplaySave,
    required this.timezoneSave,
    required this.timeFormatSave,
    required this.settingsError,
    required this.loading,
    required this.onDisplayLanguage,
    required this.onTranslationMode,
    required this.onTranslationTarget,
    required this.onTranslationDisplay,
    required this.onTimezone,
    required this.onTimeFormat,
  });

  final String displayLanguage;
  final List<RaftLanguageOption> displayLanguageOptions;
  final String translationMode; // auto | manual | off
  final String? translationNotice;
  final String translationTarget;
  final List<RaftLanguageOption> translationTargetOptions;

  final RaftSettingsAnchorBuilder? anchor;
  final String translationDisplay; // translated | original | bilingual
  final String timezone;
  final List<RaftLanguageOption> timezoneOptions;

  final Set<String> timezoneUnlisted;
  final String timeFormat; // 12h | 24h

  final RaftImmediateSaveState displayLanguageSave,
      translationModeSave,
      translationTargetSave,
      translationDisplaySave,
      timezoneSave,
      timeFormatSave;

  final String? settingsError;

  final bool loading;
  final ValueChanged<String> onDisplayLanguage,
      onTranslationMode,
      onTranslationTarget,
      onTranslationDisplay,
      onTimezone,
      onTimeFormat;

  Widget _select(
    BuildContext context, {
    required Key key,
    required String value,
    required List<RaftLanguageOption> options,
    required ValueChanged<String> onChanged,
    required String label,
    required RaftImmediateSaveState save,
    String? placeholder,
    Set<String> unlisted = const {},
    bool hideSelected = false,
  }) => RaftSettingsSelect<String>(
    key: key,
    label: label,
    placeholder: placeholder,
    value: value.isNotEmpty && options.any((o) => o.$1 == value) ? value : null,
    items: [
      for (final (v, text) in options)
        RaftSelectItem(
          value: v,
          label: raftText(context, text),
          listed: !unlisted.contains(v) && !(hideSelected && v == value),
        ),
    ],
    onChanged: loading || save.saving
        ? null
        : (v) {
            if (v != null && v != value) onChanged(v);
          },
  );

  Widget _segmented(
    BuildContext context, {
    required Key key,
    required String value,
    required List<RaftLanguageOption> options,
    required ValueChanged<String> onChanged,
    required String label,
    required RaftImmediateSaveState save,
  }) => RaftSegmentedControl<String>(
    key: key,
    label: raftText(context, label),
    value: value,
    items: [
      for (final (v, text) in options)
        RaftSegmentedOption(
          value: v,
          label: text == 'Off' ? raftTextZh(context, 'Off', '关闭') : text,
        ),
    ],
    onChanged: loading || save.saving
        ? null
        : (v) {
            if (v != value) onChanged(v);
          },
  );

  Widget Function(Widget row)? _anchored(String id) =>
      anchor == null ? null : (row) => anchor!(id, row);

  RaftSettingsRowSpec _row({
    required Key key,
    required String title,
    required Widget control,
    required RaftImmediateSaveState save,
    Widget Function(Widget row)? wrap,
    String? notice,
    bool wrapNarrow = true,
  }) => RaftSettingsRowSpec(
    key: key,
    title: title,
    status: _status(notice: notice, save: save),
    control: control,
    wrapNarrow: wrapNarrow,
    wrap: wrap,
  );

  Widget? _status({String? notice, required RaftImmediateSaveState save}) {
    if (notice == null && save.failure == null) return null;
    return Builder(
      builder: (context) {
        final t = RaftTokens.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (notice != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  raftText(context, notice),
                  key: const ValueKey('translation-unavailable-notice'),
                  style: RaftSettingsText(t, semanticTypography: true)
                      .description
                      .copyWith(
                        fontWeight: FontWeight.w700,
                        color: t.colors['warning-strong'],
                      ),
                ),
              ),
            if (save.failure case final failure?) RaftSaveStatus(failure),
          ],
        );
      },
    );
  }

  Widget _banner(String? message) => message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12), // mt-3
          child: RaftErrorBanner(message, small: true),
        );

  @override
  Widget build(BuildContext context) {
    final off = translationMode == 'off';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const RaftSettingsSectionHeader(
          label: 'Language',
          glyph: RaftGlyph.languages,
        ),
        RaftSettingsRowGroup(
          key: const ValueKey('language-region-card'),
          rows: [
            _row(
              key: const ValueKey('display-language'),
              wrap: _anchored('display-language'),
              title: 'Display language',
              save: displayLanguageSave,
              control: _select(
                context,
                key: const ValueKey('display-language-select'),
                label: 'Display language',
                value: displayLanguage,
                options: displayLanguageOptions,
                onChanged: onDisplayLanguage,
                save: displayLanguageSave,
              ),
            ),
            _row(
              key: const ValueKey('translation-mode-row'),
              wrap: _anchored('translation-mode'),
              title: 'Translation mode',
              notice: translationNotice,
              save: translationModeSave,
              control: _segmented(
                context,
                key: const ValueKey('translation-mode'),
                label: 'Message translation mode',
                value: translationMode,
                options: const [
                  ('auto', 'Auto'),
                  ('manual', 'Manual'),
                  ('off', 'Off'),
                ],
                onChanged: onTranslationMode,
                save: translationModeSave,
              ),
            ),
            if (!off)
              _row(
                key: const ValueKey('translation-target-row'),
                title: 'Translation target',
                save: translationTargetSave,
                control: _select(
                  context,
                  key: const ValueKey('translation-target'),
                  label: 'Translation target',
                  placeholder: 'Preferred language',
                  value: translationTarget,
                  options: translationTargetOptions,
                  onChanged: onTranslationTarget,
                  save: translationTargetSave,
                  hideSelected: true,
                ),
              ),
            if (!off)
              _row(
                key: const ValueKey('translation-display-row'),
                title: 'Default view',
                save: translationDisplaySave,
                control: _segmented(
                  context,
                  key: const ValueKey('translation-display'),
                  label: 'Message translation display',
                  value: translationDisplay,
                  options: const [
                    ('translated', 'Translated'),
                    ('original', 'Original'),
                    ('bilingual', 'Bilingual'),
                  ],
                  onChanged: onTranslationDisplay,
                  save: translationDisplaySave,
                ),
              ),
          ],
        ),
        _banner(settingsError),
        const SizedBox(height: 24), // mb-6
        const RaftSettingsSectionHeader(
          label: 'Date & time',
          glyph: RaftGlyph.clock,
        ),
        RaftSettingsRowGroup(
          key: const ValueKey('date-time-card'),
          rows: [
            _row(
              key: const ValueKey('timezone-row'),
              wrap: _anchored('timezone'),
              title: 'Timezone',
              save: timezoneSave,
              control: _select(
                context,
                key: const ValueKey('timezone-select'),
                label: 'Timezone',
                placeholder: 'Timezone',
                value: timezone,
                options: timezoneOptions,
                onChanged: onTimezone,
                save: timezoneSave,
                unlisted: timezoneUnlisted,
                hideSelected: true,
              ),
            ),
            _row(
              key: const ValueKey('time-format-row'),
              wrap: _anchored('time-format'),
              title: 'Time format',
              save: timeFormatSave,
              control: _segmented(
                context,
                key: const ValueKey('time-format'),
                label: 'Time format',
                value: timeFormat,
                options: const [('12h', '12-hour'), ('24h', '24-hour')],
                onChanged: onTimeFormat,
                save: timeFormatSave,
              ),
            ),
          ],
        ),
        _banner(settingsError),
        const SizedBox(height: 24), // mb-6
      ],
    );
  }
}
