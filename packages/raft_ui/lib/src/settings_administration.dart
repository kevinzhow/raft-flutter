import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../raft_ui.dart';
import 'recipes/input.g.dart' show RaftInputRecipe;

enum RaftAdminSaveState { idle, saving, saved }

class RaftAdminSection extends StatelessWidget {
  const RaftAdminSection({
    super.key,
    required this.label,
    required this.glyph,
    required this.child,
    this.count,
    this.regionKey,
  });
  final String label;
  final RaftGlyph glyph;
  final int? count;
  final Widget child;
  final Key? regionKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: RaftCssPixelSnap(
      child: RaftInheritedFont(
        child: Column(
          key: regionKey,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RaftSettingsSectionHeader(
              label: label,
              glyph: glyph,
              count: count,
              display: true,
            ),
            child,
          ],
        ),
      ),
    ),
  );
}

class RaftAdminWarning extends StatelessWidget {
  const RaftAdminWarning(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) =>
      RaftErrorBanner(message, small: true, bold: true);
}

class RaftAdminSaveButton extends StatelessWidget {
  const RaftAdminSaveButton({
    super.key,
    required this.state,
    required this.onPressed,
    this.savedCheck = true,
  });
  final RaftAdminSaveState state;
  final VoidCallback? onPressed;

  final bool savedCheck;
  @override
  Widget build(BuildContext context) => RaftSettingsRecipeButton(
    label: switch (state) {
      RaftAdminSaveState.saving => 'Saving…',
      RaftAdminSaveState.saved => 'Saved',
      RaftAdminSaveState.idle => 'Save',
    },
    glyph: state == RaftAdminSaveState.saved && savedCheck
        ? RaftGlyph.check
        : null,
    glyphSize: 14,
    variant: RaftButtonRecipeVariant.accent,
    size: RaftButtonRecipeSize.md,
    onPressed: onPressed,
  );
}

class RaftAdminCheckboxRow extends StatelessWidget {
  const RaftAdminCheckboxRow({
    super.key,
    required this.title,
    this.description,
    required this.checked,
    this.onChanged,
    this.dimmed = false,
    this.checkboxKey,
  });
  final String title;

  final String? description;
  final bool checked;

  final ValueChanged<bool>? onChanged;

  final bool dimmed;
  final Key? checkboxKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), text = RaftSettingsText(t);
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Padding(
          padding: EdgeInsets.only(top: description == null ? 0 : 2),
          child: RaftCheckbox(
            key: checkboxKey,
            value: checked,
            semanticLabel: raftText(context, title),
            onChanged: onChanged,
          ),
        ),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onChanged == null ? null : () => onChanged!(!checked),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                RaftCssText(raftText(context, title), style: text.title),
                if (description case final description?)
                  RaftCssText(
                    raftText(context, description),
                    style: text.description,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
    return dimmed ? Opacity(opacity: .6, child: row) : row;
  }
}

class RaftAdminPrincipal {
  const RaftAdminPrincipal({
    required this.key,
    required this.label,
    required this.agent,
    this.subtitle,
    this.avatarUrl,
    this.optionLabel,
    this.searchText,
  });

  final String? searchText;

  final String key;
  final String label;
  final bool agent;

  final String? subtitle;

  final String? optionLabel;
  final String? avatarUrl;
}

class RaftAdminRow {
  const RaftAdminRow({
    required this.principal,
    this.removeLabel,
    this.onRemove,
    this.note,
    this.saving = false,
  });
  final RaftAdminPrincipal principal;

  final String? removeLabel;
  final VoidCallback? onRemove;

  final String? note;

  final bool saving;
}

class RaftAdminsCard extends StatelessWidget {
  const RaftAdminsCard({
    super.key,
    required this.candidates,
    required this.rows,
    required this.selectedKey,
    required this.onSelect,
    required this.role,
    required this.roleOptions,
    required this.onRole,
    required this.onPromote,
    this.saving = false,
    this.promoting = false,
    this.error,
    this.note,
  });

