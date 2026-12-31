// Shared AI runtime and model-vendor brand marks, ported from Web
// `components/icons/RuntimeBrandIcon.tsx` + `aiBrandIconIds.ts`.
//
// Marks are the mono SVGs from `@pika-lab/icons` (MIT, see LICENSE-PIKA-ICONS) (bundled under
// `packages/raft_ui/assets/brand`), painted in one ink color so they follow
// Raft's light/dark tokens. Every surface that names a runtime or a model uses
// these widgets before the name, in the list and in the closed field.

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'icons.dart' show RaftGlyph, RaftIcon;
import 'theme.dart' show RaftTokens;

/// Exact subset of `@pika-lab/icons` logo ids mapped by Raft Web surfaces.
const Set<String> aiBrandIconIds = {
  'alibaba-cloud',
  'amazon',
  'anthropic',
  'antigravity',
  'aws',
  'baidu',
  'bytedance',
  'claude',
  'claude-code',
  'codebuddy',
  'codex',
  'cohere',
  'cursor',
  'deepseek',
  'devin',
  'doubao',
  'ernie',
  'factory',
  'gemini',
  'gemini-cli',
  'github-copilot',
  'glm',
  'google',
  'grok',
  'groq',
  'hugging-face',
  'hunyuan',
  'kimi',
  'kimi-code',
  'meta',
  'microsoft',
  'mimo',
  'minimax',
  'mistral',
  'moonshot',
  'nvidia',
  'ollama',
  'openai',
  'opencode',
  'openrouter',
  'perplexity',
  'pi',
  'qoder',
  'qwen',
  'stepfun',
  'tencent',
  'vercel',
  'xai',
  'xiaomi',
  'zhipu',
};

/// Each Raft runtime's brand mark. Runtimes of the same product share a mark
/// (`pi` / `pi-sdk` / `builtin`; `kimi` / `kimi-sdk`).
const Map<String, String> runtimeBrandIconIds = {
  'claude': 'claude-code',
  'codex': 'codex',
  'grok': 'grok',
  'builtin': 'pi',
  'antigravity': 'antigravity',
  'kimi-sdk': 'kimi-code',
  'kimi': 'kimi-code',
  'copilot': 'github-copilot',
  'cursor': 'cursor',
  'gemini': 'gemini-cli',
  'opencode': 'opencode',
  'pi': 'pi',
  'pi-sdk': 'pi',
  'qwen': 'qwen',
  'qoder': 'qoder',
  'dsh': 'deepseek',
  'muse': 'meta',
  'codebuddy': 'codebuddy',
  'devin': 'devin',
  'minimax-code': 'minimax',
  'factory': 'factory',
};

/// Resolve a Raft runtime id to its `@pika-lab/icons` id, or null.
String? runtimeBrandIconId(String? runtimeId) {
  if (runtimeId == null) return null;
  final normalized = runtimeId.trim().toLowerCase();
  if (normalized.isEmpty) return null;
  return runtimeBrandIconIds[normalized];
}

/// Deduplication key for a computer's runtime marks.
String runtimeMarkGroupKey(String runtimeId) =>
    runtimeBrandIconId(runtimeId) ?? runtimeId;

