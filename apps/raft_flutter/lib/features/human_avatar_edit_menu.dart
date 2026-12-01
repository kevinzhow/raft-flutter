import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'human_avatar_builder_dialog.dart';
import 'human_avatar_flag.dart';

/// chooses a file and stores it the way that page does) and "Build an avatar"
/// avatar you upload or build another (product decision). "Build an avatar",
class HumanAvatarEditMenu extends StatefulWidget {
  const HumanAvatarEditMenu({
    super.key,
    required this.client,
    required this.avatarUrl,
    required this.avatar,
    required this.onUpload,
    this.workspace,
    this.busy = false,
    this.onBuilt,
  });

  final RaftClient client;

  final String? avatarUrl;

  final Widget avatar;

  final VoidCallback onUpload;
  final WorkspaceController? workspace;

  final bool busy;

  final VoidCallback? onBuilt;

  @override
  State<HumanAvatarEditMenu> createState() => _HumanAvatarEditMenuState();
}

class _HumanAvatarEditMenuState extends State<HumanAvatarEditMenu> {
  late bool builderOn = humanAvatarBuilderCached(widget.workspace);

  @override
  void initState() {
    super.initState();
    final w = widget.workspace;
    evaluateHumanAvatarBuilder(w).then((on) {
      if (mounted && on != null && on != builderOn) {
        setState(() => builderOn = on);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final label = raftText(context, 'Change avatar');
    final triggerLabel = widget.busy
        ? raftText(context, 'Uploading avatar')
        : label;
    return RaftDropdownMenu(
      label: label,
      enabled: !widget.busy,
      align: RaftDropdownAlign.start,
      sideOffset: 6,
      entries: [
        RaftMenuEntry(
          label: raftText(context, 'Upload a photo'),
          glyph: RaftGlyph.upload,
          onPressed: widget.onUpload,
        ),
        if (builderOn)
          RaftMenuEntry(
            label: raftText(context, 'Build an avatar'),
            glyph: RaftGlyph.smile,
            onPressed: () => showHumanAvatarBuilder(
              context,
              client: widget.client,
              avatarUrl: widget.avatarUrl,
              onSaved: widget.onBuilt,
            ),
          ),
      ],
      triggerBuilder: (context, focusNode, onPressed) => RaftInteractive(
        focusNode: focusNode,
        onPressed: widget.busy ? null : onPressed,
        semanticLabel: triggerLabel,
        busy: widget.busy,
        builder: (context, state) => _AvatarEditTrigger(
          avatar: widget.avatar,
          veil: widget.busy || state.hovered || state.focusVisible,
          focusVisible: state.focusVisible,
        ),
      ),
    );
  }
}

const double _circle = 999;

class _AvatarEditTrigger extends StatelessWidget {
  const _AvatarEditTrigger({
    required this.avatar,
    required this.veil,
    required this.focusVisible,
  });
  final Widget avatar;
  final bool veil, focusVisible;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final square = t.option('avatar.shape', or: 'circle') == 'square';
    final veilFill = ColoredBox(
      color: t.colors['layer-backdrop']!,
      child: Center(
        child: RaftIcon(
          RaftGlyph.pencil,
          size: 20,
          color: t.colors['foreground-on-hud'],
        ),
      ),
    );
    return CustomPaint(
      foregroundPainter: RaftCssFocusOutline.rounded(
        enabled: focusVisible,
        color: t.colors['line-strong']!,
        radius: square ? t.size('radius.avatar', fallback: 0) : _circle,
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          avatar,
          Positioned.fill(
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: Opacity(
                  opacity: veil ? 1 : 0,
                  child: square
                      ? ClipRRect(
                          borderRadius: raftRoundedBorder(
                            t.size('radius.avatar', fallback: 0),
                          ),
                          child: veilFill,
                        )
                      : ClipOval(child: veilFill),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
