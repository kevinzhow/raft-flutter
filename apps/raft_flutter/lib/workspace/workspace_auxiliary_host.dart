import 'package:flutter/widgets.dart';

import '../data/workspace_controller.dart';
import '../data/source_channel_files_store.dart';
import '../features/attachment_preview_dialog.dart';
import '../features/attachment_html_preview.dart';
import '../features/private_route_guard.dart' show channelSearchPageAuthority;
import '../features/channel_files_media.dart';
import '../features/channel_side_tasks_panel.dart';
import '../features/channel_side_store.dart' show ChannelTasksFilter;
import '../features/channel_side_web_preview.dart';
import '../features/source_channel_files_actions.dart';
import '../features/source_channel_files_view.dart';
import '../features/desktop_browser_native_page.dart';
import '../features/desktop_browser_address.dart';
import '../features/desktop_browser_panel.dart';
import '../features/desktop_browser_session.dart';
import '../features/desktop_browser_tabs.dart';
import 'open_object.dart';
import 'workspace_new_tab.dart';
import 'page_object.dart';
import 'workspace_panes.dart';

/// Auxiliary bodies own only presentation state; stores remain workspace owned.
class WorkspaceAuxiliaryHost extends StatefulWidget {
  const WorkspaceAuxiliaryHost({
    super.key,
    required this.workspace,
    required this.state,
    required this.router,
    required this.onClose,
  });
  final WorkspaceController workspace;
  final WorkspaceTabState state;
  final OpenObjectRouter router;
  final VoidCallback onClose;
  @override
  State<WorkspaceAuxiliaryHost> createState() => _WorkspaceAuxiliaryHostState();
}

class _WorkspaceAuxiliaryHostState extends State<WorkspaceAuxiliaryHost> {
  final browser = DesktopBrowserTabs();
  final session = DesktopBrowserSession();
  ChannelTasksFilter filter = ChannelTasksFilter.all;
  SourceChannelFilesActions? actions;
  int? consumed;
  BrowserHistoryActions? history;
  late final authority = channelSearchPageAuthority(widget.workspace);
  bool get authorized =>
      mounted && channelSearchPageAuthority(widget.workspace) == authority;
  ObjectRef get ref => widget.state.tab.ref;
  late final String channel =
      ref.fields['channelId'] as String? ??
      (ref.fields['file'] is Map
          ? (ref.fields['file'] as Map)['channelId'] as String?
          : null) ??
      widget.workspace.channel?.id ??
      '';
  final slot = 'shell';

  @override
  void initState() {
    super.initState();
    consume();
  }

  @override
  void didUpdateWidget(WorkspaceAuxiliaryHost old) {
    super.didUpdateWidget(old);
    consume();
  }

  void consume() {
    if (consumed == widget.state.tab.openSeq) return;
    consumed = widget.state.tab.openSeq;
    if (ref.kind == 'page') {
      final app = ref.fields['app'];
      final clientId = app is Map ? app['clientId'] : null;
      final registered = widget.router.pages.apps.values
          .where((v) => v.clientId.toLowerCase() == '$clientId'.toLowerCase())
          .firstOrNull;
      final url = PageObjects.normalize(
        ref.fields['url'] as String? ?? registered?.startUrl,
      );
      if (url != null) {
        final active = browser.forConversation(slot)?.active;
        if (active == null) {
          browser.open(slot, Uri.parse(url));
        } else {
          browser.navigate(slot, active.id, Uri.parse(url));
        }
      }
    }
  }

  @override
  void dispose() {
    actions?.dispose();
    browser.dispose();
    session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.workspace;
    switch (ref.kind) {
      case 'file':
        final metadata = Map<String, dynamic>.from(ref.fields['file'] as Map);
        final file = SourceChannelFileEntry(
          metadata,
          ref.fields['messageId'] as String? ?? '',
          channel,
          channel,
          null,
          'message',
          '',
        );
        actions ??= SourceChannelFilesActions(
          controller: w,
          authorized: (_) => authorized,
          context: () => context,
        );
        final html =
            '${metadata['mimeType']}'.split(';').first == 'text/html' ||
            '${metadata['filename']}'.toLowerCase().endsWith('.html');
        if (html) {
          return HtmlAttachmentPreviewDialog(
            controller: w,
            metadata: metadata,
            authorized: () => authorized,
            onClose: widget.onClose,
            onDownload: () => actions!.download(file),
            page: true,
          );
        }
        return AttachmentPreviewDialog(
          controller: w,
          metadata: metadata,
          channelId: channel,
          authorized: () => authorized,
          page: true,
          onClose: widget.onClose,
          onDownload: () => actions!.download(file),
        );
      case 'panel':
        if (ref.fields['panel'] == 'tasks') {
          return ChannelSideTasksPanel(
            controller: w,
            channelId: channel,
            filter: filter,
            onFilterChanged: (v) => setState(() => filter = v),
            covering: widget.state.layout == TabLayout.phone,
            onOpenTask: (task) => widget.router.openInShell(
              ObjectRef('task', {'taskId': task['id'], 'channelId': channel}),
              OpenOptions(
                source: OpenSource.panel,
                paneId: widget.router.panes.paneOf(widget.state.tab.id)?.id,
              ),
            ),
          );
        }
        final media = ChannelFilesMedia(w);
        final formatter = media.formatter(context);
        return SourceChannelFilesView(
          controller: w,
          channelId: channel,
          compact: true,
          formatCompactDate: formatter.compactDate,
          formatFullDate: formatter.mediumDateTime,
          formatCreatedAt: formatter.shortDateTime,
          acquireImage: media.acquireImage,
          peekImage: media.peekImage,
        );
      case 'page':
        return ListenableBuilder(
          listenable: browser,
          builder: (context, _) {
            final tab = browser.forConversation(slot)?.active;
            if (tab == null) return const SizedBox.shrink();
            final page = DesktopBrowserNativePage(
              tab: tab,
              visible: widget.state.visible,
              parked: !widget.state.visible,
              session: session,
              raftHosts: raftAppHostnames(w),
              events: (
                state: (state) => browser.report(slot, tab.id, state),
                history: (value) {
                  if (mounted) setState(() => history = value);
                },
                openExternal: openBrowserExternal,
                closeTab: widget.onClose,
              ),
            );
            return Column(
              children: [
                DesktopBrowserAddress(
                  tab: tab,
                  raftHosts: raftAppHostnames(w),
                  navigate: (url) => browser.navigate(slot, tab.id, url),
                  openExternal: openBrowserExternal,
                  history: history,
                ),
                Expanded(child: page),
              ],
            );
          },
        );
      case 'newTab':
        return WorkspaceNewTab(
          workspace: w,
          router: widget.router,
          tab: widget.state.tab,
          visible: widget.state.visible,
        );
      default:
        throw UnsupportedError('No content host for ${ref.kind}');
    }
  }
}
