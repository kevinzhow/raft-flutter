import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/attachment_disk_cache.dart';
import '../data/cache_budget.dart';
import '../data/cache_clear.dart';
import '../data/workspace_controller.dart';
import '../platform/video_cache.dart';
import 'message_history_settings.dart';
import 'local_error_diagnostics.dart';
import 'computer_detail_view.dart' show computerFileSize;

class StorageSettingsPage extends StatefulWidget {
  const StorageSettingsPage({
    super.key,
    this.cache,
    this.coordinator,
    this.workspace,
    this.videoAccount,
  });
  final WorkspaceController? workspace;

  final VideoCacheAccount? videoAccount;

  final AttachmentDiskCache? cache;

  final CacheClear? coordinator;

  @override
  State<StorageSettingsPage> createState() => _StorageSettingsPageState();
}

class _StorageSettingsPageState extends State<StorageSettingsPage> {
  late final AttachmentDiskCache? cache =
      widget.cache ?? AttachmentDiskCache.installed;

  late final CacheClear coordinator = widget.coordinator ?? CacheClear.instance;

  late int budget = CacheBudget.stored();

  late final VideoCacheAccount? videoAccount =
      widget.videoAccount ?? _accountOf(widget.workspace);
  bool clearingVideos = false;

  static VideoCacheAccount? _accountOf(WorkspaceController? workspace) {
    final user = workspace?.client.user?.id;
    if (workspace == null || user == null || user.isEmpty) return null;
    return VideoCacheAccount(workspace.client.origin, user);
  }

  int? attachmentBytes, publicBytes;
  int? get bytes => switch ((attachmentBytes, publicBytes)) {
    (final a?, final b?) => a + b,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    unawaited(measure());
  }

  Future<void> measure() async {
    final attachments =
        await cache?.sizeBytes(
          namespace: AttachmentCacheNamespace.attachments,
        ) ??
        0;
    final public =
        await cache?.sizeBytes(namespace: AttachmentCacheNamespace.public) ?? 0;
    if (!mounted) return;
    setState(() {
      attachmentBytes = attachments;
      publicBytes = public;
    });
  }

  Future<void> chooseBudget(int? value) async {
    if (value == null || value == budget) return;
    setState(() => budget = value);
    unawaited(CacheBudget.save(value));
    await cache?.setMaxBytes(value);
    if (mounted) await measure();
  }

  Future<void> clearVideos(VideoCacheAccount account) async {
    setState(() => clearingVideos = true);
    var left = 0;
    try {
      await VideoCache.clear(account);
      left = await VideoCache.sizeBytes(account);
    } on Object {
      left = -1;
    }
    if (!mounted) return;
    setState(() => clearingVideos = false);
    showRaftToast(
      context,
      left == 0
          ? 'Video cache cleared.'
          : 'Some of the video cache could not be cleared. Try again.',
      tone: left == 0 ? RaftToastRecipeTone.success : RaftToastRecipeTone.error,
    );
  }

  Widget videoCache(
    BuildContext context,
    VideoCacheAccount account,
    RaftSettingsText text,
  ) => RaftSettingsPreference(
    gapBefore: RaftSpace.x6,
    title: 'Video cache',
    description: 'Videos you watch are kept on this device so they play again without downloading. They are removed when you sign out.',
    child: ValueListenableBuilder<int?>(
      valueListenable: VideoCache.watchSize(account),
      builder: (context, bytes, _) => Row(
        children: [
          Expanded(
            child: Semantics(
              key: const Key('storage-video-size'),
              container: true,
              liveRegion: true,
              child: Text(
                bytes == null
                    ? raftText(context, 'Calculating…')
                    : raftFormat(context, 'Video cache: {size}', {
                        'size': computerFileSize(bytes),
                      }),
                style: text.description,
              ),
            ),
          ),
          const SizedBox(width: RaftSpace.x3),
          RaftSettingsRecipeButton(
            key: const Key('storage-video-clear'),
            label: 'Clear',
            glyph: RaftGlyph.trash2,
            onPressed: bytes == null || bytes == 0 || clearingVideos
                ? null
                : () => clearVideos(account),
          ),
        ],
      ),
    ),
  );