  final Widget? note;
  final List<RaftAdminPrincipal> candidates;
  final List<RaftAdminRow> rows;
  final String? selectedKey;
  final ValueChanged<String?> onSelect;

  final String role;
  final Set<String> roleOptions;
  final ValueChanged<String> onRole;
  final VoidCallback onPromote;

  final bool saving;

  final bool promoting;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final selected = candidates.where((c) => c.key == selectedKey).firstOrNull;
    final canPromote = selected != null && roleOptions.isNotEmpty && !saving;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth >= raftSettingsRowNarrowWidth &&
                !RaftScaled.grows(context);
            final picker = RaftAdminPrincipalPicker(
              candidates: candidates,
              selectedKey: selected?.key,
              enabled: candidates.isNotEmpty && !saving,
              onSelect: onSelect,
            );
            final roleSelect = RaftSelectField<String>(
              key: const ValueKey('admin-role-select'),
              label: raftText(context, 'Role'),
              placeholder: 'Role',
              value: role,
              items: [
                for (final (value, label) in const [
                  ('owner', 'Owner'),
                  ('admin', 'Admin'),
                ])
                  RaftSelectItem(
                    value: value,
                    enabled: roleOptions.contains(value),
                    label: raftText(context, label),
                    cssText: true,
                  ),
              ],
              onChanged: canPromote
                  ? (value) {
                      if (value != null) onRole(value);
                    }
                  : null,
            );
            final promote = RaftSettingsRecipeButton(
              key: const ValueKey('admin-update-role'),
              label: promoting ? 'Saving…' : 'Update role',
              variant: RaftButtonRecipeVariant.accent,
              size: RaftButtonRecipeSize.lg,
              expand: !wide,
              onPressed: canPromote ? onPromote : null,
            );
            final first = _plainRow([
              RaftListRowBody(
                children: [
                  const RaftListRowTitle('Add owner/admin'),
                  Padding(
                    padding: const EdgeInsets.only(top: RaftSpace.x2),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: RaftSpace.x2,
                            children: [
                              Expanded(child: picker),
                              SizedBox(width: 120, child: roleSelect),
                              promote,
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: RaftSpace.x2,
                            children: [picker, roleSelect, promote],
                          ),
                  ),
                  ?note,
                ],
              ),
            ]);
            return RaftListRowGroup(
              children: [
                first,
                if (rows.isEmpty)
                  _emptyRow('No owners or admins yet')
                else
                  for (final row in rows) _buildRow(context, row),
              ],
            );
          },
        ),
        if (error case final error?) RaftErrorBanner(error, small: true),
      ],
    );
  }

  Widget _buildRow(BuildContext context, RaftAdminRow row) {
    final t = RaftTokens.of(context);
    final p = row.principal;
    return RaftAvatarListRow(
      key: ValueKey('admin-row-${p.key}'),
      avatar: RaftAvatarSlot(
        name: p.label,
        slot: RaftAvatarSlotContext.surfaceList,
        agent: p.agent,
        avatarUrl: p.avatarUrl,
      ),
      name: p.label,
      subtitle: p.subtitle,
      rightContent: [
        if (row.removeLabel != null)
          RaftSettingsRecipeButton(
            key: ValueKey('admin-remove-${p.key}'),
            label: row.saving ? 'Saving…' : row.removeLabel!,
            size: RaftButtonRecipeSize.md,
            onPressed: saving ? null : row.onRemove,
          )
        else
          RaftCssText(
            raftText(context, row.note ?? ''),
            style: t.scale(RaftTypeScale.footnote, color: t.muted),
          ),
      ],
    );
  }
}

class RaftAdminPrincipalPicker extends StatefulWidget {
  const RaftAdminPrincipalPicker({
    super.key,
    required this.candidates,
    required this.selectedKey,
    required this.onSelect,
    this.enabled = true,
  });
  final List<RaftAdminPrincipal> candidates;
  final String? selectedKey;
  final ValueChanged<String?> onSelect;
  final bool enabled;
  @override
  State<RaftAdminPrincipalPicker> createState() =>
      _RaftAdminPrincipalPickerState();
}

