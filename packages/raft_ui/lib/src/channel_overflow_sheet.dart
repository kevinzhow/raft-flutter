import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import 'channel_header.dart' show raftCollapseWhitespace;
import 'panel_edge.dart';
import 'side_panel_frame.dart';
import 'panel_layout.dart';
import 'raft/icon_tile.dart';
import 'tokens/tokens.dart';
import 'design_primitives.dart';
import 'dialog_card.dart';
import 'dialog_surface.dart';
import 'icons.dart';
import 'indicators.dart';
import 'interaction.dart';
import 'adaptive_workspace.dart';
import 'list_items.dart' show RaftSectionHeader;
import 'localization.dart';
import 'mounted_avatar_recipe.dart';
import 'inline_badge_editor.dart' show RaftTouchTargetExpander;
import 'tooltip.dart';
import 'recipes/button_variants.g.dart';
import 'raft/ui_tokens.dart';
import 'raft/button.dart';
import 'raft/list_row.dart';
import 'raft/switch.dart';
import 'channel_settings_sheet.dart' show RaftSheetSwitchRow;
import 'settings_controls.dart' show RaftSettingsRecipeButton;
import 'space.dart';
import 'status_bar.dart';
import 'text_scaling.dart' show RaftScaled;
import 'page_tokens.dart';
import 'error_presentation.dart' show RaftErrorBanner;
import 'theme.dart';

class RaftOverflowSheet extends StatelessWidget {
  const RaftOverflowSheet({
    super.key,
    required this.title,
    required this.onClose,
    required this.children,
    this.badge,
    this.badgeTone = RaftBadgeRecipeVariant.success,
    this.subtitle,
    this.closeLabel = 'Close Channel Details and Settings',
    this.bodyKey,
    this.page = false,
    this.details = false,
    this.identityAction,
    this.identityContent,
    this.archived = false,
    this.headerWrapper,
  });

  final String title;

  final String? badge;
  final RaftBadgeRecipeVariant badgeTone;

  final String? subtitle;
  final String closeLabel;
  final VoidCallback onClose;
  final Key? bodyKey;

  final bool page;

  final bool details, archived;
  final Widget? identityAction, identityContent;
  final Widget Function(BuildContext, Widget)? headerWrapper;
  final List<Widget> children;

  static double widthFor(double viewport) => math.min(viewport, 544);

