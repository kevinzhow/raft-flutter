import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import 'search_continuation.dart';

String searchIncompleteNote(
  BuildContext context,
  SearchContinuation continuation,
) {
  final through = continuation.searchedThrough;
  if (through == null) {
    return raftText(
      context,
      'Only part of the messages has been searched so far.',
    );
  }
  final zh = Localizations.localeOf(context).languageCode == 'zh';
  final locale = zh ? 'zh_CN' : 'en';
  final local = through.toLocal();
  String time;
  try {
    final date = DateFormat.yMMMd(locale);
    time = zh
        ? '${date.format(local)} ${DateFormat.Hm(locale).format(local)}'
        : '${date.format(local)}, ${DateFormat.jm(locale).format(local)}';
  } catch (_) {
    time = local.toString();
  }
  return raftFormat(
    context,
    'Searched messages back to {time}. Older messages have not been searched yet.',
    {'time': time},
  );
}

class SearchContinuing extends StatefulWidget {
  const SearchContinuing({
    super.key,
    required this.onMore,
    required this.failure,
    required this.builder,
  });

  final FutureOr<void> Function() onMore;

  final bool failure;
  final Widget Function(
    BuildContext context,
    bool loading,
    bool failed,
    VoidCallback press,
  )
  builder;

  @override
  State<SearchContinuing> createState() => _SearchContinuingState();
}

class _SearchContinuingState extends State<SearchContinuing> {
  bool loading = false, failed = false;

  Future<void> press() async {
    if (loading) return;
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      await widget.onMore();
    } catch (_) {}
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          loading = false;
          failed = widget.failure;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, loading, failed, press);
}

class SearchContinueButton extends StatelessWidget {
  const SearchContinueButton({
    super.key,
    required this.continuing,
    required this.loading,
    required this.onPressed,
  });

  final bool continuing, loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => RaftRecipeButton(
    label: raftText(
      context,
      loading
          ? 'Loading…'
          : continuing
          ? 'Continue searching'
          : 'Load more',
    ),
    variant: RaftButtonRecipeVariant.outline,
    size: RaftButtonRecipeSize.sm,
    disabled: loading,
    onPressed: onPressed,
  );
}

class SearchLoadMoreFailed extends StatelessWidget {
  const SearchLoadMoreFailed({
    super.key,
    required this.loading,
    required this.onRetry,
  });
  final bool loading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => RaftBanner(
    key: const Key('search-load-more-failed'),
    status: RaftBannerRecipeStatus.warning,
    glyph: RaftGlyph.alertTriangle,
    description: raftText(context, 'Could not load more results.'),
    action: RaftRecipeButton(
      label: raftText(context, loading ? 'Loading…' : 'Retry'),
      variant: RaftButtonRecipeVariant.outline,
      size: RaftButtonRecipeSize.sm,
      disabled: loading,
      onPressed: onRetry,
    ),
  );
}

class SearchContinueFooter extends StatelessWidget {
  const SearchContinueFooter({
    super.key,
    required this.continuation,
    required this.onMore,
    required this.failure,
  });
  final SearchContinuation continuation;
  final FutureOr<void> Function() onMore;
  final bool failure;

  @override
  Widget build(BuildContext context) {
    return SearchContinuing(
      onMore: onMore,
      failure: failure,
      builder: (context, loading, failed, press) => RaftSearchFooter(
        children: [
          if (continuation.pending && !failed)
            RaftSearchNote(
              searchIncompleteNote(context, continuation),
              key: const Key('search-incomplete-note'),
            ),
          if (failed)
            SearchLoadMoreFailed(loading: loading, onRetry: press)
          else
            SearchContinueButton(
              key: const Key('search-continue'),
              continuing: continuation.pending,
              loading: loading,
              onPressed: press,
            ),
        ],
      ),
    );
  }
}

class SearchIncompleteEmpty extends StatelessWidget {
  const SearchIncompleteEmpty({
    super.key,
    required this.continuation,
    required this.onMore,
    required this.failure,
  });
  final SearchContinuation continuation;
  final FutureOr<void> Function() onMore;
  final bool failure;

  @override
  Widget build(BuildContext context) => SearchContinuing(
    onMore: onMore,
    failure: failure,
    builder: (context, loading, failed, press) => RaftSearchEmptyFrame(
      footer: failed
          ? SearchLoadMoreFailed(loading: loading, onRetry: press)
          : null,
      child: RaftProductEmptyState(
        title: raftText(context, 'No matches yet'),
        description: searchIncompleteNote(context, continuation),
        icon: (context, size, color) =>
            RaftIcon(RaftGlyph.search, size: size, color: color),
        action: SearchContinueButton(
          key: const Key('search-continue'),
          continuing: true,
          loading: loading,
          onPressed: press,
        ),
      ),
    ),
  );
}
