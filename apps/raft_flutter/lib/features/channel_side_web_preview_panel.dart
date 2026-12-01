import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'channel_side_card.dart' show ChannelSideHeadWrapper;
import 'channel_side_layout.dart' show ChannelSideSection;
import 'channel_side_web_preview.dart';

enum WebPreviewNavigation { stay, browser, refuse }

WebPreviewNavigation webPreviewNavigation(
  String url, {
  required bool isMainFrame,
}) {
  if (!isMainFrame) return WebPreviewNavigation.stay;
  if (url == 'about:blank') return WebPreviewNavigation.stay;
  return switch (Uri.tryParse(url)?.scheme) {
    'https' => WebPreviewNavigation.stay,
    'http' => WebPreviewNavigation.browser,
    _ => WebPreviewNavigation.refuse,
  };
}

Future<void> _launchInBrowser(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

class WebPreviewPanel extends StatelessWidget {
  const WebPreviewPanel({
    super.key,
    required this.store,
    required this.page,
    this.covering = false,
    this.openExternal = _launchInBrowser,
    this.headWrapper,
  });

  final ChannelSideHeadWrapper? headWrapper;

  final WebPreviewStore store;
  final WebPreviewPage page;
  final bool covering;

  final FutureOr<void> Function(String url) openExternal;

  Widget _head(BuildContext context, Widget head) =>
      headWrapper?.call(context, ChannelSideSection.artifact, head) ?? head;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, store.platform.voiceOverState]),
    builder: (context, _) {
      final t = RaftTokens.of(context);
      final parts = webPreviewAddressParts(page.url);
      final framed = canFrameWebPreview(page.url);
      final showsHere = framed && store.platform.frames;
      void open() => unawaited(Future.sync(() => openExternal(page.url)));
      final toWidth = store.width == WebPreviewWidth.desktop
          ? WebPreviewWidth.phone
          : WebPreviewWidth.desktop;
      final widthLabel = raftText(
        context,
        toWidth == WebPreviewWidth.phone ? 'Phone width' : 'Desktop width',
      );
      final openLabel = raftText(context, 'Open in browser');
      final refreshLabel = raftText(context, 'Refresh');
      final closeLabel = raftText(context, 'Close');
      Widget panel = Semantics(
        container: true,
        explicitChildNodes: true,
        label: raftFormat(context, 'Web preview: {host}', {'host': parts.host}),
        child: ColoredBox(
          key: const ValueKey('web-preview'),
          color: t.panel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _head(
                context,
                RaftPanelHeaderBar(
                  key: const ValueKey('web-preview-header'),
                  title: parts.host,
                  subtitle: parts.rest.isEmpty ? null : parts.rest,
                  onBack: covering ? store.close : null,
                  backKey: const ValueKey('web-preview-back'),
                  backTooltip: closeLabel,
                  actions: [
                    RaftPanelAction(
                      key: const ValueKey('web-preview-open-tab'),
                      glyph: RaftGlyph.arrowUpRight,
                      tooltip: openLabel,
                      onPressed: open,
                      minHitExtent: RaftMetrics.touchTarget,
                    ),
                    if (showsHere && !covering)
                      RaftPanelAction(
                        key: const ValueKey('web-preview-width'),
                        glyph: toWidth == WebPreviewWidth.phone
                            ? RaftGlyph.smartphone
                            : RaftGlyph.monitor,
                        tooltip: widthLabel,
                        onPressed: () => store.setWidth(toWidth),
                        minHitExtent: RaftMetrics.touchTarget,
                      ),
                    if (showsHere)
                      RaftPanelAction(
                        key: const ValueKey('web-preview-refresh'),
                        glyph: RaftGlyph.refreshCw,
                        tooltip: refreshLabel,
                        onPressed: store.reload,
                        minHitExtent: RaftMetrics.touchTarget,
                      ),
                    if (!covering)
                      RaftPanelAction(
                        key: const ValueKey('web-preview-close'),
                        glyph: RaftGlyph.x,
                        tooltip: closeLabel,
                        onPressed: store.close,
                        minHitExtent: RaftMetrics.touchTarget,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: showsHere
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _SiteFrame(
                              key: ValueKey('${page.url}#${store.reloads}'),
                              url: page.url,
                              phoneWidth:
                                  !covering &&
                                  store.width == WebPreviewWidth.phone,
                              openExternal: openExternal,
                            ),
                          ),
                          _NotShowingLine(onOpen: open),
                        ],
                      )
                    : Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(RaftSpace.x6),
                          child: framed
                              ? RaftEmptyState(
                                  key: const ValueKey('web-preview-browser'),
                                  glyph: RaftGlyph.arrowUpRight,
                                  title: parts.host,
                                  detail: '',
                                  action: _OpenButton(
                                    keyName: 'web-preview-browser-open',
                                    label: openLabel,
                                    onPressed: open,
                                  ),
                                )
                              : RaftEmptyState(
                                  key: const ValueKey('web-preview-insecure'),
                                  glyph: RaftGlyph.shieldAlert,
                                  titleHeading: true,
                                  title: raftText(
                                    context,
                                    'This page can’t be shown here',
                                  ),
                                  detail: raftText(
                                    context,
                                    'It uses http://, which isn’t secure, so it can’t be shown inside Raft.',
                                  ),
                                  action: _OpenButton(
                                    keyName: 'web-preview-insecure-open',
                                    label: openLabel,
                                    onPressed: open,
                                  ),
                                ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      );
      panel = CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): store.close,
        },
        child: Focus(autofocus: true, child: panel),
      );
      return covering
          ? RaftBackDismiss(onDismiss: store.close, child: panel)
          : panel;
    },
  );
}