const Map<String, String> _vendorSlugIconIds = {
  'anthropic': 'anthropic',
  'claude': 'claude',
  'openai': 'openai',
  'google': 'google',
  'google-ai': 'google',
  'google-genai': 'google',
  'google-gemini': 'gemini',
  'google-vertex': 'google',
  'vertex': 'google',
  'gemini': 'gemini',
  'deepseek': 'deepseek',
  'xai': 'xai',
  'x-ai': 'xai',
  'grok': 'grok',
  'moonshot': 'moonshot',
  'moonshotai': 'moonshot',
  'moonshot-ai': 'moonshot',
  'kimi': 'kimi',
  'kimi-coding': 'kimi-code',
  'kimi-for-coding': 'kimi-code',
  'zhipu': 'zhipu',
  'zhipuai': 'zhipu',
  'zhipu-ai': 'zhipu',
  'zai': 'zhipu',
  'z-ai': 'zhipu',
  'z.ai': 'zhipu',
  'glm': 'glm',
  'minimax': 'minimax',
  'mistral': 'mistral',
  'mistralai': 'mistral',
  'meta': 'meta',
  'meta-llama': 'meta',
  'qwen': 'qwen',
  'alibaba': 'alibaba-cloud',
  'alibaba-cloud': 'alibaba-cloud',
  'aliyun': 'alibaba-cloud',
  'dashscope': 'alibaba-cloud',
  'bytedance': 'bytedance',
  'bytedance-seed': 'doubao',
  'volcengine': 'bytedance',
  'ark': 'bytedance',
  'doubao': 'doubao',
  'tencent': 'tencent',
  'hunyuan': 'hunyuan',
  'baidu': 'baidu',
  'qianfan': 'baidu',
  'ernie': 'ernie',
  'stepfun': 'stepfun',
  'xiaomi': 'xiaomi',
  'mimo': 'mimo',
  'nvidia': 'nvidia',
  'cohere': 'cohere',
  'perplexity': 'perplexity',
  'amazon': 'amazon',
  'aws': 'aws',
  'bedrock': 'aws',
  'amazon-bedrock': 'aws',
  'microsoft': 'microsoft',
  'azure': 'microsoft',
  'azure-openai': 'microsoft',
  'cursor': 'cursor',
  'factory': 'factory',
  'opencode': 'opencode',
  'opencode-go': 'opencode',
  'opencode-zen': 'opencode',
  'github-copilot': 'github-copilot',
  'copilot': 'github-copilot',
  'openrouter': 'openrouter',
  'ollama': 'ollama',
  'groq': 'groq',
  'huggingface': 'hugging-face',
  'hugging-face': 'hugging-face',
  'vercel': 'vercel',
  'vercel-ai-gateway': 'vercel',
};

final RegExp _whitespace = RegExp(r'\s+');

const Set<String> _nonModelSentinels = {
  '',
  'default',
  '__default__',
  '__hosted_default__',
  '__runtime_form_v2_default__',
  'auto',
};

final List<(RegExp, String)> _modelFamilyPatterns = [
  (
    RegExp(
      r'\bclaude(?:[-_./:\s\d\[]|$)|(?:^|[-_./:\s])(?:opus|sonnet|haiku)(?:[-_./:\s\d\[]|$)',
    ),
    'claude',
  ),
  (
    RegExp(
      r'\b(?:gpt|chatgpt|codex|davinci)(?:[-_./:\s\d\[]|$)|\bo[134](?:[-_./:\s\[]|$)',
    ),
    'openai',
  ),
  (RegExp(r'\b(?:gemini|gemma|palm)(?:[-_./:\s\d\[]|$)'), 'gemini'),
  (RegExp(r'\bgrok(?:[-_./:\s\d\[]|$)'), 'grok'),
  (RegExp(r'\bdeepseek(?:[-_./:\s\d\[]|$)'), 'deepseek'),
  (RegExp(r'\b(?:kimi|moonshot)(?:[-_./:\s\d\[]|$)'), 'kimi'),
  (RegExp(r'\b(?:qwen|qwq|qvq)(?:[-_./:\s\d\[]|$)'), 'qwen'),
  (RegExp(r'\b(?:glm|chatglm|cogview|zhipu)(?:[-_./:\s\d\[]|$)'), 'glm'),
  (RegExp(r'\b(?:minimax|abab)(?:[-_./:\s\d\[]|$)'), 'minimax'),
  (
    RegExp(
      r'\b(?:mistral|mixtral|codestral|devstral|pixtral|ministral|magistral)(?:[-_./:\s\d\[]|$)',
    ),
    'mistral',
  ),
  (RegExp(r'\b(?:llama|meta-llama)(?:[-_./:\s\d\[]|$)'), 'meta'),
  (
    RegExp(
      r'\bdoubao(?:[-_./:\s\d\[]|$)|(?:^|[/\s])seed[- ](?:thinking|coder|code|oss|[12](?:[.-]\d)?)(?:[-_./:\s\[]|$)',
    ),
    'doubao',
  ),
  (RegExp(r'\bhunyuan(?:[-_./:\s\d\[]|$)'), 'hunyuan'),
  (RegExp(r'\bernie(?:[-_./:\s\d\[]|$)'), 'ernie'),
  (
    RegExp(
      r'(?:^|[/\s])step[- ](?:flash|pro|mini|r[1-9]?|[1-9](?:\.\d)?)(?:[-_./:\s\[]|$)|\bstepfun(?:[-_./:\s\d\[]|$)',
    ),
    'stepfun',
  ),
  (RegExp(r'\bmimo(?:[-_./:\s\d\[]|$)'), 'mimo'),
  (RegExp(r'\bcomposer(?:[-_./:\s\d\[]|$)'), 'cursor'),
  (
    RegExp(
      r'\bcommand[- ](?:r(?:\+|\d+b\b|[-_./:\s]|$)|a(?:[-_./:\s\[]|$)|light\b|nightly\b)|\bcohere(?:[-_./:\s\d\[]|$)',
    ),
    'cohere',
  ),
  (
    RegExp(r'\bsonar(?:[-_./:\s\d\[]|$)|\bperplexity(?:[-_./:\s\d\[]|$)'),
    'perplexity',
  ),
  (
    RegExp(r'\bnova[- ](?:micro|lite|pro|premier|2)(?:[-_./:\s\[]|$)'),
    'amazon',
  ),
  (RegExp(r'\bnemotron(?:[-_./:\s\d\[]|$)'), 'nvidia'),
  (
    RegExp(r'\bphi[- ]?(?:[1-9](?:[-_./:\s\[]|$)|mini\b|medium\b|small\b)'),
    'microsoft',
  ),
];