class _RaftAdminPrincipalPickerState extends State<RaftAdminPrincipalPicker> {
  final portal = OverlayPortalController();
  final link = LayerLink();
  final search = TextEditingController();
  final region = GlobalKey();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant RaftAdminPrincipalPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && portal.isShowing) portal.hide();
  }

  void toggle() {
    setState(() {
      if (portal.isShowing) {
        portal.hide();
      } else {
        search.clear();
        portal.show();
      }
    });
  }

  void close() {
    if (portal.isShowing) setState(portal.hide);
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), text = RaftSettingsText(t);
    final selected = widget.candidates
        .where((c) => c.key == widget.selectedKey)
        .firstOrNull;
    final open = portal.isShowing;
    final grows = RaftScaled.grows(context);
    final label =
        (selected != null && !selected.agent ? selected.optionLabel : null) ??
        selected?.label ??
        raftText(
          context,
          widget.candidates.isNotEmpty
              ? 'Search members...'
              : 'No members to promote',
        );
    final trigger = RaftInteractive(
      key: const ValueKey('admin-principal-picker'),
      onPressed: widget.enabled ? toggle : null,
      semanticLabel: label,
      builder: (context, state) {
        final hover = state.hovered && state.enabled;
        final box = RaftSettingsCard.box(
          t,
          height: grows ? null : 40,
          minHeight: grows ? 40 : null,
          padding: grows
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
              : const EdgeInsets.symmetric(horizontal: 12),
          color: hover ? t.colors['primary-soft'] : null,
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: RaftCssText(
                  label,
                  maxLines: grows ? null : 1,
                  softWrap: grows,
                  overflow: grows ? TextOverflow.clip : TextOverflow.ellipsis,
                  style: raftSettingsBody(
                    t,
                    size: 12,
                    line: 16,
                    weight: FontWeight.w700,
                    color: selected != null ? text.strong : t.muted,
                  ),
                ),
              ),
              AnimatedRotation(
                turns: open ? .25 : 0,
                duration: raftMotionDuration(
                  context,
                  const Duration(milliseconds: 150),
                ),
                child: RaftIcon(
                  RaftGlyph.chevronRight,
                  size: 14,
                  color: text.strong,
                ),
              ),
            ],
          ),
        );
        return state.enabled ? box : Opacity(opacity: .5, child: box);
      },
    );
    return KeyedSubtree(
      key: const ValueKey('admin-principal-picker-region'),
      child: CompositedTransformTarget(
        key: region,
        link: link,
        child: OverlayPortal(
          controller: portal,
          overlayChildBuilder: raftBackDismissed(close, (context) {
            final box = this.context.findRenderObject() as RenderBox?;
            final width = box?.size.width ?? 240;
            final needle = search.text.trim().toLowerCase();
            final options = [
              for (final c in widget.candidates)
                if (needle.isEmpty ||
                    '${c.label} ${c.searchText ?? c.optionLabel ?? ''}'
                        .toLowerCase()
                        .contains(needle))
                  c,
            ];
            return CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): close,
              },
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (_) => close(),
                    ),
                  ),
                  RaftAnchoredPopup(
                    anchorKey: region,
                    movement: Scrollable.maybeOf(this.context)?.position,
                    gap: 8,
                    child: RaftSelectionPopover(
                      key: const ValueKey('admin-principal-popover'),
                      title: raftText(context, 'Members'),
                      width: width,
                      searchController: search,
                      searchPlaceholder: raftText(context, 'Search members...'),
                      onSearchChanged: (_) => setState(() {}),
                      emptyLabel: raftText(
                        context,
                        'No members match your search',
                      ),
                      clearLabel: raftText(context, 'Clear'),
                      onClear: selected == null
                          ? null
                          : () {
                              widget.onSelect(null);
                              close();
                            },
                      options: [
                        for (final c in options)
                          RaftSelectionOption(
                            rowKey: ValueKey('admin-candidate-${c.key}'),
                            label: c.optionLabel ?? c.label,
                            checked: c.key == widget.selectedKey,
                            reserveLeadingSlot: true,
                            leading: RaftAvatarSlot(
                              name: c.label,
                              slot: RaftAvatarSlotContext.compactList,
                              agent: c.agent,
                              avatarUrl: c.avatarUrl,
                            ),
                            onTap: () {
                              widget.onSelect(c.key);
                              search.clear();
                              close();
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          child: Shortcuts(
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
            },
            child: Actions(
              actions: {
                DismissIntent: CallbackAction<DismissIntent>(
                  onInvoke: (_) => close(),
                ),
              },
              child: trigger,
            ),
          ),
        ),
      ),
    );
  }
}