  Future<void> confirmClear() async {
    final cleared = await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        surfaceKey: const ValueKey('storage-clear-dialog'),
        confirmKey: const Key('storage-clear-confirm'),
        title: raftText(context, 'Clear Cache'),
        message: raftText(
          context,
          'Downloaded attachments and previews, profile pictures and icons, and temporary preview files are removed from this device. They are downloaded again the next time you open them. Files that are open right now are kept, and so are your sign-in, drafts, settings, files you saved and files shared to Raft.',
        ),
        confirmLabel: raftText(context, 'Clear Cache'),
        cancelLabel: raftText(context, 'Keep Cache'),
        loadingLabel: raftText(context, 'Clearing…'),
        onConfirm: () async {
          final result = await coordinator.run();
          if (!result.ok) {
            throw const RaftUserError(
              'Some of the cache could not be cleared. Try again.',
            );
          }
        },
      ),
    );
    if (cleared != true || !mounted) return;
    unawaited(measure());
    showRaftToast(context, 'Cache cleared.', tone: RaftToastRecipeTone.success);
  }

  @override
  Widget build(BuildContext context) {
    final text = RaftSettingsText(RaftTokens.of(context));
    final size = bytes;
    Widget row(Key key, String label, int? value) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: RaftSpace.x1),
        Row(
          children: [
            Expanded(
              child: Text(raftText(context, label), style: text.description),
            ),
            Text(
              key: key,
              value == null ? '…' : computerFileSize(value),
              style: text.description,
            ),
          ],
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.workspace case final w?)
          MessageHistorySettings.forWorkspace(w),
        const RaftSettingsSectionHeader(
          label: 'Storage',
          glyph: RaftGlyph.hardDrive,
        ),
        RaftSettingsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RaftSettingsPreference(
                title: 'Cache',
                description: 'Attachments, previews, profile pictures and icons you open are kept on this device so they open again without downloading. Your sign-in, drafts, settings and files you saved are not part of the cache.',
                child: Semantics(
                  key: const Key('storage-size'),
                  container: true,
                  liveRegion: true,
                  child: Text(
                    size == null
                        ? raftText(context, 'Calculating…')
                        : raftFormat(context, 'Cache size: {size}', {
                            'size': computerFileSize(size),
                          }),
                    style: text.description,
                  ),
                ),
              ),
              const SizedBox(height: RaftSpace.x3),
              row(
                const Key('storage-attachments-size'),
                'Attachments and previews',
                attachmentBytes,
              ),
              row(
                const Key('storage-public-size'),
                'Profile pictures and icons',
                publicBytes,
              ),
              const SizedBox(height: RaftSpace.x4),
              RaftSettingsPreference(
                title: 'Cache limit',
                description: 'The most space the cache may use on this device. When it is full, the attachments and previews you opened longest ago are removed first. Profile pictures and icons keep their own small limit.',
                child: RaftSelectField<int>(
                  key: const Key('storage-budget'),
                  label: 'Cache limit',
                  value: budget,
                  items: [
                    for (final tier in attachmentCacheBudgetTiers)
                      RaftSelectItem(
                        value: tier,
                        label: CacheBudget.label(tier),
                        labelKey: Key('storage-budget-$tier'),
                      ),
                  ],
                  onChanged: cache == null ? null : chooseBudget,
                ),
              ),
              const SizedBox(height: RaftSpace.x4),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: RaftSettingsRecipeButton(
                  key: const Key('storage-clear'),
                  label: 'Clear Cache',
                  glyph: RaftGlyph.trash2,
                  onPressed: cache == null || size == null
                      ? null
                      : confirmClear,
                ),
              ),
              if (videoAccount case final account? when VideoCache.enabled)
                videoCache(context, account, text),
            ],
          ),
        ),
        const SizedBox(height: RaftSpace.x6),
        const LocalErrorDiagnosticsCard(),
        const SizedBox(height: RaftSpace.x6),
      ],
    );
  }
}
