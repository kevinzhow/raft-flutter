import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

/// Shell-owned pane geometry. Fixed (folded) cells never enter resize writes.
class WorkspacePaneAxis extends StatelessWidget {
  const WorkspacePaneAxis({
    super.key,
    required this.axis,
    required this.ids,
    required this.children,
    required this.saved,
    required this.onResize,
    required this.label,
    this.fixed = const {},
    this.enabled = true,
    this.onReset,
    this.onResizeEnd,
  });
  final Axis axis;
  final List<String> ids;
  final List<Widget> children;
  final Map<String, double> saved;
  final Map<String, double> fixed;
  final ValueChanged<Map<String, double>> onResize;
  final ValueChanged<String>? onReset;
  final VoidCallback? onResizeEnd;
  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final vertical = axis == Axis.vertical;
      final room = vertical ? box.maxHeight : box.maxWidth;
      final minimum = vertical ? 200.0 : 160.0;
      double minFor(String id) =>
          !vertical && id == 'conversation' ? 360 : minimum;
      final open = ids.where((id) => !fixed.containsKey(id)).toList();
      // Folded bars taller than the column shrink to fit it (Web
      // WorkspaceShell: Math.max(0, ...)); nothing gets a negative size.
      final fixedTotal = fixed.values.fold(0.0, (a, b) => a + b);
      final fixedScale = fixedTotal > room && fixedTotal > 0
          ? math.max(0.0, room) / fixedTotal
          : 1.0;
      final fitted = {
        for (final entry in fixed.entries) entry.key: entry.value * fixedScale,
      };
      final available = math.max(0.0, room - fixedTotal * fixedScale);
      // A short single open row may be below the usual minimum.
      final openLow = math.min(minimum, available);
      final known = open.fold(0.0, (a, id) => a + (saved[id] ?? 0));
      final missing = open.where((id) => !saved.containsKey(id)).length;
      final base = {
        for (final id in open)
          id:
              saved[id] ??
              (id == 'conversation'
                  // Keep a positive weight for the conversation, so a tight
                  // squeeze shrinks it proportionally instead of to zero
                  // (Web seamCascade solveUnits floors each unit first).
                  ? math
                        .max(
                          minFor(id),
                          available -
                              open
                                  .where((other) => other != id)
                                  .fold(
                                    0.0,
                                    (total, other) =>
                                        total + (saved[other] ?? 400),
                                  ),
                        )
                        .clamp(0.0, math.max(0.0, room))
                  : !vertical && id != 'conversation'
                  ? 400.0
                  : ((available - known) / (missing == 0 ? 1 : missing)).clamp(
                      openLow,
                      math.max(openLow, available),
                    )),
      };
      // Share surplus and shrink to the minimum before proportional squeezing.
      final sizes = <String, double>{...fitted, ...base};
      var remaining = available;
      final pending = [...open];
      while (pending.isNotEmpty) {
        final total = pending.fold(0.0, (a, id) => a + (base[id] ?? 0));
        final scale = total > 0 ? remaining / total : 0.0;
        final pinned = pending
            .where((id) => (base[id] ?? 0) * scale < minFor(id))
            .toList();
        if (pinned.isEmpty ||
            remaining < pending.fold(0.0, (total, id) => total + minFor(id))) {
          for (final id in pending) {
            sizes[id] = math.max(0.0, (base[id] ?? 0) * scale);
          }
          break;
        }
        for (final id in pinned) {
          sizes[id] = minFor(id);
          remaining -= minFor(id);
          pending.remove(id);
        }
      }
      double capacity(Iterable<String> group) => group.fold(
        0.0,
        (total, id) =>
            total +
            (fixed.containsKey(id)
                ? 0
                : ((sizes[id] ?? 0) - minFor(id)).clamp(0, room)),
      );
      // A seam's position: the sum of the cells before it. Handles work in
      // this coordinate (Web seamCascade), so a drag that has already pushed
      // the upstream cells to their minimum does not take from them again.
      double seamAt(int at) =>
          ids.take(at).fold(0.0, (total, id) => total + (sizes[id] ?? 0));
      void resize(int at, double next) {
        final before = ids[at - 1];
        final delta = next - seamAt(at);
        final donors = delta > 0
            ? ids.skip(at).toList()
            : ids.take(at).toList().reversed.toList();
        var remaining = delta.abs().clamp(0, capacity(donors));
        if (remaining < .5) return;
        final values = {for (final id in open) id: sizes[id] ?? 0};
        final recipient = delta > 0 ? before : ids[at];
        values[recipient] = (values[recipient] ?? 0) + remaining;
        for (final id in donors) {
          if (fixed.containsKey(id)) continue;
          final take = remaining.clamp(
            0,
            ((values[id] ?? 0) - minFor(id)).clamp(0, room),
          );
          values[id] = (values[id] ?? 0) - take;
          remaining -= take;
          if (remaining <= 0) break;
        }
        onResize(values);
      }

      var offset = 0.0;
      final handles = <Widget>[];
      for (var i = 1; i < ids.length; i++) {
        offset += (sizes[ids[i - 1]] ?? 0);
        if (!enabled ||
            fixed.containsKey(ids[i - 1]) ||
            fixed.containsKey(ids[i])) {
          continue;
        }
        final at = i;
        final handle = RaftPanelResizeHandle(
          label: label,
          onChangeEnd: onResizeEnd,
          value: seamAt(i),
          seamLine: true,
          verticalKeys: vertical,
          keyboardStep: vertical ? room * .05 : 16,
          keyboardLargeStep: vertical ? room * .05 : 64,
          min: seamAt(i) - capacity(ids.take(i)),
          max: seamAt(i) + capacity(ids.skip(i)),
          // Even split of the two neighbours, as a seam position.
          defaultValue: vertical
              ? null
              : seamAt(i - 1) +
                    ((sizes[ids[i - 1]] ?? 0) + (sizes[ids[i]] ?? 0)) / 2,
          onReset: vertical || onReset == null ? null : () => onReset!(ids[at]),
          onChanged: (value) => resize(at, value),
        );
        handles.add(
          Positioned(
            key: ValueKey('shell-${vertical ? 'row' : 'column'}-seam-$i'),
            // The shared w-2 hit strip, centred on the seam (Web MainLayout).
            left: vertical ? 0 : offset - RaftPanelResizeHandle.hitExtent / 2,
            top: vertical ? offset - RaftPanelResizeHandle.hitExtent / 2 : 0,
            right: vertical ? 0 : null,
            bottom: vertical ? null : 0,
            width: vertical ? null : RaftPanelResizeHandle.hitExtent,
            height: vertical ? RaftPanelResizeHandle.hitExtent : null,
            child: vertical
                ? RotatedBox(quarterTurns: 1, child: handle)
                : handle,
          ),
        );
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          Flex(
            direction: axis,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < ids.length; i++)
                SizedBox(
                  width: vertical ? null : sizes[ids[i]],
                  height: vertical ? sizes[ids[i]] : null,
                  child: children[i],
                ),
            ],
          ),
          ...handles,
        ],
      );
    },
  );
}