class RaftAdminInvite {
  const RaftAdminInvite({
    required this.id,
    required this.email,
    required this.date,
    required this.onRevoke,
  });
  final String id, email, date;
  final VoidCallback onRevoke;
}

class RaftAdminInvitesCard extends StatelessWidget {
  const RaftAdminInvitesCard({
    super.key,
    required this.invites,
    this.loading = false,
  });
  final List<RaftAdminInvite> invites;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (invites.isEmpty && loading) return const SizedBox.shrink();
    return RaftListRowGroup(
      children: [
        if (invites.isEmpty)
          _emptyRow('No pending invites')
        else
          for (final invite in invites)
            _plainRow(key: ValueKey('admin-invite-${invite.id}'), [
              RaftListRowBody(children: [RaftListRowTitle(invite.email)]),
              RaftListRowMeta(invite.date),
              _iconAction(
                context,
                key: ValueKey('admin-invite-revoke-${invite.id}'),
                tooltip: 'Revoke invite',
                glyph: RaftGlyph.x,
                onPressed: invite.onRevoke,
              ),
            ]),
      ],
    );
  }
}

Color _hairline(RaftTokens t) => t.colors['line-hairline'] ?? t.line;

Widget _plainRow(List<Widget> children, {Key? key}) => RaftListRow(
  key: key,
  variant: RaftListRowVariant.plain,
  interactive: false,
  children: children,
);

Widget _emptyRow(String message) => _plainRow([
  RaftListRowBody(children: [RaftListRowDescription(message, wrap: true)]),
]);

Widget _iconAction(
  BuildContext context, {
  Key? key,
  required String tooltip,
  required RaftGlyph glyph,
  required VoidCallback? onPressed,
}) {
  final text = raftText(context, tooltip);
  return RaftTooltip(
    key: key,
    message: text,
    child: Semantics(
      label: text,
      button: true,
      child: RaftSettingsRecipeButton(
        label: '',
        glyph: glyph,
        glyphSize: 14,
        size: RaftButtonRecipeSize.iconMd,
        onPressed: onPressed,
      ),
    ),
  );
}

class RaftAdminJoinLink {
  const RaftAdminJoinLink({
    required this.id,
    required this.url,
    required this.meta,
    required this.copied,
    required this.onCopy,
    required this.onRevoke,
  });
  final String id, url;

  final String meta;
  final bool copied;
  final VoidCallback onCopy, onRevoke;
}

class RaftAdminJoinLinksCard extends StatelessWidget {
  const RaftAdminJoinLinksCard({
    super.key,
    required this.maxUses,
    required this.expiresAt,
    required this.onExpiresAt,
    required this.onCreate,
    required this.links,
    this.creating = false,
    this.loading = false,
    this.createError,
  });
  final TextEditingController maxUses;

  final DateTime? expiresAt;
  final ValueChanged<DateTime?> onExpiresAt;
  final VoidCallback onCreate;
  final List<RaftAdminJoinLink> links;
  final bool creating, loading;
  final String? createError;