  @override
  Widget build(BuildContext context) {
    if (details) return _detailsSurface(context);
    final t = RaftTokens.of(context);
    final size = MediaQuery.sizeOf(context);
    final mobile = size.width < RaftLayoutMetrics.desktopBreakpoint;
    const headerHeight = RaftMetrics.brutalPanelHeader;
    final headerColor = t.colors['layer-drawer-header']!;
    final edge = t.colors['line-muted']!;
    final titleStyle = raftCssTextStyle(
      family: t.bodyFont,
      step: (16, 20),
      weight: FontWeight.w700,
      color: t.strong,
    );
    final subtitleColor = t.strong.withValues(alpha: .85);
    final grows = RaftScaled.grows(context);
    final identity = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  key: const ValueKey('channel-overflow-title-text'),
                  maxLines: grows ? null : 1,
                  overflow: grows ? TextOverflow.clip : TextOverflow.ellipsis,
                  style: titleStyle,
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 8),
                RaftBadge(
                  key: const ValueKey('channel-overflow-visibility-badge'),
                  label: raftText(context, badge!),
                  appearance: RaftBadgeRecipeAppearance.soft,
                  variant: badgeTone,
                  fontFamily: t.bodyFont,
                ),
              ],
            ],
          ),
        ),
        if (subtitle != null && subtitle!.isNotEmpty)
          Text(
            raftCollapseWhitespace(subtitle!),
            key: const ValueKey('channel-overflow-identity-desc'),
            maxLines: grows ? null : 1,
            overflow: grows ? TextOverflow.clip : TextOverflow.ellipsis,
            style: raftCssTextStyle(
              family: t.monoFont,
              step: RaftTextSteps.xs,
              color: subtitleColor,
            ),
          ),
      ],
    );
    final header = RaftStatusBarSource(
      color: headerColor,
      child: Container(
        height: grows ? null : headerHeight,
        constraints: grows
            ? const BoxConstraints(minHeight: headerHeight)
            : null,
        padding: grows
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
            : const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: headerColor,
          border: Border(bottom: BorderSide(color: edge, width: 1)),
        ),
        child: Row(
          children: [
            if (mobile) ...[
              RaftTouchTargetExpander(
                minSize: const Size.square(RaftMetrics.touchTarget),
                child: RaftSettingsRecipeButton(
                  key: const ValueKey('channel-overflow-back'),
                  label: '',
                  variant: RaftButtonRecipeVariant.default_,
                  glyph: RaftGlyph.arrowLeft,
                  glyphSize: 16,
                  size: RaftButtonRecipeSize.iconSm,
                  semanticLabel: raftText(context, closeLabel),
                  onPressed: onClose,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(child: identity),
          ],
        ),
      ),
    );

    return _OverflowDrawerFrame(
      page: page,
      child: Column(
        children: [
          header,
          Expanded(
            child: CustomScrollView(
              key: bodyKey,
              slivers: [
                for (final (i, child) in children.indexed)
                  SliverPadding(
                    padding: EdgeInsets.only(
                      top: i == 0 ? 8 : 0,
                      bottom: i == children.length - 1 ? 8 : 0,
                    ),
                    sliver: child is RaftOverflowPanelBody
                        ? RaftOverflowPanelBody.sliver(
                            key: child.key,
                            children: child.children,
                          )
                        : SliverToBoxAdapter(child: child),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailsSurface(BuildContext context) {
    final t = RaftTokens.of(context);
    return ColoredBox(
      key: const ValueKey('channel-details'),
      color: t.ui.layerCanvas,
      child: SizedBox.expand(
        key: const ValueKey('channel-overflow-sheet'),
        child: Column(
          children: [
            _ChannelDetailsHeader(
              page: page,
              onClose: onClose,
              closeLabel: closeLabel,
              headerWrapper: headerWrapper,
            ),
            Expanded(
              child: CustomScrollView(
                key: bodyKey,
                slivers: [
                  SliverToBoxAdapter(
                    child:
                        identityContent ??
                        _ChannelDetailsIdentity(
                          title: title,
                          badge: badge,
                          description: subtitle,
                          action: identityAction,
                          archived: archived,
                        ),
                  ),
                  for (final child in children)
                    if (child is RaftOverflowPanelBody)
                      SliverPadding(
                        key: const Key('channel-settings-panel'),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          16 + MediaQuery.paddingOf(context).bottom,
                        ),
                        sliver: SliverList.list(children: child.children),
                      )
                    else
                      SliverToBoxAdapter(child: child),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChannelDetailsHeader extends StatelessWidget {
  const _ChannelDetailsHeader({
    required this.page,
    required this.onClose,
    this.closeLabel = 'Close Channel Details and Settings',
    this.headerWrapper,
  });
  final Widget Function(BuildContext, Widget)? headerWrapper;
  final bool page;
  final VoidCallback onClose;
  final String closeLabel;

  @override
  Widget build(BuildContext context) {
    final header = RaftPanelHeaderBar(
      title: raftText(context, 'Details'),
      background: RaftTokens.of(context).ui.layerCanvas,
      bottomRule: true,
      bottomBorder: page
          ? null
          : RaftSidePanelFrame.headerRule(RaftTokens.of(context)),
      onBack: page ? onClose : null,
      backKey: const ValueKey('channel-overflow-back'),
      backTooltip: raftText(context, 'Back'),
      actions: [
        if (!page)
          RaftPanelAction(
            key: const ValueKey('channel-details-close'),
            glyph: RaftGlyph.x,
            tooltip: raftText(context, closeLabel),
            onPressed: onClose,
            minHitExtent: RaftMetrics.touchTarget,
          ),
      ],
    );
    return headerWrapper?.call(context, header) ?? header;
  }
}

class _ChannelDetailsIdentity extends StatefulWidget {
  const _ChannelDetailsIdentity({
    required this.title,
    required this.badge,
    required this.description,
    required this.action,
    required this.archived,
  });
  final bool archived;
  final String title;
  final String? badge, description;
  final Widget? action;

  @override
  State<_ChannelDetailsIdentity> createState() =>
      _ChannelDetailsIdentityState();
}

class _ChannelDetailsIdentityState extends State<_ChannelDetailsIdentity> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final description = widget.description?.trim() ?? '';
    final style = t.scale(RaftTypeScale.callout);
    final grows = RaftScaled.grows(context);
    final badges = <Widget>[
      if (widget.badge != null)
        RaftBadge(
          key: const ValueKey('channel-overflow-visibility-badge'),
          label: raftText(context, widget.badge!),
          appearance: RaftBadgeRecipeAppearance.outline,
        ),
      if (widget.archived)
        RaftBadge(
          label: raftText(context, 'Archived'),
          appearance: RaftBadgeRecipeAppearance.soft,
          variant: RaftBadgeRecipeVariant.muted,
        ),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final stacked = grows || box.maxWidth < 320;
        final identity = Row(
          children: [
            RaftIconTile(
              glyph: widget.badge == 'Private'
                  ? RaftGlyph.lock
                  : widget.badge == 'Direct message'
                  ? RaftGlyph.user
                  : RaftGlyph.hash,
            ),
            const SizedBox(width: RaftSpace.x3),
            Flexible(
              child: Semantics(
                header: true,
                child: Text(
                  widget.title,
                  key: const ValueKey('channel-overflow-title-text'),
                  maxLines: grows ? null : 1,
                  overflow: grows ? TextOverflow.clip : TextOverflow.ellipsis,
                  style: t.scale(RaftTypeScale.headline),
                ),
              ),
            ),
            if (!stacked)
              for (final badge in badges) ...[
                const SizedBox(width: RaftSpace.x3),
                badge,
              ],
          ],
        );
        return Padding(
          key: const ValueKey('channel-details-identity'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!stacked && widget.action != null)
                Row(
                  children: [
                    Expanded(child: identity),
                    const SizedBox(width: RaftSpace.x3),
                    widget.action!,
                  ],
                )
              else
                identity,
              if (stacked && (badges.isNotEmpty || widget.action != null)) ...[
                const SizedBox(height: RaftSpace.x3),
                Wrap(
                  spacing: RaftSpace.x3,
                  runSpacing: RaftSpace.x3,
                  children: [...badges, ?widget.action],
                ),
              ],
              if (description.isNotEmpty) ...[
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, box) {
                    final painter = TextPainter(
                      text: TextSpan(text: description, style: style),
                      textDirection: Directionality.of(context),
                      textScaler: MediaQuery.textScalerOf(context),
                      maxLines: 3,
                    )..layout(maxWidth: box.maxWidth);
                    final overflow = painter.didExceedMaxLines;
                    painter.dispose();
                    return Column(
                      key: const ValueKey('channel-overflow-identity-desc'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          description,
                          key: const ValueKey(
                            'channel-settings-description-readonly',
                          ),
                          style: style,
                          maxLines: expanded ? null : 3,
                          overflow: expanded
                              ? TextOverflow.clip
                              : TextOverflow.ellipsis,
                        ),
                        if (overflow)
                          RaftTextLink(
                            label: raftText(
                              context,
                              expanded ? 'Show less' : 'Show more',
                            ),
                            onPressed: () =>
                                setState(() => expanded = !expanded),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class RaftOverflowBareSheet extends StatelessWidget {
  const RaftOverflowBareSheet({
    super.key,
    required this.child,
    this.page = false,
    this.details = false,
    this.onClose,
    this.headerWrapper,
  }) : assert(!details || onClose != null);
  final Widget child;
  final bool page, details;
  final VoidCallback? onClose;
  final Widget Function(BuildContext, Widget)? headerWrapper;

  @override
  Widget build(BuildContext context) {
    if (!details) return _OverflowDrawerFrame(page: page, child: child);
    return ColoredBox(
      key: const ValueKey('channel-details'),
      color: RaftTokens.of(context).ui.layerCanvas,
      child: SizedBox.expand(
        key: const ValueKey('channel-overflow-sheet'),
        child: Column(
          children: [
            if (!page)
              _ChannelDetailsHeader(
                page: false,
                onClose: onClose!,
                headerWrapper: headerWrapper,
              ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _OverflowDrawerFrame extends StatelessWidget {
  const _OverflowDrawerFrame({required this.page, required this.child});
  final bool page;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final size = MediaQuery.sizeOf(context);
    final paper = t.colors['layer-drawer']!;
    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        key: const ValueKey('channel-overflow-sheet'),
        width: page
            ? size.width
            : math.min(
                size.width,
                t.size('size.channelOverflowDrawer', fallback: 448),
              ),
        height: double.infinity,
        child: Material(
          color: paper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(page ? 0 : 12),
          ),
          clipBehavior: Clip.antiAlias,
          child: Container(
            decoration: BoxDecoration(
              border: RaftPanelEdge.left(context, RaftPanelEdgeStyle.drawer),
            ),
            child: DefaultTextStyle.merge(
              style: TextStyle(fontFamily: t.bodyFont, color: t.strong),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class RaftOverflowPanelBody extends StatelessWidget {
  const RaftOverflowPanelBody({super.key, required this.children})
    : _sliver = false;

  const RaftOverflowPanelBody.sliver({super.key, required this.children})
    : _sliver = true;
  final List<Widget> children;
  final bool _sliver;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (_sliver) {
      final decoration = BoxDecoration(
        border: Border(top: BorderSide(color: t.colors['line-muted']!)),
      );
      return DecoratedSliver(
        key: const ValueKey('channel-settings-panel'),
        decoration: decoration,
        sliver: SliverPadding(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            16 + MediaQuery.paddingOf(context).bottom,
          ).add(decoration.padding),
          sliver: SliverList.list(children: children),
        ),
      );
    }
    return Container(
      key: const ValueKey('channel-settings-panel'),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.colors['line-muted']!)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class RaftOverflowGroupHeading extends StatelessWidget {
  const RaftOverflowGroupHeading({
    super.key,
    required this.title,
    this.description,
    this.bottom = 12,
  });
  final String title;
  final String? description;
  final double bottom;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Padding(
      padding: EdgeInsets.only(top: t.formSectionWeb ? 16 : 20, bottom: bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            raftText(context, title),
            style: t.formSectionTitle(
              raftCssTextStyle(
                family: t.bodyFont,
                step: RaftTextSteps.base,
                weight: FontWeight.w700,
                color: t.strong,
              ),
            ),
          ),
          if (description != null) ...[
            SizedBox(height: t.formSectionWeb ? 2 : 4),
            Text(
              raftText(context, description!),
              style: t.formSectionDescription(
                raftCssTextStyle(
                  family: t.bodyFont,
                  step: RaftTextSteps.xs,
                  color: t.colors['foreground-muted'],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class RaftChannelInfoForm extends StatelessWidget {
  const RaftChannelInfoForm({
    super.key,
    required this.nameController,
    required this.descriptionController,
    required this.onCancel,
    required this.onSave,
    this.nameEnabled = true,
    this.descriptionEnabled = true,
    this.nameHint,
    this.descriptionHint,
    this.onSubmitName,
    this.canCancel = false,
    this.canSave = false,
    this.saving = false,
    this.savedLabel,
  });
  final TextEditingController nameController, descriptionController;
  final bool nameEnabled, descriptionEnabled, canCancel, canSave, saving;
  final String? nameHint, descriptionHint;
  final ValueChanged<String>? onSubmitName;
  final VoidCallback onCancel, onSave;

  final String? savedLabel;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final hairline = t.colors['line-muted']!;
    final details = descriptionHint != null;
    final cancelButton = RaftSettingsRecipeButton(
      key: const ValueKey('channel-settings-discard-draft'),
      label: 'Cancel',
      variant: details
          ? RaftButtonRecipeVariant.ghost
          : RaftButtonRecipeVariant.outline,
      size: details ? RaftButtonRecipeSize.md : RaftButtonRecipeSize.sm,
      onPressed: !canCancel || saving ? null : onCancel,
    );
    final saveButton = RaftSettingsRecipeButton(
      key: const ValueKey('channel-settings-save-inline'),
      label: saving ? 'Saving…' : (savedLabel ?? 'Save'),
      glyph: savedLabel != null && !saving ? RaftGlyph.check : null,
      glyphSize: 12,
      variant: savedLabel != null
          ? RaftButtonRecipeVariant.success
          : RaftButtonRecipeVariant.accent,
      size: details ? RaftButtonRecipeSize.md : RaftButtonRecipeSize.sm,
      onPressed: !canSave || saving ? null : onSave,
    );
    return Container(
      padding: details
          ? const EdgeInsets.fromLTRB(16, 16, 16, 0)
          : const EdgeInsets.only(bottom: 20),
      decoration: details
          ? null
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: hairline)),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftProductFormField(
            label: 'Name',
            required: true,
            labelWeight: FontWeight.w500,
            family: t.bodyFont,
            hint: nameHint,
            child: RaftDialogTextInput(
              fieldKey: const ValueKey('channel-settings-name'),
              controller: nameController,
              placeholder: 'e.g. ai-research',
              enabled: nameEnabled,
              onSubmitted: onSubmitName,
            ),
          ),
          const SizedBox(height: 12),
          RaftProductFormField(
            label: 'Description',
            optional: true,
            hint: descriptionHint,
            labelWeight: FontWeight.w500,
            family: t.bodyFont,
            child: RaftDialogTextInput(
              fieldKey: const ValueKey('channel-settings-description'),
              controller: descriptionController,
              placeholder: 'What is this channel about?',
              multiline: true,
              enabled: descriptionEnabled,
            ),
          ),
          const SizedBox(height: 12),
          if (RaftScaled.grows(context))
            Wrap(
              alignment: details ? WrapAlignment.start : WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: details
                  ? [saveButton, cancelButton]
                  : [cancelButton, saveButton],
            )
          else
            Row(
              mainAxisAlignment: details
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.end,
              children: [
                details ? saveButton : cancelButton,
                const SizedBox(width: 8),
                details ? cancelButton : saveButton,
              ],
            ),
        ],
      ),
    );
  }
}

@immutable
class RaftOverflowAction {
  const RaftOverflowAction({
    required this.label,
    required this.glyph,
    required this.onPressed,
    this.danger = false,
    this.warning = false,
    this.disabled = false,
    this.id,
    this.semanticLabel,
  });
  final String label;
  final RaftGlyph glyph;
  final VoidCallback? onPressed;
  final bool danger, warning, disabled;

  final String? id;
  final String? semanticLabel;
}

class RaftOverflowActions extends StatelessWidget {
  const RaftOverflowActions({
    super.key,
    required this.title,
    required this.actions,
    this.details = false,
  });
  final String title;
  final List<RaftOverflowAction> actions;
  final bool details;
  @override
  Widget build(BuildContext context) {
    if (details) {
      return Padding(
        padding: const EdgeInsets.only(top: 24),
        child: RaftListRowGroup(
          key: const ValueKey('channel-settings-lifecycle-group'),
          children: [
            for (final action in actions)
              RaftListRow(
                key: action.id == null ? null : ValueKey<String>(action.id!),
                variant: RaftListRowVariant.plain,
                tone: action.danger
                    ? RaftListRowTone.danger
                    : action.warning
                    ? RaftListRowTone.warning
                    : RaftListRowTone.normal,
                semanticLabel: action.semanticLabel,
                disabled: action.disabled,
                onPressed: action.onPressed,
                children: [
                  RaftListRowIcon(action.glyph),
                  RaftListRowBody(children: [RaftListRowTitle(action.label)]),
                ],
              ),
          ],
        ),
      );
    }
    final t = RaftTokens.of(context);
    return Padding(
      key: const ValueKey('channel-settings-lifecycle-group'),
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            raftText(context, title),
            style: t.formSectionTitle(
              raftCssTextStyle(
                family: t.bodyFont,
                step: RaftTextSteps.base,
                weight: FontWeight.w700,
                color: t.strong,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Column(
            key: const ValueKey('channel-settings-action-zone'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                RaftSettingsRecipeButton(
                  key: actions[i].id == null
                      ? null
                      : ValueKey<String>(actions[i].id!),
                  label: actions[i].label,
                  glyph: actions[i].glyph,
                  glyphSize: 14,
                  variant: actions[i].danger
                      ? RaftButtonRecipeVariant.danger
                      : RaftButtonRecipeVariant.outline,
                  size: RaftButtonRecipeSize.md,
                  expand: true,
                  semanticLabel: actions[i].semanticLabel,
                  onPressed: actions[i].disabled ? null : actions[i].onPressed,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

RaftListRow raftDetailsPreferenceRow(
  BuildContext context,
  RaftSheetSwitchRow row, {
  bool busy = false,
}) => RaftListRow(
  key: row.control != null ? row.key : null,
  variant: RaftListRowVariant.plain,
  interactive: false,
  children: [
    RaftListRowBody(
      children: [
        RaftListRowTitle(raftText(context, row.title)),
        if (row.description.isNotEmpty)
          RaftListRowDescription(
            raftText(context, row.description),
            wrap: true,
          ),
        if (row.control case final control?) ...[
          const SizedBox(height: 8),
          control,
        ],
      ],
    ),
    if (row.control == null)
      Visibility(
        visible: !row.pending,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: RaftSwitch(
          key: row.key,
          value: row.value,
          size: RaftSwitchSize.md,
          semanticLabel: raftText(context, row.title),
          minimumTargetSize: 0,
          onChanged: busy || row.pending ? null : row.onChanged,
        ),
      ),
  ],
);

RaftListRow raftDetailsActionRow({
  required String title,
  required String description,
  required Widget action,
  Key? key,
}) => RaftListRow(
  key: key,
  variant: RaftListRowVariant.plain,
  interactive: false,
  children: [
    RaftListRowBody(
      children: [
        LayoutBuilder(
          builder: (context, size) {
            final label = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RaftListRowTitle(title),
                RaftListRowDescription(description, wrap: true),
              ],
            );
            return size.maxWidth < 260 || RaftScaled.grows(context)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [label, action],
                  )
                : Row(
                    spacing: 12,
                    children: [
                      Expanded(child: label),
                      action,
                    ],
                  );
          },
        ),
      ],
    ),
  ],
);

Widget raftDetailsSettingsGroup(
  BuildContext context,
  String title,
  RaftGlyph icon,
  List<Widget> rows, {
  Key? key,
}) => Padding(
  key: key,
  padding: const EdgeInsets.only(top: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      RaftSectionHeader(
        label: raftText(context, title),
        icon: RaftIcon(icon, size: 16),
      ),
      RaftListRowGroup(children: rows),
    ],
  ),
);

@immutable
class RaftStripMember {
  const RaftStripMember({required this.label, required this.avatar});
  final String label;
  final Widget avatar;
}

class RaftMembersStrip extends StatelessWidget {
  const RaftMembersStrip({
    super.key,
    required this.heading,
    required this.summary,
    required this.members,
    required this.onOpen,
    this.loading = false,
    this.details = false,
    this.onAdd,
    this.addLabel = 'Add member',
  });
  static const maxRows = 3;
  static const double tile = 36, gap = 8;
  final String heading, summary, addLabel;
  final List<RaftStripMember> members;
  final bool loading;
  final bool details;
  final VoidCallback onOpen;
  final VoidCallback? onAdd;

  static int columnsFor(double width) =>
      width <= 0 ? 7 : math.max(1, ((width + gap) / (tile + gap)).floor());

  static double detailsTile(BuildContext context) =>
      !RaftAdaptiveWorkspace.compactOf(context) &&
          !RaftInteraction.of(context).touch
      ? 27
      : 35;

  static int visibleLimit(int total, int columns) {
    final capacity = maxRows * columns;
    return total + 1 <= capacity ? total : math.max(0, capacity - 2);
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final muted = t.colors['foreground-muted']!;
    final headingStyle = t.formSectionTitle(
      raftCssTextStyle(
        family: t.bodyFont,
        step: RaftTextSteps.base,
        weight: FontWeight.w700,
        color: t.strong,
      ),
    );
    final summaryStyle = raftCssTextStyle(
      family: t.bodyFont,
      step: RaftTextSteps.xs,
      weight: FontWeight.w700,
      color: muted,
    );
    final headingText = Text(
      raftText(context, heading),
      key: const ValueKey('channel-overflow-members-heading'),
      style: headingStyle,
    );
    final chevron = RaftIcon(
      RaftGlyph.chevronRight,
      size: 14,
      color: summaryStyle.color,
    );
    final tileSize = details ? detailsTile(context) : tile;
    final grid = LayoutBuilder(
      builder: (context, constraints) {
        final columns = details
            ? math.max(
                1,
                ((constraints.maxWidth + gap) / (tileSize + gap)).floor(),
              )
            : columnsFor(constraints.maxWidth);
        final limit = visibleLimit(members.length, columns);
        final shown = members.take(limit).toList();
        final overflow = members.length - shown.length;
        return Wrap(
          key: const ValueKey('channel-overflow-members-grid'),
          spacing: gap,
          runSpacing: gap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (loading)
              for (var i = 0; i < 3; i++)
                SizedBox.square(
                  key: ValueKey('channel-overflow-member-skeleton-$i'),
                  dimension: tileSize,
                  child: RaftSkeleton(
                    variant: details
                        ? RaftSkeletonVariant.block
                        : RaftSkeletonVariant.circle,
                    width: tileSize,
                    height: tileSize,
                  ),
                ),
            if (!loading)
              for (final member in shown)
                RaftTooltip(
                  message: member.label,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onOpen,
                    child: Semantics(
                      button: !details,
                      label: member.label,
                      excludeSemantics: true,
                      child: member.avatar,
                    ),
                  ),
                ),
            if (!loading && overflow > 0)
              GestureDetector(
                key: const ValueKey('channel-overflow-members-more'),
                behavior: HitTestBehavior.opaque,
                onTap: onOpen,
                child: _TextTile(
                  '+$overflow',
                  extent: details ? tileSize : null,
                ),
              ),
            if (onAdd != null)
              RaftTooltip(
                message: raftText(context, addLabel),
                child: details
                    ? CustomPaint(
                        painter: _DashedEdgePainter(
                          color: muted,
                          width: 1.5,
                          radius: 4,
                        ),
                        child: RaftButton(
                          key: const Key('channel-overflow-members-add-tile'),
                          glyph: RaftGlyph.userPlus,
                          glyphSize: tileSize == 27 ? 16 : 20,
                          semanticLabel: raftText(context, addLabel),
                          visualHeight: tileSize,
                          visualWidth: tileSize,
                          uiVariant: RaftButtonVariant.ghost,
                          uiSize: RaftButtonSize.iconSm,
                          onPressed: loading ? null : onAdd,
                        ),
                      )
                    : GestureDetector(
                        key: const ValueKey(
                          'channel-overflow-members-add-tile',
                        ),
                        behavior: HitTestBehavior.opaque,
                        onTap: loading ? null : onAdd,
                        child: Semantics(
                          button: true,
                          label: raftText(context, addLabel),
                          excludeSemantics: true,
                          child: Opacity(
                            opacity: loading ? .4 : 1,
                            child: const _TextTile(
                              '+',
                              dashed: true,
                              large: true,
                            ),
                          ),
                        ),
                      ),
              ),
          ],
        );
      },
    );
    if (details) {
      return Padding(
        key: const ValueKey('channel-overflow-members-strip'),
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
        child: RaftListRowGroup(
          key: const Key('channel-overflow-members-card'),
          children: [
            RaftListRow(
              key: const ValueKey('channel-overflow-members-entry'),
              variant: RaftListRowVariant.plain,
              onPressed: onOpen,
              children: [
                RaftListRowBody(
                  children: [
                    RaftListRowTitle(
                      raftText(context, heading),
                      key: const Key('channel-overflow-members-heading'),
                    ),
                  ],
                ),
                Flexible(child: RaftListRowValue(summary)),
                const RaftListRowChevron(),
              ],
            ),
            RaftListRow(
              variant: RaftListRowVariant.plain,
              interactive: false,
              attached: true,
              children: [Expanded(child: grid)],
            ),
          ],
        ),
      );
    }
    return Padding(
      key: const ValueKey('channel-overflow-members-strip'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            child: GestureDetector(
              key: const ValueKey('channel-overflow-members-entry'),
              behavior: HitTestBehavior.opaque,
              onTap: onOpen,
              child: RaftScaled.grows(context)
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        headingText,
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Flexible(child: Text(summary, style: summaryStyle)),
                            const SizedBox(width: 4),
                            chevron,
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        headingText,
                        const SizedBox(width: 8),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Flexible(
                                child: Text(
                                  summary,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: summaryStyle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              chevron,
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 8),
          grid,
        ],
      ),
    );
  }
}

class _TextTile extends StatelessWidget {
  const _TextTile(
    this.text, {
    this.dashed = false,
    this.large = false,
    this.extent,
  });
  final String text;
  final bool dashed, large;
  final double? extent;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final r = RaftMountedAvatarRecipe(
      t,
      RaftMountedAvatarContext.panelHeader,
      RaftMountedAvatarIdentity.human,
    );
    final frame = RaftMountedAvatarFrame(
      name: text,
      extent: extent,
      avatarContext: RaftMountedAvatarContext.panelHeader,
      child: Center(
        child: Text(
          text,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: t.bodyFont,
            fontSize: large ? 18 : 14,
            height: large ? 28 / 18 : 20 / 14,
            fontWeight: FontWeight.w700,
            color: r.placeholderForeground,
          ),
        ),
      ),
    );
    if (!dashed) return frame;
    return Stack(
      children: [
        frame,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _DashedEdgePainter(
                color: r.border,
                width: r.borderWidth,
                radius: r.radius,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedEdgePainter extends CustomPainter {
  const _DashedEdgePainter({
    required this.color,
    required this.width,
    required this.radius,
  });
  final Color color;
  final double width, radius;
  @override
  void paint(Canvas canvas, Size size) {
    final inset = width / 2;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - width,
      size.height - width,
    );
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          rect,
          Radius.circular(math.max(0, radius - inset)),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color;
    final dash = width * 3, space = width * 3;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + dash, metric.length)),
          paint,
        );
        d += dash + space;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedEdgePainter old) =>
      old.color != color || old.width != width || old.radius != radius;
}

class RaftUnsavedChangesPrompt extends StatelessWidget {
  const RaftUnsavedChangesPrompt({
    super.key,
    required this.message,
    required this.onKeepEditing,
    required this.onDiscard,
    this.onSaveAndClose,
    this.busy = false,
  });
  final String message;
  final VoidCallback onKeepEditing, onDiscard;

  final VoidCallback? onSaveAndClose;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftModalBackdrop(
      child: Semantics(
        role: SemanticsRole.dialog,
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: raftText(context, 'Unsaved changes'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: RaftDialogSurface(
            key: const ValueKey('channel-overflow-unsaved-prompt'),
            child: Padding(
              padding: const EdgeInsets.all(RaftSpace.x5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      raftText(context, 'Unsaved changes'),
                      style: t.scale(t.typeSlot('headline')),
                    ),
                  ),
                  const SizedBox(height: RaftSpace.x1_5),
                  Text(
                    raftText(context, message),
                    style: t.scale(
                      t.typeSlot('subhead'),
                      color: t.ui.foregroundMuted,
                    ),
                  ),
                  const SizedBox(height: RaftSpace.x5),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: RaftSpace.x2,
                    runSpacing: RaftSpace.x2,
                    children: [
                      RaftSettingsRecipeButton(
                        key: const ValueKey('channel-overflow-unsaved-keep'),
                        label: 'Keep editing',
                        variant: RaftButtonRecipeVariant.ghost,
                        size: RaftButtonRecipeSize.lg,
                        onPressed: busy ? null : onKeepEditing,
                      ),
                      RaftSettingsRecipeButton(
                        key: const ValueKey('channel-overflow-unsaved-discard'),
                        label: 'Discard changes',
                        variant: RaftButtonRecipeVariant.warning,
                        size: RaftButtonRecipeSize.lg,
                        onPressed: busy ? null : onDiscard,
                      ),
                      if (onSaveAndClose != null)
                        RaftSettingsRecipeButton(
                          key: const ValueKey('channel-overflow-unsaved-save'),
                          label: busy ? 'Saving…' : 'Save and close',
                          variant: RaftButtonRecipeVariant.accent,
                          size: RaftButtonRecipeSize.lg,
                          onPressed: busy ? null : onSaveAndClose,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<T?> showRaftOverflowSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showDialog<T>(
  context: context,
  barrierDismissible: false,
  barrierColor: RaftTokens.of(context).colors['layer-backdrop'],
  builder: builder,
);

class RaftOverflowNotice extends StatelessWidget {
  const RaftOverflowNotice(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: RaftErrorBanner(message),
  );
}

class RaftOverflowDmBody extends StatelessWidget {
  const RaftOverflowDmBody({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: child);
}

class RaftOverflowLoading extends StatelessWidget {
  const RaftOverflowLoading({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 32),
    child: Center(child: RaftSpinner()),
  );
}

class RaftOverflowFormError extends StatelessWidget {
  const RaftOverflowFormError(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: RaftErrorBanner(message),
  );
}
