import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

abstract final class AccountDeletionMetrics {
  static const double gap10 = 10;

  static const double rowPadding = 14;

  static const double sticker = 56;

  static const double dot = 9;

  static const double edge = 1.5;

  static const double selectMin = 160, selectMax = 240;
}

class AccountDeletionFrame extends StatelessWidget {
  const AccountDeletionFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => RaftAuthShell(child: child);
}

class AccountDeletionHeading extends StatelessWidget {
  const AccountDeletionHeading({
    super.key,
    required this.glyph,
    required this.title,
    this.subtitle,
    this.subtitleSpan,
  });
  final RaftGlyph glyph;
  final String title;
  final String? subtitle;

  final InlineSpan? subtitleSpan;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ink = t.colors['sticker-ink']!;
    final radius = t.size('radius.sticker', fallback: 4);
    final subtitleStyle = RaftTypography.heading(
      t,
      size: t.size('type.authDescription.size', fallback: 15),
      line: t.size('type.authDescription.line', fallback: 20),
      weight: FontWeight.w400,
    ).copyWith(color: t.muted);
    return Padding(
      padding: const EdgeInsets.only(bottom: RaftSpace.x5),
      child: Column(
        children: [
          Container(
            key: const ValueKey('account-deletion-sticker'),
            width: AccountDeletionMetrics.sticker,
            height: AccountDeletionMetrics.sticker,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.colors['you'],
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: ink,
                width: AccountDeletionMetrics.edge,
              ),
              boxShadow:
                  (t.dark
                          ? RaftDark.elevationSticker
                          : RaftLight.elevationSticker)
                      .paintOrder,
            ),
            child: ExcludeSemantics(
              child: RaftIcon(glyph, size: 28, color: ink, strokeWidth: 2),
            ),
          ),
          const SizedBox(height: RaftSpace.x5),
          Text(
            title,
            textAlign: TextAlign.center,
            style: RaftTypography.heading(
              t,
              size: t.size('type.authTitle.size', fallback: 22),
              line: t.size('type.authTitle.line', fallback: 28),
            ).copyWith(color: t.semantic.foreground),
          ),
          if (subtitleSpan != null) ...[
            const SizedBox(height: RaftSpace.x2),
            Text.rich(
              subtitleSpan!,
              textAlign: TextAlign.center,
              style: subtitleStyle,
            ),
          ] else if (subtitle != null) ...[
            const SizedBox(height: RaftSpace.x2),
            Text(subtitle!, textAlign: TextAlign.center, style: subtitleStyle),
          ],
        ],
      ),
    );
  }
}

String accountDeletionDate(BuildContext context, String? scheduledFor) {
  final at = scheduledFor == null ? null : DateTime.tryParse(scheduledFor);
  if (at == null) return '';
  final locale = Localizations.localeOf(context).toLanguageTag();
  return DateFormat.MMMMd(locale).format(at.toLocal());
}

const _day = Duration(days: 1);

int? daysUntilDeletion(String? scheduledFor, DateTime now) {
  final at = scheduledFor == null ? null : DateTime.tryParse(scheduledFor);
  if (at == null) return null;
  final left = at.difference(now).inMicroseconds / _day.inMicroseconds;
  final days = left.ceil();
  return days < 0 ? 0 : days;
}

String accountDeletionCount(
  BuildContext context,
  int count,
  String one,
  String other, [
  Map<String, Object?> values = const {},
]) =>
    raftFormat(context, count == 1 ? one : other, {'count': count, ...values});

TextSpan accountDeletionDateSpan(
  String template,
  String date,
  TextStyle style,
) {
  final at = template.indexOf('{date}');
  if (at < 0) return TextSpan(text: template);
  return TextSpan(
    children: [
      TextSpan(text: template.substring(0, at)),
      TextSpan(text: date, style: style),
      TextSpan(text: template.substring(at + '{date}'.length)),
    ],
  );
}

String accountDeletionList(BuildContext context, List<String> names) {
  if (Localizations.localeOf(context).languageCode == 'zh') {
    return names.join('、');
  }
  return switch (names.length) {
    0 => '',
    1 => names.single,
    2 => '${names[0]} and ${names[1]}',
    _ => '${names.take(names.length - 1).join(', ')}, and ${names.last}',
  };
}