  @override
  Widget build(BuildContext context) {
    final maxField = RaftSettingsField(
      label: 'Max uses',
      child: RaftRecipeInput(
        fieldKey: const ValueKey('admin-join-link-max-uses'),
        controller: maxUses,
        placeholder: raftText(context, 'Unlimited'),
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      ),
    );
    final expiresField = RaftSettingsField(
      label: 'Expires at',
      child: RaftAdminDateTimeField(value: expiresAt, onChanged: onExpiresAt),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= raftSettingsRowNarrowWidth;
        return RaftListRowGroup(
          children: [
            _plainRow([
              RaftListRowBody(
                children: [
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: RaftSpace.x3,
                      children: [
                        Expanded(child: maxField),
                        Expanded(child: expiresField),
                      ],
                    )
                  else ...[
                    maxField,
                    const SizedBox(height: RaftSpace.x3),
                    expiresField,
                  ],
                  if (createError case final error?) ...[
                    const SizedBox(height: RaftSpace.x3),
                    RaftErrorBanner(error, small: true),
                  ],
                  const SizedBox(height: RaftSpace.x3),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: RaftSettingsRecipeButton(
                      key: const ValueKey('admin-join-link-create'),
                      label: creating ? 'Creating…' : 'Create invite link',
                      glyph: RaftGlyph.plus,
                      glyphSize: 14,
                      size: RaftButtonRecipeSize.md,
                      onPressed: creating ? null : onCreate,
                    ),
                  ),
                ],
              ),
            ]),
            if (links.isEmpty)
              if (!loading)
                _emptyRow('No active invite links')
              else
                const SizedBox.shrink()
            else
              for (final link in links) _buildLinkRow(context, link),
          ],
        );
      },
    );
  }

  Widget _buildLinkRow(BuildContext context, RaftAdminJoinLink link) {
    final t = RaftTokens.of(context), text = RaftSettingsText(t);
    return _plainRow(key: ValueKey('admin-join-link-${link.id}'), [
      RaftListRowBody(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: t.colors['fill-muted'] ?? text.panel,
              borderRadius: BorderRadius.circular(
                t.size('radius.control', fallback: RaftRadius.control),
              ),
            ),
            child: SelectableText(
              link.url,
              maxLines: 1,
              style: RaftTypography.mono(
                t,
                size: 12,
                line: 18,
                color: text.strong,
              ),
            ),
          ),
          RaftListRowMeta(link.meta),
        ],
      ),
      _iconAction(
        context,
        key: ValueKey('admin-join-link-copy-${link.id}'),
        tooltip: 'Copy invite link',
        glyph: link.copied ? RaftGlyph.check : RaftGlyph.copy,
        onPressed: link.onCopy,
      ),
      _iconAction(
        context,
        key: ValueKey('admin-join-link-revoke-${link.id}'),
        tooltip: 'Revoke invite link',
        glyph: RaftGlyph.x,
        onPressed: link.onRevoke,
      ),
    ]);
  }
}

class RaftAdminDateTimeField extends StatelessWidget {
  const RaftAdminDateTimeField({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String format(DateTime? v) {
    if (v == null) return 'mm/dd/yyyy, --:-- --';
    final hour = v.hour % 12 == 0 ? 12 : v.hour % 12;
    return '${_two(v.month)}/${_two(v.day)}/${v.year}, '
        '${_two(hour)}:${_two(v.minute)} ${v.hour < 12 ? 'AM' : 'PM'}';
  }

  Future<void> pick(BuildContext context) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: value ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(value ?? now),
    );
    if (time == null) return;
    onChanged(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), tokens = t.recipeTokens;
    return RaftInteractive(
      key: const ValueKey('admin-join-link-expires-at'),
      onPressed: () => pick(context),
      semanticLabel: raftText(context, 'Expires at'),
      builder: (context, state) {
        final s = RaftInputRecipe.resolve(
          states: t.recipeStates(focusVisible: state.focusVisible),
          tokens: tokens,
        ).root;
        final style = s
            .text(tokens, base: DefaultTextStyle.of(context).style)
            .copyWith(fontSize: 14, height: 20 / 14);
        return Container(
          height: s.height,
          constraints: s.minHeight == null
              ? null
              : BoxConstraints(minHeight: s.minHeight!),
          decoration: s.decoration(tokens),
          padding: s.padding,
          alignment: s.height == null ? null : Alignment.centerLeft,
          child: Row(
            children: [
              Expanded(
                child: RaftCssText(
                  format(value),
                  maxLines: 1,
                  softWrap: false,
                  style: style,
                ),
              ),
              RaftIcon(RaftGlyph.calendar, size: 14, color: style.color),
            ],
          ),
        );
      },
    );
  }
}

