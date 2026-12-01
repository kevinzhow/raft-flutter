import '../data/runtime_error.dart';
import 'agent_metadata_projection.dart';

class RuntimeErrorBannerSpec {
  const RuntimeErrorBannerSpec({
    required this.headline,
    required this.kind,
    required this.code,
    required this.canViewDetails,
    this.detail,
    this.billingBody,
    this.showAskAdmin = false,
    this.showModelSettings = false,
  });

  final AgentActivityDescriptor headline;
  final RuntimeErrorKind? kind;

  final String? code;
  final bool canViewDetails;

  final String? detail;

  final AgentActivityDescriptor? billingBody;

  final bool showAskAdmin;

  final bool showModelSettings;

  bool get billing => kind == RuntimeErrorKind.billingExhausted;

  bool get showCopy => canViewDetails;

  bool get showViewLogs => canViewDetails && !billing;
}

RuntimeErrorBannerSpec? resolveRuntimeErrorBanner({
  required String activity,
  required String activityDetail,
  required String? errorCode,
  required Object? lastRuntimeError,
  required bool canViewDetails,
  required bool canOpenModelSettings,
  required String agentTitle,
  required String runtimeName,
  String? spawnLookupReason,
}) {
  final stored = lastRuntimeError is Map ? lastRuntimeError : null;
  final hasError = activity == 'error' || stored != null;
  if (!hasError) return null;
  AgentActivityDescriptor key(String s, [Map<String, Object?> v = const {}]) =>
      (source: s, values: v, raw: false);
  final raw = activity == 'error'
      ? activityDetail
      : '${stored?['message'] ?? ''}';
  final typed =
      stored != null &&
          '${stored['errorClass'] ?? ''}'.isNotEmpty &&
          '${stored['errorReason'] ?? ''}'.isNotEmpty
      ? stored
      : null;
  final code =
      isRuntimeErrorCode(activity == 'error' ? errorCode : stored?['code'])
      ? (activity == 'error' ? errorCode : stored?['code']) as String
      : null;
  final kind =
      classifyTypedRuntimeError(typed) ??
      (raw.isNotEmpty && code == null && canViewDetails
          ? classifyRuntimeError(raw)
          : null);
  final lookup = kind == RuntimeErrorKind.notInstalled
      ? runtimeLookupDisplayForReason(spawnLookupReason)
      : null;
  final errorText = lookup != null
      ? key(runtimeLookupBannerText(lookup), {'runtimeName': runtimeName})
      : kind != null
      ? key(runtimeErrorText(kind))
      : agentActivityDescriptor('error', raw);
  final copy = runtimeErrorCodeCopy(code);
  final headline = canViewDetails
      ? (copy != null ? key(copy.manager) : errorText)
      : (copy != null ? key(copy.member) : key(genericRuntimeErrorMessage));
  final detail = canViewDetails ? agentActivityErrorDetail(raw).trim() : '';
  final billing = kind == RuntimeErrorKind.billingExhausted;
  return RuntimeErrorBannerSpec(
    headline: billing ? errorText : headline,
    kind: kind,
    code: code,
    canViewDetails: canViewDetails,
    detail: copy != null && detail.isNotEmpty ? detail : null,
    billingBody: billing
        ? key(
            "{agent} can't reply right now. Check the balance and billing for the model service this agent uses, then start it again.",
            {'agent': agentTitle},
          )
        : null,
    showModelSettings: billing && canOpenModelSettings,
    showAskAdmin: billing && !canOpenModelSettings,
  );
}
