import 'package:flutter/widgets.dart';

import 'l10n/packed_zh.dart' show decodePackedZh;
import 'l10n/zh_index.g.dart' show zhCatalogAll;

String raftText(BuildContext context, String source) {
  if (Localizations.maybeLocaleOf(context)?.languageCode != 'zh') return source;
  return raftChinese[source] ?? source;
}

String raftTextZh(BuildContext context, String source, String zh) =>
    Localizations.maybeLocaleOf(context)?.languageCode == 'zh' ? zh : source;

String raftFormat(
  BuildContext context,
  String source,
  Map<String, Object?> values,
) {
  return raftText(context, source).replaceAllMapped(
    RegExp(r'\{([a-zA-Z0-9_]+)\}'),
    (match) =>
        values.containsKey(match[1]) ? '${values[match[1]] ?? ''}' : match[0]!,
  );
}

List<InlineSpan> raftRichText(
  BuildContext context,
  String source,
  Map<String, InlineSpan Function(String inner)> tags, {
  Map<String, Object?> values = const {},
}) {
  final text = raftFormat(context, source, values);
  final spans = <InlineSpan>[];
  var cursor = 0;
  for (final m in RegExp(r'<(\w+)>(.*?)</\1>').allMatches(text)) {
    if (m.start > cursor) {
      spans.add(TextSpan(text: text.substring(cursor, m.start)));
    }
    final build = tags[m[1]];
    spans.add(build == null ? TextSpan(text: m[2]) : build(m[2]!));
    cursor = m.end;
  }
  if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
  return spans;
}

late final Map<String, String> raftChinese = Map.unmodifiable({
  ...zhCatalogAll,
  ...raftChineseLateAdditions,
});

late final Map<String, String> raftChineseLateAdditions = Map.unmodifiable({
  ...decodePackedZh(),
  ..._raftChineseLateAdditions,
});

const _raftChineseLateAdditions = <String, String>{
  "Show": "显示",
  "Hide": "隐藏",
  "Share": "分享",
  "Discard your changes?": "放弃更改？",
  "Loading Activity": "正在加载动态…",
  "This will switch the runtime from {from} to {to} and reset the active runtime session.":
      "这会将运行时从 {from} 切换到 {to}，并重置当前运行时会话。",
  "This will switch the runtime from {from} to {to}.":
      "这会将运行时从 {from} 切换到 {to}。",
  "{model} (not in this computer's config)": "{model}（不在此计算机的配置中）",
  "Switching to {model} resets the current runtime session.":
      "切换到 {model} 会重置当前运行时会话。",
  "Switching to {model} ({reasoning} reasoning) resets the current runtime session.":
      "切换到 {model}（{reasoning} 推理）会重置当前运行时会话。",
  "Apply {changes} and restart this agent now?": "应用 {changes} 并立即重启此 Agent？",
  "Value for {name}": "{name} 的值",
  "{count} link": "{count} 个连接",
  "{count} links": "{count} 个连接",
  "{count, plural, one {# link} other {# links}}":
      "{count, plural, other {# 个连接}}",
  "External · Last active {time}": "外部 · 上次活跃 {time}",
  "Step {step}": "第 {step} 步",
  "Select Raft, enter profile slug {slug}, and keep RAFT_EXPECTED_AGENT_ID={agentId} in the gateway environment when you restart or reload it. The bridge sends nothing if the profile resolves to another Agent.": "选择 Raft，输入 profile slug {slug}，并在重启或重新加载 gateway 时保留 RAFT_EXPECTED_AGENT_ID={agentId}。如果 profile 解析到其他 Agent，bridge 不会发送任何请求。",
  "Run RAFT_PROFILE={slug} raft manual get raft-cli-overview to review the operating guide after setup.":
      "运行 RAFT_PROFILE={slug} raft manual get raft-cli-overview 以在设置后查看操作指南。",
  "Last used {time}": "上次使用 {time}",
  "Created {date}": "创建于 {date}",
  "Issue report for {name}": "针对 {name} 的问题报告",
  "HTTP {status}: {detail}": "HTTP {status}：{detail}",
  "Cancel subscription": "取消订阅",
  "Confirm Pro Checkout": "确认 Pro 结账",
  "Confirm Seat Update": "确认席位更新",
  "Delete connection": "删除连接",
  "Make public": "设为公开",
  "Uninstall {name}?": "卸载 {name}？",
  "Upload image": "上传图片",
  "Test connection": "测试连接",
  "Delete {name}? This removes it from every Agent runtime and usage view.":
      "删除 {name}？这会将它从所有 Agent 运行时和使用记录视图中移除。",
};