class RaftAgreementBody extends StatelessWidget {
  const RaftAgreementBody({super.key, required this.source, this.style});
  final String source;
  final TextStyle? style;

  static final _unordered = RegExp(r'^\s*[-*]\s+(.+)$');
  static final _ordered = RegExp(r'^\s*\d+[.)]\s+(.+)$');

  static List<(String, List<String>)> parse(String source) {
    final blocks = <(String, List<String>)>[];
    final paragraph = <String>[];
    (String, List<String>)? list;
    void pushParagraph() {
      if (paragraph.isNotEmpty) {
        blocks.add(('p', [...paragraph]));
        paragraph.clear();
      }
    }

    void flushList() {
      if (list != null && list!.$2.isNotEmpty) blocks.add(list!);
      list = null;
    }

    for (final raw in source.replaceAll(RegExp(r'\r\n?'), '\n').split('\n')) {
      final line = raw.trimRight();
      final unordered = _unordered.firstMatch(line);
      final ordered = _ordered.firstMatch(line);
      if (line.trim().isEmpty) {
        pushParagraph();
        flushList();
        continue;
      }
      if (unordered ?? ordered case final match?) {
        pushParagraph();
        final kind = unordered != null ? 'ul' : 'ol';
        final item = match.group(1)!.trim();
        if (list == null || list!.$1 != kind) {
          flushList();
          list = (kind, <String>[]);
        }
        list!.$2.add(item);
        continue;
      }
      flushList();
      paragraph.add(line.trim());
    }
    pushParagraph();
    flushList();
    return blocks;
  }

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    final blocks = parse(source);
    if (blocks.isEmpty) {
      return RaftCssText(
        raftText(context, 'Nothing to preview yet'),
        style: base.copyWith(color: Colors.black.withValues(alpha: .5)),
      );
    }
    Widget item(String marker, String value) => Padding(
      padding: const EdgeInsets.only(left: 20),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -20,
            width: 20,
            child: RaftCssText(marker, textAlign: TextAlign.right, style: base),
          ),
          RaftCssText(value, style: base),
        ],
      ),
    );
    return DefaultTextStyle.merge(
      style: base,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          for (final (kind, lines) in blocks)
            if (kind == 'p')
              RaftCssText(lines.join('\n'), style: base)
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  for (final (j, line) in lines.indexed)
                    item(kind == 'ul' ? '•  ' : '${j + 1}. ', line),
                ],
              ),
        ],
      ),
    );
  }
}

class RaftAdminAgreementCard extends StatelessWidget {
  const RaftAdminAgreementCard({
    super.key,
    required this.enabled,
    required this.onEnabled,
    required this.title,
    required this.body,
    required this.save,
    required this.onSave,
    this.busy = false,
    this.error,
    this.maxLength = 5000,
  });
  final bool enabled;
  final ValueChanged<bool> onEnabled;
  final TextEditingController title, body;
  final RaftAdminSaveState save;

  final VoidCallback? onSave;

