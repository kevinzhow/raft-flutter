import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import 'human_avatar_option_tiles.dart';
import 'human_avatar_save.dart';
import 'sender_avatar_projection.dart' show raftUploadedHumanAvatar;

Future<void> showHumanAvatarBuilder(
  BuildContext context, {
  required RaftClient client,
  required String? avatarUrl,
  VoidCallback? onSaved,
}) => Navigator.of(context, rootNavigator: true).push(
  raftFormRoute<void>(
    context,
    guardUnsaved: false,
    dialogMaxWidth: 640,
    builder: (_) => HumanAvatarBuilderDialog(
      client: client,
      avatarUrl: avatarUrl,
      onSaved: onSaved,
    ),
  ),
);

class HumanAvatarBuilderDialog extends StatefulWidget {
  const HumanAvatarBuilderDialog({
    super.key,
    required this.client,
    required this.avatarUrl,
    this.onSaved,
    this.save = saveHumanAvatarRecipe,
  });
  final RaftClient client;

  final String? avatarUrl;

  final VoidCallback? onSaved;

  final Future<void> Function(RaftClient, RaftHumanAvatarRecipe) save;

  @override
  State<HumanAvatarBuilderDialog> createState() => _BuilderState();
}

class _BuilderState extends State<HumanAvatarBuilderDialog> {
  late RaftHumanAvatarRecipe recipe =
      RaftHumanAvatarRecipe.read(widget.avatarUrl) ??
      RaftHumanAvatarRecipe.defaults;
  late final RaftHumanAvatarRecipe? stored = RaftHumanAvatarRecipe.read(
    widget.avatarUrl,
  );
  late final bool replacesPhoto = raftUploadedHumanAvatar(widget.avatarUrl);
  HumanAvatarTab tab = HumanAvatarTab.background;
  bool saving = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Clears on the next choice, Shuffle or save; the dialog state is dropped when it closes.
  bool failed = false;
  late final String account =
      '${widget.client.authenticationGeneration}|${widget.client.user?.id}';

  bool get changed => stored == null || stored != recipe;

  void pick(RaftHumanAvatarField field, String id) {
    if (saving) return;
    setState(() {
      failed = false;
      recipe = recipe.withOption(field, id);
    });
  }

  void shuffle() => setState(() {
    failed = false;
    recipe = RaftHumanAvatarRecipe.randomLook();
  });

  void close() {
    if (!saving && mounted) Navigator.of(context).maybePop();
  }

  Future<void> save() async {
    if (saving || !changed) return;
    setState(() {
      saving = true;
      failed = false;
    });
    try {
      await widget.save(widget.client, recipe);
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSaved?.call();
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String tr(String s) => raftText(context, s);
    final body = _body(context, tr);
    final saveButton = RaftButton(
      key: const ValueKey('human-avatar-builder-save'),
      label: tr(saving ? 'Saving…' : 'Save'),
      uiVariant: RaftButtonVariant.primary,
      uiSize: RaftButtonSize.md,
      busy: saving,
      onPressed: changed && !saving ? save : null,
    );
    final cancel = RaftButton(
      key: const ValueKey('human-avatar-builder-cancel'),
      label: tr('Cancel'),
      uiVariant: RaftButtonVariant.ghost,
      uiSize: RaftButtonSize.md,
      onPressed: saving ? null : close,
    );
    return PopScope(
      canPop: !saving,
      child: RaftDismissScope(
        onDismiss: close,
        child: RaftFormFrame.sheetOf(context)
            ? RaftFormSheet(
                title: tr('Build an avatar'),
                onClose: saving ? null : close,
                body: body,
                commit: RaftButton(
                  key: const ValueKey('human-avatar-builder-save'),
                  label: tr(saving ? 'Saving…' : 'Save'),
                  uiVariant: RaftButtonVariant.primary,
                  uiSize: RaftButtonSize.md,
                  busy: saving,
                  onPressed: changed && !saving ? save : null,
                ),
              )
            : RaftDialog.shell(
                surfaceKey: const ValueKey('human-avatar-builder'),
                title: tr('Build an avatar'),
                maxWidth: 640,
                onClose: saving ? null : close,
                body: body,
                footer: [cancel, saveButton],
              ),
      ),
    );
  }

  Widget _body(BuildContext context, String Function(String) tr) {
    final look = recipe.serialize();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x4,
      children: [
        Row(
          spacing: RaftSpace.x4,
          children: [
            Semantics(
              image: true,
              label: tr('Avatar preview'),
              child: ExcludeSemantics(
                child: RaftAvatarSlot(
                  key: ValueKey('human-avatar-builder-preview:$look'),
                  name: '',
                  agent: false,
                  slot: RaftAvatarSlotContext.profileTile,
                  sizeOverride: 99,
                  avatarUrl: look,
                ),
              ),
            ),
            RaftButton(
              key: const ValueKey('human-avatar-builder-shuffle'),
              label: tr('Shuffle'),
              glyph: RaftGlyph.shuffle,
              uiVariant: RaftButtonVariant.standard,
              uiSize: RaftButtonSize.md,
              onPressed: saving ? null : shuffle,
            ),
          ],
        ),
        if (replacesPhoto)
          RaftBanner(
            key: const ValueKey('human-avatar-builder-replaces-photo'),
            status: RaftBannerRecipeStatus.info,
            size: RaftBannerRecipeSize.sm,
            glyph: RaftGlyph.info,
            description: tr('This replaces your current photo when you save.'),
          ),
        if (failed)
          RaftBanner(
            key: const ValueKey('human-avatar-builder-error'),
            status: RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.sm,
            glyph: RaftGlyph.triangleAlert,
            description: tr(
              "Couldn't save your avatar. Your old one is still there. Try saving again.",
            ),
          ),
        RaftTabs<HumanAvatarTab>(
          value: tab,
          onChanged: (next) => setState(() => tab = next),
          tabs: [
            for (final t in HumanAvatarTab.values)
              RaftTabItem(
                value: t,
                label: tr(t.label),
                itemKey: ValueKey('human-avatar-builder-tab-${t.name}'),
              ),
          ],
          gap: 12,
          panels: {
            tab: HumanAvatarTabPanel(
              tab: tab,
              recipe: recipe,
              disabled: saving,
              onPick: pick,
            ),
          },
        ),
      ],
    );
  }
}
