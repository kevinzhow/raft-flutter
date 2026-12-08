// Web components/agent/RuntimeConfigFields.tsx: the runtime field of Create
// agent and Edit runtime config, the runtime select under its label with the
// chosen runtime's capability hint as the field's description.
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

/// RuntimeConfigFields' runtime `Field` (StableField + RuntimeSelectControl).
/// [options] come from `groupRuntimePickerRows` / `flatRuntimePickerOptions`
/// (runtime_picker_rows.dart), so the list carries the Recommended and
/// Limited badges; [hint] is `runtimePickerHint`, the English sentence, which
/// the field's message row translates and draws under the closed select.
class RuntimePickerField extends StatelessWidget {
  const RuntimePickerField({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.hint,
    this.reserveMessage = true,
    this.belowDescription,
    this.labelAccessory,
    this.selectKey,
    this.unmatchedLabel,
  });

  final String? value;
  final List<RaftAgentSelectOption<String>> options;
  final ValueChanged<String>? onChanged;
  final String? hint;

  /// See [RaftStableField.reserveMessage].
  final bool reserveMessage;

  /// Web `runtimeBelowDescription` (the runtime's sign-in notice).
  final Widget? belowDescription;

  /// Web `labelAccessory` (Rescan runtimes).
  final Widget? labelAccessory;

  /// Key of the select.
  final Key? selectKey;

  /// See [RaftAgentSelect.unmatchedLabel].
  final String? unmatchedLabel;

  @override
  Widget build(BuildContext context) => RaftStableField(
    label: 'Runtime',
    required: true,
    hint: hint,
    reserveMessage: reserveMessage,
    belowDescription: belowDescription,
    labelAccessory: labelAccessory,
    child: RaftAgentSelect<String>(
      key: selectKey,
      value: value,
      unmatchedLabel: unmatchedLabel,
      placeholder: 'Select…',
      semanticLabel: raftText(context, 'Runtime'),
      options: options,
      onChanged: onChanged,
    ),
  );
}