  final bool busy;
  final String? error;
  final int maxLength;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), text = RaftSettingsText(t);
    final tooLong = body.text.length > maxLength;
    return RaftSettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          RaftAdminCheckboxRow(
            checkboxKey: const ValueKey('admin-agreement-enabled'),
            title: 'Require agreement before joining',
            checked: enabled,
            dimmed: busy,
            onChanged: busy ? null : onEnabled,
          ),
          if (enabled) ...[
            RaftSettingsField(
              label: 'Title',
              child: RaftRecipeInput(
                fieldKey: const ValueKey('admin-agreement-title'),
                controller: title,
                maxLength: 160,
                enabled: !busy,
              ),
            ),
            RaftSettingsField(
              label: 'Body',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Opacity(
                    opacity: busy ? .6 : 1,
                    child: RaftTextarea(
                      fieldKey: const ValueKey('admin-agreement-body'),
                      controller: body,
                      rows: 7,
                      maxLength: maxLength,
                      enabled: !busy,
                      invalid: tooLong,
                      textStyle: TextStyle(
                        fontFamily: t.monoFont,
                        fontSize: 12,
                        height: 16 / 12,
                      ),
                    ),
                  ),
                  // ds-allow: Web SettingsPanel.tsx agreement textarea `mt-1` plus inline-block baseline gap (computed, no class)
                  SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      Expanded(
                        child: tooLong
                            ? Semantics(
                                liveRegion: true,
                                child: RaftCssText(
                                  raftFormat(
                                    context,
                                    'Agreement body must be {max} characters or fewer',
                                    {'max': '5,000'},
                                  ),
                                  style: raftSettingsBody(
                                    t,
                                    size: 12,
                                    line: 16,
                                    color: t.colors['danger'],
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      RaftTextareaCounter(
                        length: body.text.length,
                        limit: maxLength,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: t.sidebar,
                border: Border.all(color: text.softEdge, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  RaftCssText(
                    raftText(context, 'Preview'),
                    style: raftSettingsBody(
                      t,
                      size: 11,
                      line: 16.5,
                      weight: FontWeight.w700,
                      color: text.faint,
                    ),
                  ),
                  RaftAgreementBody(
                    source: body.text,
                    style: raftSettingsBody(
                      t,
                      size: 14,
                      line: 20,
                      color: text.strong,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (error case final error?) RaftAdminWarning(error),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              RaftCssText(
                raftText(
                  context,
                  'Saving creates a new version; previous accepted versions remain auditable.',
                ),
                style: raftSettingsBody(
                  t,
                  size: 11,
                  line: 16.5,
                  color: text.faint,
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: RaftAdminSaveButton(
                  key: const ValueKey('admin-agreement-save'),
                  state: save,
                  savedCheck: false,
                  onPressed: onSave,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class RaftPublicChannel {
  const RaftPublicChannel({required this.name, this.description});
  final String name;
  final String? description;
}

class RaftPublicChannelList extends StatelessWidget {
  const RaftPublicChannelList({super.key, required this.channels});
  final List<RaftPublicChannel> channels;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), text = RaftSettingsText(t);
    final radius = BorderRadius.circular(6);
    final hairline = _hairline(t);
    if (channels.isEmpty) {
      return CustomPaint(
        foregroundPainter: RaftDashedBorderPainter(hairline, 1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: SizedBox(
            width: double.infinity,
            child: Center(
              child: RaftCssText(
                raftText(context, 'No channels visible to visitors yet'),
                textAlign: TextAlign.center,
                style: raftSettingsBody(
                  t,
                  size: 12,
                  line: 16,
                  color: t.colors['foreground-hint'],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Container(
      constraints: const BoxConstraints(maxHeight: 120),
      decoration: BoxDecoration(
        color: text.panel,
        borderRadius: radius,
        border: Border.all(color: text.edge, width: 1),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, channel) in channels.indexed)
              Container(
                height: 58,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: i == 0
                    ? null
                    : BoxDecoration(
                        border: Border(top: BorderSide(color: hairline)),
                      ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: t.colors['layer-inset'],
                        borderRadius: radius,
                        border: Border.all(color: t.line),
                      ),
                      child: RaftIcon(
                        RaftGlyph.hash,
                        size: 14,
                        strokeWidth: 2.5,
                        color: text.strong,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          RaftCssText(
                            channel.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.title.copyWith(color: t.strong),
                          ),
                          if (channel.description case final d?
                              when d.isNotEmpty)
                            RaftCssText(
                              d,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: raftSettingsBody(
                                t,
                                size: 12,
                                line: 16,
                                color: t.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

TextStyle _relaxedMutedBody(RaftTokens t) =>
    raftSettingsBody(t, size: 12, line: 12 * 1.625, color: t.muted);

class RaftPublicVisibilityCard extends StatelessWidget {
  const RaftPublicVisibilityCard({
    super.key,
    required this.publiclyVisible,
    required this.onPublic,
    required this.channels,
    this.publicUrl,
    this.copied = false,
    this.onCopy,
    this.searchEngines = false,
    this.onSearchEngines,
    this.loading = false,
    this.error,
  });
  final bool publiclyVisible;

  final ValueChanged<bool>? onPublic;
  final List<RaftPublicChannel> channels;
  final String? publicUrl;
  final bool copied;
  final VoidCallback? onCopy;

  final bool searchEngines;
  final ValueChanged<bool>? onSearchEngines;
  final bool loading;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final titleStyle = RaftSettingsText(t, semanticTypography: true).title;
    final eyebrow = raftSettingsBody(
      t,
      size: 12,
      line: 16,
      weight: FontWeight.w700,
      color: t.muted,
    );
    Widget switchRow(
      String title,
      String description,
      bool value,
      ValueChanged<bool>? onChanged,
      Key key,
    ) => Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 16,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              RaftCssText(raftText(context, title), style: titleStyle),
              RaftCssText(
                raftText(context, description),
                style: _relaxedMutedBody(t),
              ),
            ],
          ),
        ),
        RaftSwitch(
          key: key,
          value: value,
          size: RaftSwitchSize.md,
          enabled: onChanged != null,
          semanticLabel: raftText(context, title),
          onChanged: onChanged,
        ),
      ],
    );
    final hairline = _hairline(t);
    return RaftSettingsCard.box(
      t,
      padding: const EdgeInsets.all(16),
      radius: BorderRadius.circular(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          switchRow(
            'Make this server public',
            'Anyone can read the channels listed below, without signing in or being invited.',
            publiclyVisible,
            onPublic,
            const ValueKey('public-visibility-switch'),
          ),
          if (publicUrl case final url?)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                RaftCssText(raftText(context, 'Public page'), style: eyebrow),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(child: RaftSettingsReadonlyValue(value: url)),
                    RaftSettingsRecipeButton(
                      key: const ValueKey('public-visibility-copy-url'),
                      label: copied ? 'Copied' : 'Copy',
                      glyph: copied ? RaftGlyph.check : RaftGlyph.copy,
                      glyphSize: 15,
                      size: RaftButtonRecipeSize.lg,
                      onPressed: onCopy,
                    ),
                  ],
                ),
              ],
            ),
          Padding(
            key: const ValueKey('public-search-setting'),
            padding: const EdgeInsets.only(left: 4),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: hairline)),
              ),
              child: Padding(
                padding: const EdgeInsets.only(left: 16),
                child: switchRow(
                  'Allow search engines',
                  'Search engines can show the channels visible to anyone, and their threads, in search results. Turning it off stops this, though results already listed can take a while to drop out. The channels stay public.',
                  publiclyVisible && searchEngines,
                  onSearchEngines,
                  const ValueKey('public-search-switch'),
                ),
              ),
            ),
          ),
          Container(
            key: const ValueKey('public-visibility-channels'),
            padding: const EdgeInsets.only(top: 16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: hairline)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                RaftCssText(
                  raftText(context, 'Channels visible to anyone'),
                  style: titleStyle,
                ),
                if (loading)
                  RaftSkeleton(
                    fromRecipe: true,
                    width: double.infinity,
                    height: 64,
                  )
                else
                  RaftPublicChannelList(channels: channels),
              ],
            ),
          ),
          if (error case final error?) RaftAdminWarning(error),
        ],
      ),
    );
  }
}

class RaftPublicVisibilityConfirmBody extends StatelessWidget {
  const RaftPublicVisibilityConfirmBody({super.key, required this.channels});
  final List<RaftPublicChannel> channels;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        RaftCssText(
          raftText(context, 'These channels will become readable by anyone:'),
          style: RaftConfirmDialog.messageStyle(t).copyWith(color: t.strong),
        ),
        RaftPublicChannelList(channels: channels),
        RaftCssText(
          raftText(
            context,
            'You marked these channels visible to Guests earlier. That choice will now apply to everyone, not only the Guests you invited. You will not be asked again for each channel.',
          ),
          style: _relaxedMutedBody(t),
        ),
      ],
    );
  }
}