class _OpenButton extends StatelessWidget {
  const _OpenButton({
    required this.keyName,
    required this.label,
    required this.onPressed,
  });
  final String keyName, label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => RaftButton(
    key: ValueKey(keyName),
    label: label,
    uiVariant: RaftButtonVariant.standard,
    uiSize: RaftButtonSize.md,
    onPressed: onPressed,
  );
}

class _NotShowingLine extends StatelessWidget {
  const _NotShowingLine({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = t.scale(t.typeSlot('caption'), color: t.ui.foregroundMuted);
    return Container(
      key: const ValueKey('web-preview-hint'),
      padding: const EdgeInsets.symmetric(
        horizontal: RaftSpace.x4,
        vertical: RaftSpace.x1_5,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.ui.lineSeam)),
      ),
      child: Text.rich(
        TextSpan(
          children: raftRichText(
            context,
            'Page not showing? <link>Open in new tab</link>',
            {
              'link': (inner) => WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: RaftTextLink(
                  key: const ValueKey('web-preview-hint-open'),
                  label: inner,
                  variant: RaftTextLinkVariant.muted,
                  scale: null,
                  textStyle: style,
                  onPressed: onOpen,
                ),
              ),
            },
          ),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
  }
}

class _SiteFrame extends StatefulWidget {
  const _SiteFrame({
    super.key,
    required this.url,
    required this.phoneWidth,
    required this.openExternal,
  });
  final String url;
  final bool phoneWidth;
  final FutureOr<void> Function(String url) openExternal;

  @override
  State<_SiteFrame> createState() => _SiteFrameState();
}

class _SiteFrameState extends State<_SiteFrame> {
  final controller = WebViewController();
  bool started = false;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (request) {
          switch (webPreviewNavigation(
            request.url,
            isMainFrame: request.isMainFrame,
          )) {
            case WebPreviewNavigation.stay:
              return NavigationDecision.navigate;
            case WebPreviewNavigation.browser:
              unawaited(Future.sync(() => widget.openExternal(request.url)));
              return NavigationDecision.prevent;
            case WebPreviewNavigation.refuse:
              return NavigationDecision.prevent;
          }
        },
      ),
    );
    if (!mounted) return;
    await controller.loadRequest(Uri.parse(widget.url));
    if (mounted) setState(() => started = true);
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final frame = started
        ? WebViewWidget(controller: controller)
        : const SizedBox.expand();
    if (!widget.phoneWidth) return frame;
    return ColoredBox(
      key: const ValueKey('web-preview-phone'),
      color: t.ui.fillMuted,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: RaftSpace.x4),
        child: Center(
          child: Container(
            width: webPreviewPhoneWidth,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: t.ui.layerCard,
              // ds-allow: Web rounded-[6px] of the phone-width frame, no token
              borderRadius: const BorderRadius.all(Radius.circular(6)),
              border: Border.all(color: t.ui.lineHairline),
            ),
            child: frame,
          ),
        ),
      ),
    );
  }
}