String? _matchModelFamily(String text) {
  final lower = text.trim().toLowerCase();
  if (lower.isEmpty) return null;
  for (final (pattern, iconId) in _modelFamilyPatterns) {
    if (pattern.hasMatch(lower)) return iconId;
  }
  return null;
}

String? _matchVendorSlug(String text) {
  final normalized = text.trim().toLowerCase().replaceAll(_whitespace, '-');
  if (normalized.isEmpty) return null;
  return _vendorSlugIconIds[normalized];
}

/// Resolve a model choice to its model-family or vendor icon id, or null for
/// default sentinels / unrecognized custom model ids.
String? modelVendorIconId(String? modelId, {String? label, String? group}) {
  final raw = (modelId ?? '').trim();
  final lower = raw.toLowerCase();
  if (_nonModelSentinels.contains(lower)) return null;

  if (raw.contains('/')) {
    final parts = raw.split('/').where((p) => p.isNotEmpty).toList();
    if (parts.length > 1) {
      final tail = parts.sublist(1).join('/');
      final tailFamily = _matchModelFamily(tail);
      if (tailFamily != null) return tailFamily;
      for (var index = parts.length - 2; index >= 0; index -= 1) {
        final segmentVendor = _matchVendorSlug(parts[index]);
        if (segmentVendor != null) return segmentVendor;
      }
    }
  }

  final directFamily = _matchModelFamily(raw);
  if (directFamily != null) return directFamily;
  if (label != null) {
    final labelFamily = _matchModelFamily(label);
    if (labelFamily != null) return labelFamily;
  }
  if (group != null) {
    final groupVendor = _matchVendorSlug(group);
    if (groupVendor != null) return groupVendor;
  }
  return null;
}

/// A known `@pika-lab/icons` mono brand mark in one ink color.
class AiBrandIcon extends StatelessWidget {
  const AiBrandIcon({
    super.key,
    required this.iconId,
    this.size = 14,
    this.color,
  });

  final String iconId;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink =
        color ??
        IconTheme.of(context).color ??
        DefaultTextStyle.of(context).style.color ??
        RaftTokens.of(context).muted;
    return SvgPicture.asset(
      'packages/raft_ui/assets/brand/$iconId.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
  }
}

/// A Raft runtime's brand mark; falls back to a terminal glyph when the
/// runtime has no dedicated logo, unless [fallback] is false.
class RuntimeBrandIcon extends StatelessWidget {
  const RuntimeBrandIcon({
    super.key,
    required this.runtimeId,
    this.size = 14,
    this.color,
    this.fallback = true,
  });

  final String? runtimeId;
  final double size;
  final Color? color;
  final bool fallback;

  @override
  Widget build(BuildContext context) {
    final iconId = runtimeBrandIconId(runtimeId);
    if (iconId != null) {
      return AiBrandIcon(iconId: iconId, size: size, color: color);
    }
    if (!fallback) return const SizedBox.shrink();
    return RaftIcon(RaftGlyph.squareTerminal, size: size, color: color);
  }
}

/// An AI model's vendor/family brand mark; hidden for default sentinels and
/// unrecognized custom ids.
class ModelVendorIcon extends StatelessWidget {
  const ModelVendorIcon({
    super.key,
    required this.modelId,
    this.label,
    this.group,
    this.size = 14,
    this.color,
  });

  final String? modelId;
  final String? label;
  final String? group;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final iconId = modelVendorIconId(modelId, label: label, group: group);
    if (iconId == null) return const SizedBox.shrink();
    return AiBrandIcon(iconId: iconId, size: size, color: color);
  }
}
