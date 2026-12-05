import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'installed_apps.dart';

/// A desktop browser tab's icon (Web `BrowserTabIcon`): on a page of an App
/// installed on this Server, the App's registered icon, with the sticker's
/// rounded corner; else, and until that icon has loaded, [glyph].
class BrowserTabIcon extends StatelessWidget {
  const BrowserTabIcon({
    super.key,
    required this.url,
    required this.apps,
    required this.glyph,
    required this.size,
    this.color,
  });

  final Uri? url;
  final ValueListenable<InstalledAppOrigins>? apps;
  final RaftGlyph glyph;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fallback = RaftIcon(glyph, size: size, color: color);
    final (url, apps) = (this.url, this.apps);
    if (url == null || apps == null) return fallback;
    return ValueListenableBuilder(
      valueListenable: apps,
      builder: (context, origins, _) {
        final icon = origins.appFor(url.toString())?.iconUrl;
        if (icon == null) return fallback;
        return ClipRRect(
          key: const ValueKey('browser-tab-app-icon'),
          borderRadius: BorderRadius.circular(RaftRadius.sticker),
          child: RaftSizedImage.avatar(
            icon,
            width: size,
            height: size,
            fit: BoxFit.cover,
            frameBuilder: (_, image, frame, sync) =>
                frame == null && !sync ? fallback : image,
            errorBuilder: (_, _, _) => fallback,
          ),
        );
      },
    );
  }
}
