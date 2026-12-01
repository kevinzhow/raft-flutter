import 'raft/checkbox.dart' show RaftCheckbox;
import 'form_controls.dart' show RaftField, RaftInputGroup, RaftInputGroupAddon;
import 'recipes/input_group.g.dart' show RaftInputGroupRecipeVariant;

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'auth_account_link.dart';
import 'raft_underline.dart';
import 'banner.dart';
import 'brand.dart';
import 'components.dart';
import 'css_pixel_snap.dart';
import 'design_primitives.dart';
import 'icons.dart';
import 'interaction.dart';
import 'keyboard_reveal.dart';
import 'localization.dart';
import 'onboarding_previews.dart';
import 'page_tokens.dart';
import 'recipes/button_variants.g.dart';
import 'status_bar.dart';
import 'raft/ui_tokens.dart';
import 'tokens/tokens.dart' show RaftTypeScale;
import 'theme.dart' hide RaftFieldRecipe;
import 'recipe_surface.dart' show RaftCssBoxDecoration;

class RaftAuthHeaderScope extends InheritedWidget {
  const RaftAuthHeaderScope({
    super.key,
    required this.external,
    required super.child,
  });

  final bool external;

  static bool externalOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<RaftAuthHeaderScope>()
          ?.external ??
      false;

  @override
  bool updateShouldNotify(RaftAuthHeaderScope oldWidget) =>
      external != oldWidget.external;
}

Widget _authCanvas(BuildContext context, RaftTokens t, Widget child) {
  final safe = MediaQuery.paddingOf(context);
  final keyboard = MediaQuery.viewInsetsOf(context).bottom;
  return Material(
    color: t.canvas,
    child: DefaultTextStyle.merge(
      style: TextStyle(fontFamily: t.headingFont, color: t.semantic.foreground),
      child: Padding(
        padding: EdgeInsets.only(
          top: safe.top,
          bottom: keyboard > 0 ? keyboard : safe.bottom + 16,
        ),
        child: child,
      ),
    ),
  );
}

TextStyle _mutedHeading(
  RaftTokens t, {
  double size = 14,
  double line = 20,
  Color? color,
}) => RaftTypography.heading(
  t,
  size: size,
  line: line,
  weight: FontWeight.w400,
  color: color ?? t.muted,
);

Widget _serverLink(String server, VoidCallback? onServer) => RaftAuthTextLink(
  key: const Key('login-server'),
  label: server,
  onTap: onServer,
  small: true,
  inline: true,
);

Widget _paddedBanner(
  String text, {
  Key? key,
  bool info = false,
  bool success = false,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 16),
  child: RaftAuthBanner(key: key, text: text, info: info, success: success),
);

class RaftAuthShell extends StatelessWidget {
  const RaftAuthShell({
    super.key,
    required this.child,
    this.server,
    this.onServer,
    this.padding,
    this.formPanel = false,
    this.overlayLink,
  });

  final bool formPanel;
  final Widget child;

  final Widget? overlayLink;
  final String? server;
  final VoidCallback? onServer;

  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final safe = MediaQuery.paddingOf(context);
    final externalHeader = RaftAuthHeaderScope.externalOf(context);
    final wide = MediaQuery.sizeOf(context).width >= 640; // Tailwind `sm`
    final content = Padding(
      padding:
          padding ??
          (formPanel
              ? EdgeInsets.symmetric(horizontal: wide ? 40 : 24, vertical: 40)
              : EdgeInsets.symmetric(
                  horizontal: wide ? 32 : 20,
                  vertical: wide ? 56 : 40,
                )),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 448), // max-w-md
          child: child,
        ),
      ),
    );
    final page = _authCanvas(
      context,
      t,
      LayoutBuilder(
        builder: (context, box) {
          final bar = RaftAuthTopBar(server: server, onServer: onServer);
          if (!box.hasBoundedHeight) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [if (!externalHeader) bar, content],
            );
          }
          final barHeight = externalHeader ? 0.0 : RaftAuthTopBar.heightFor(t);
          return RaftKeyboardScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!externalHeader) bar,
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0.0, box.maxHeight - barHeight),
                  ),
                  child: Align(child: content),
                ),
              ],
            ),
          );
        },
      ),
    );
    final footerServer = externalHeader && server != null;
    if (overlayLink == null && !footerServer) {
      return RaftStatusBarHost(fallback: t.canvas, child: page);
    }
    return RaftStatusBarHost(
      fallback: t.canvas,
      expand: true,
      child: Stack(
        children: [
          Positioned.fill(child: page),
          if (overlayLink != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: safe.bottom + 24,
              child: Center(child: overlayLink),
            ),
          if (footerServer)
            Positioned(
              right: 24,
              bottom: safe.bottom + (overlayLink == null ? 24 : 64),
              child: Semantics(
                button: true,
                enabled: onServer != null,
                onTap: onServer,
                excludeSemantics: true,
                label: '${raftText(context, 'Server URL')}: $server',
                child: _serverLink(server!, onServer),
              ),
            ),
        ],
      ),
    );
  }
}

class RaftAuthTopBar extends StatelessWidget {
  const RaftAuthTopBar({super.key, this.server, this.onServer});

  final String? server;
  final VoidCallback? onServer;

  static double heightFor(RaftTokens t) => t.size('size.authBar', fallback: 56);

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final headerColor = t.colors['layer-auth-header'] ?? t.panel;
    return RaftStatusBarSource(
      color: headerColor,
      child: Container(
        height: heightFor(t),
        padding: EdgeInsets.symmetric(
          horizontal: width >= 768 ? 32 : (width >= 640 ? 24 : 16),
        ),
        decoration: BoxDecoration(
          color: headerColor,
          border: Border(
            bottom: BorderSide(color: t.colors['line-auth-header']!),
          ),
        ),
        child: Row(
          children: [
            const RaftBrandMark(RaftBrandMarkKind.logo, height: 20),
            const Spacer(),
            if (server case final server?)
              Semantics(
                button: true,
                label: raftText(context, 'Server URL'),
                child: _serverLink(server, onServer),
              ),
          ],
        ),
      ),
    );
  }
}

class RaftAuthIntro extends StatelessWidget {
  const RaftAuthIntro({
    super.key,
    required this.title,
    this.description,
    this.descriptionSpan,
    this.children = const [],
  });
  final String title;
  final String? description;

  final InlineSpan? descriptionSpan;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final descriptionStyle = _mutedHeading(
      t,
      size: t.size('type.authDescription.size', fallback: 15),
      line: t.size('type.authDescription.line', fallback: 20),
    );
    final descriptionWidget = switch ((descriptionSpan, description)) {
      (final span?, _) => Text.rich(
        span,
        textAlign: TextAlign.center,
        style: descriptionStyle,
      ),
      (_, final text?) => Text(
        text,
        textAlign: TextAlign.center,
        style: descriptionStyle,
      ),
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          RaftBrandMark(
            RaftBrandMarkKind.icon,
            height: 36,
            width: 36,
            invert: t.dark,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: RaftTypography.heading(
              t,
              size: t.size('type.authTitle.size', fallback: 22),
              line: t.size('type.authTitle.line', fallback: 28),
              color: t.semantic.foreground,
            ),
          ),
          if (descriptionWidget != null) ...[
            const SizedBox(height: 8),
            descriptionWidget,
          ],
          ...children,
        ],
      ),
    );
  }
}

class RaftAuthField extends StatelessWidget {
  const RaftAuthField({
    super.key,
    required this.label,
    required this.child,
    this.helper,
    this.helperHint = false,
    this.helperRecipe = false,
    this.error,
    this.surface = true,
    this.labelAction,
  });
  final String label;
  final Widget child;

  final Widget? labelAction;

  final String? helper;
  final bool helperHint;
  final bool helperRecipe;

  final String? error;

  final bool surface;

  @override
  Widget build(BuildContext context) => RaftField(
    label: label,
    hint: helper,
    error: error,
    labelAction: labelAction,
    child: child,
  );
}

class RaftAuthBrowserHelp extends StatefulWidget {
  const RaftAuthBrowserHelp({
    super.key,
    required this.onCopyLink,
    required this.onOpenAgain,
  });
  final VoidCallback onCopyLink, onOpenAgain;

  @override
  State<RaftAuthBrowserHelp> createState() => _RaftAuthBrowserHelpState();
}

class _RaftAuthBrowserHelpState extends State<RaftAuthBrowserHelp> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    String tr(String s) => raftText(context, s);
    return Column(
      key: const ValueKey('auth-browser-help'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Text(
          tr("Browser didn't open?"),
          textAlign: TextAlign.center,
          style: _mutedHeading(t),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          children: [
            RaftAuthTextLink(
              key: const ValueKey('auth-copy-sign-in-link'),
              label: tr(_copied ? 'Link Copied' : 'Copy Sign-in Link'),
              onTap: () {
                widget.onCopyLink();
                setState(() => _copied = true);
              },
              bold: true,
            ),
            RaftAuthTextLink(
              key: const ValueKey('auth-open-again'),
              label: tr('Open Again'),
              onTap: widget.onOpenAgain,
              bold: true,
            ),
          ],
        ),
      ],
    );
  }
}

class RaftAuthUsageDataNotice extends StatelessWidget {
  const RaftAuthUsageDataNotice({super.key});

  @override
  Widget build(BuildContext context) => Text(
    raftText(
      context,
      'Raft collects usage data to improve the product. You can turn it off anytime in Settings.',
    ),
    key: const Key('legal-usage-data-notice'),
    textAlign: TextAlign.center,
    style: _mutedHeading(RaftTokens.of(context), size: 12, line: 16),
  );
}

class RaftAuthSubmit extends StatelessWidget {
  const RaftAuthSubmit({super.key, required this.label, this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => RaftAuthWideButton(
    onPressed: onPressed,
    variant: RaftControlVariant.accent,
    label: label,
  );
}

class RaftAuthWideButton extends StatelessWidget {
  const RaftAuthWideButton({
    super.key,
    required this.label,
    required this.variant,
    this.onPressed,
    this.leading,
    this.gap,
  });
  final String label;
  final RaftControlVariant variant;
  final VoidCallback? onPressed;
  final Widget? leading;
  final double? gap;

  @override
  Widget build(BuildContext context) {
    final button = RaftButton(
      label: label,
      variant: variant,
      size: RaftButtonRecipeSize.lg,
      metricsKey: variant == RaftControlVariant.accent ? 'authSubmit' : null,
      expand: true,
      onPressed: onPressed,
      leading: leading,
      gap: gap,
    );
    return variant == RaftControlVariant.accent
        ? RaftPrimaryAction(child: button)
        : button;
  }
}

class RaftAuthOrDivider extends StatelessWidget {
  const RaftAuthOrDivider({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rule = Expanded(
      child: Container(height: 2, color: t.semantic.lineStrong),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        spacing: 12,
        children: [
          rule,
          Text(
            label,
            style: RaftTypography.heading(
              t,
              size: 12,
              line: 16,
              color: t.muted,
            ),
          ),
          rule,
        ],
      ),
    );
  }
}

class RaftAuthSocialButton extends StatelessWidget {
  const RaftAuthSocialButton({
    super.key,
    required this.provider,
    required this.label,
    this.onPressed,
  });
  final String provider, label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final mark = switch (provider) {
      'google' => RaftBrandMarkKind.google,
      'github' => RaftBrandMarkKind.github,
      _ => RaftBrandMarkKind.apple,
    };
    return RaftAuthWideButton(
      onPressed: onPressed,
      variant: RaftControlVariant.outline,
      label: label,
      gap: 12, // gap-3
      leading: RaftBrandMark(
        mark,
        height: 20,
        width: 20,
        invert: t.dark && mark != RaftBrandMarkKind.google,
      ),
    );
  }
}

class RaftAuthLegalCheckbox extends StatefulWidget {
  const RaftAuthLegalCheckbox({
    super.key,
    required this.checked,
    required this.onChanged,
    required this.onTerms,
    required this.onPrivacy,
  });
  final bool checked;
  final ValueChanged<bool>? onChanged;
  final VoidCallback onTerms, onPrivacy;
  @override
  State<RaftAuthLegalCheckbox> createState() => _RaftAuthLegalCheckboxState();
}

mixin _LegalLinksState<T extends StatefulWidget> on State<T> {
  VoidCallback get _onTerms;
  VoidCallback get _onPrivacy;

  late final terms = TapGestureRecognizer()..onTap = () => _onTerms();
  late final privacy = TapGestureRecognizer()..onTap = () => _onPrivacy();

  @override
  void dispose() {
    terms.dispose();
    privacy.dispose();
    super.dispose();
  }

  Widget buildLegalCopy(
    BuildContext context, {
    required String template,
    required TextStyle style,
    required double linkSize,
    TextAlign? textAlign,
    TextStyle? legacyLink,
  }) => RaftUnderlines(
    child: Text.rich(
      textAlign: textAlign,
      TextSpan(
        style: style,
        children: raftRichText(context, template, {
          'terms': (text) =>
              _legalLink(context, text, terms, linkSize, legacy: legacyLink),
          'privacy': (text) =>
              _legalLink(context, text, privacy, linkSize, legacy: legacyLink),
        }),
      ),
    ),
  );
}

class _RaftAuthLegalCheckboxState extends State<RaftAuthLegalCheckbox>
    with _LegalLinksState {
  @override
  VoidCallback get _onTerms => widget.onTerms;

  @override
  VoidCallback get _onPrivacy => widget.onPrivacy;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final web124 = t.textLinksUnderlined;
    final callout = t.typeSlot('callout');
    final base = web124
        ? RaftTypography.heading(
            t,
            size: callout.fontSize,
            line: callout.lineHeight,
            weight: FontWeight.w600,
            color: t.semantic.foreground,
          )
        : _mutedHeading(t);
    final link = base.copyWith(fontWeight: FontWeight.w700, color: t.strong);
    final onChanged = widget.onChanged;
    Widget copy = buildLegalCopy(
      context,
      template: 'I agree to the <terms>Terms of Service</terms> and acknowledge the <privacy>Privacy Policy</privacy>.',
      style: base,
      linkSize: base.fontSize ?? 14,
      legacyLink: link,
    );
    if (web124 && onChanged != null) {
      copy = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!widget.checked),
        child: copy,
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: web124 ? 8 : 10, // gap-2 / gap-2.5
      children: [
        Padding(
          padding: EdgeInsets.only(top: web124 ? 0 : 2), // mt-0.5
          child: RaftCheckbox(
            key: const Key('register-legal'),
            value: widget.checked,
            onChanged: widget.onChanged,
          ),
        ),
        Expanded(child: copy),
      ],
    );
  }
}

InlineSpan _legalLink(
  BuildContext context,
  String text,
  TapGestureRecognizer recognizer,
  double fontSize, {
  TextStyle? legacy,
}) {
  final t = RaftTokens.of(context);
  final ink = t.colors['foreground-legal-link'];
  if (!t.textLinksUnderlined) {
    return RaftUnderlineSpan(
      text: text,
      recognizer: recognizer,
      style: legacy ?? TextStyle(color: ink),
    );
  }
  return TextSpan(
    children: [
      RaftUnderlineSpan(
        text: text,
        recognizer: recognizer,
        style: TextStyle(color: ink),
        semanticsLabel: '$text ${raftText(context, '(opens in a new tab)')}',
        color: ink?.withValues(alpha: .4),
        thickness: 2,
        offset: 2,
      ),
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Padding(
          padding: const EdgeInsets.only(left: 2),
          child: ExcludeSemantics(
            child: RaftIcon(
              RaftGlyph.arrowUpRight,
              key: const Key('auth-legal-external'),
              size: fontSize * .857,
              color: ink,
            ),
          ),
        ),
      ),
    ],
  );
}

class RaftAuthLegalNotice extends StatefulWidget {
  const RaftAuthLegalNotice({
    super.key,
    required this.onTerms,
    required this.onPrivacy,
  });
  final VoidCallback onTerms, onPrivacy;
  @override
  State<RaftAuthLegalNotice> createState() => _RaftAuthLegalNoticeState();
}

class _RaftAuthLegalNoticeState extends State<RaftAuthLegalNotice>
    with _LegalLinksState {
  @override
  VoidCallback get _onTerms => widget.onTerms;

  @override
  VoidCallback get _onPrivacy => widget.onPrivacy;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final base = RaftTypography.sans(
      t,
      size: RaftSansSize.caption,
      color: t.muted,
    ).copyWith(height: t.size('type.authLegal.line', fallback: 16) / 12);
    return buildLegalCopy(
      context,
      template: 'By continuing, you agree to the <terms>Terms of Service</terms> and <privacy>Privacy Policy</privacy>.',
      style: base,
      linkSize: 12,
      textAlign: TextAlign.center,
    );
  }
}

class RaftAuthTextLink extends StatelessWidget {
  const RaftAuthTextLink({
    super.key,
    required this.label,
    this.onTap,
    this.small = false,
    this.primary = false,
    this.bold = false,
    this.centeredLine = false,
    this.centered = false,
    this.inline = false,
    this.sans = false,
  });
  final String label;

  final bool inline;

  final bool sans;

  final bool centered;

  final bool centeredLine;
  final VoidCallback? onTap;
  final bool small;

  final bool bold;

  final bool primary;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final link = RaftInteractive(
      onPressed: onTap,
      semanticLabel: label,
      builder: (context, state) {
        final strong = !primary && (state.hovered || state.pressed);
        final underlined = t.textLinksUnderlined;
        final style = _linkStyle(
          t,
          primary: primary,
          bold: bold,
          sans: sans,
          size: small ? (underlined ? 13 : 12) : 14,
          underlined: underlined,
        );
        final ui = t.ui;
        final color = !underlined
            ? (strong ? t.strong : style.color)
            : !state.enabled
            ? ui.foregroundDisabled
            : primary || strong
            ? ui.foreground
            : ui.foregroundMuted;
        final opacity = !state.enabled
            ? .5
            : primary && state.pressed
            ? .7
            : 1.0;
        final box = DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            boxShadow: [
              if (state.focusVisible)
                BoxShadow(
                  color: (t.ink).withValues(alpha: .8),
                  spreadRadius: 2,
                ),
            ],
          ),
          child: RaftUnderlinedText(
            label,
            style: style.copyWith(color: color),
            underline: inline || state.hovered || state.focusVisible,
            underlineOffset: underlined ? 3 : null,
            underlineThickness: underlined ? 1.5 : null,
          ),
        );
        if (underlined && !state.enabled) return box;
        return Opacity(opacity: opacity, child: box);
      },
    );
    if (centeredLine) {
      return _touchLine(
        context,
        SizedBox(height: 24, child: Center(child: link)),
      );
    }
    if (centered) return _touchLine(context, Center(child: link));
    return link;
  }
}

Widget _touchLine(BuildContext context, Widget row) =>
    RaftDensityScope.of(context) == RaftDensity.touch
    ? RaftTouchTarget(
        minSize: const Size(0, RaftMetrics.touchTarget),
        child: row,
      )
    : row;

TextStyle _linkStyle(
  RaftTokens t, {
  bool primary = false,
  bool bold = false,
  bool sans = false,
  double size = 14,
  bool underlined = false,
}) {
  final weight = bold
      ? FontWeight.w700
      : primary
      ? (underlined ? FontWeight.w600 : FontWeight.w500)
      : (underlined ? FontWeight.w500 : FontWeight.w400);
  final line = switch (size) {
    14 => 20.0,
    13 => 18.0,
    _ => 16.0,
  };
  final base = sans
      ? RaftTypography.body(t, size: size, line: line, weight: weight)
      : RaftTypography.heading(t, size: size, line: line, weight: weight);
  return base.copyWith(
    color: primary ? t.colors['foreground-text-link'] : t.muted,
  );
}

class RaftAuthPrompt extends StatelessWidget {
  const RaftAuthPrompt({
    super.key,
    required this.template,
    required this.tag,
    this.onTap,
  });
  final String template, tag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final text = raftText(context, template);
    final match = RegExp('<$tag>(.*?)</$tag>').firstMatch(text);
    final before = match == null ? text : text.substring(0, match.start);
    final link = match?[1];
    final after = match == null ? '' : text.substring(match.end);
    final style = RaftTypography.sans(
      t,
      size: RaftSansSize.small,
      color: t.muted,
    );
    Widget run(String value) => Text(
      value
          .replaceFirst(RegExp(r' $'), '\u00A0')
          .replaceFirst(RegExp(r'^ '), '\u00A0'),
      textAlign: TextAlign.center,
      style: style,
    );
    return _touchLine(
      context,
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          if (before.isNotEmpty) run(before),
          if (link != null)
            RaftAuthTextLink(
              label: link,
              primary: true,
              sans: true,
              onTap: onTap,
            ),
          if (after.isNotEmpty) run(after),
        ],
      ),
    );
  }
}

class RaftAuthBanner extends StatelessWidget {
  const RaftAuthBanner({
    super.key,
    required this.text,
    this.info = false,
    this.success = false,
  });
  final String text;
  final bool info, success;

  @override
  Widget build(BuildContext context) => RaftBanner(
    description: text,
    status: success
        ? RaftBannerRecipeStatus.success
        : info
        ? RaftBannerRecipeStatus.info
        : RaftBannerRecipeStatus.warning,
  );
}

class RaftAuthAvatarField extends StatelessWidget {
  const RaftAuthAvatarField({
    super.key,
    required this.name,
    this.imageUrl,
    required this.onUpload,
    this.avatar,
  });
  final String name;
  final String? imageUrl;
  final VoidCallback? onUpload;

  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    String tr(String s) => raftText(context, s);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          tr('Profile picture'),
          style: RaftTypography.heading(t, size: 14, line: 20),
        ),
        Row(
          spacing: 12,
          children: [
            DecoratedBox(
              decoration: RaftCssBoxDecoration(boxShadow: null),
              child:
                  avatar ??
                  RaftAvatar(name: name, size: 56, imageUrl: imageUrl),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  if (avatar == null)
                    RaftTextButton(
                      label: tr('Upload'),
                      glyph: RaftGlyph.camera,
                      visualHeight: RaftMetrics.buttonSm,
                      minimumTargetSize: RaftMetrics.buttonSm,
                      onPressed: onUpload,
                    ),
                  Text(
                    tr('A default is picked for you.'),
                    style: _mutedHeading(
                      t,
                      size: 12,
                      line: 16,
                      color: t.semantic.foregroundHint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class RaftAuthSessionFooter extends StatelessWidget {
  const RaftAuthSessionFooter({super.key, required this.name, this.onSignOut});
  final String name;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return _touchLine(
      context,
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          Text(
            '${raftText(context, 'Signed in as')} $name.\u00A0',
            style: _mutedHeading(t),
          ),
          RaftAuthTextLink(
            label: raftText(context, 'Sign out'),
            inline: true,
            onTap: onSignOut,
          ),
        ],
      ),
    );
  }
}

enum RaftAuthMode { login, register, forgot, reset }

@immutable
class RaftAuthProviderEntry {
  const RaftAuthProviderEntry(this.id, this.label);
  final String id, label;
}

class RaftAuthPage extends StatelessWidget {
  const RaftAuthPage({
    super.key,
    required this.mode,
    required this.busy,
    this.emailField,
    this.tokenField,
    this.passwordField,
    this.confirmField,
    this.emailError,
    this.tokenError,
    this.passwordError,
    this.confirmError,
    this.banner,
    this.notice,
    this.accepted = false,
    this.onAccepted,
    this.onSubmit,
    this.submitKey,
    this.providers = const [],
    this.onProvider,
    this.onCancelBrowser,
    this.onCopyLink,
    this.onOpenAgain,
    required this.onMode,
    required this.onTerms,
    required this.onPrivacy,
    this.server,
    this.onServer,
    this.accountLink,
    this.reservedProviders = 0,
  });

  final int reservedProviders;

  final RaftAuthAccountLink? accountLink;
  final RaftAuthMode mode;
  final bool busy, accepted;
  final Widget? emailField, tokenField, passwordField, confirmField;
  final String? emailError, tokenError, passwordError, confirmError;
  final String? banner, notice;
  final ValueChanged<bool>? onAccepted;
  final VoidCallback? onSubmit;
  final Key? submitKey;
  final List<RaftAuthProviderEntry> providers;
  final ValueChanged<String>? onProvider;
  final VoidCallback? onCancelBrowser;

  final VoidCallback? onCopyLink, onOpenAgain;
  final ValueChanged<RaftAuthMode> onMode;
  final VoidCallback onTerms, onPrivacy;
  final String? server;
  final VoidCallback? onServer;

  String get _title => switch (mode) {
    RaftAuthMode.register => 'Create your account',
    RaftAuthMode.forgot => 'Reset password',
    RaftAuthMode.reset => 'Set new password',
    RaftAuthMode.login =>
      accountLink == null ? 'Sign in' : 'Connect to your existing account',
  };
  String get _submit => switch (mode) {
    RaftAuthMode.register => busy ? 'Creating account…' : 'Continue',
    RaftAuthMode.forgot => busy ? 'Sending…' : 'Send reset link',
    RaftAuthMode.reset => busy ? 'Resetting…' : 'Reset password',
    RaftAuthMode.login => busy ? 'Signing in…' : 'Sign in',
  };

  @override
  Widget build(BuildContext context) {
    String tr(String s) => raftText(context, s);
    final social = mode == RaftAuthMode.login || mode == RaftAuthMode.register;
    final link = accountLink;
    final form = link == null || (!link.terminal && link.passwordSignIn);
    final gap =
        RaftTokens.of(context).textLinksUnderlined &&
            RaftInteraction.of(context).pointer &&
            MediaQuery.sizeOf(context).width >= 768
        ? 12.0
        : 16.0;
    final reserving =
        providers.isEmpty && reservedProviders > 0 && social && link == null;
    Widget field(
      String label,
      Widget child,
      String? error, {
      Widget? labelAction,
    }) => RaftAuthField(
      label: tr(label),
      surface: false,
      error: error,
      labelAction: labelAction,
      child: child,
    );
    return RaftAuthShell(
      server: server,
      onServer: onServer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftAuthIntro(
            title: tr(_title),
            description: mode == RaftAuthMode.forgot
                ? tr(
                    "Enter your email and we'll send you a link to reset your password.",
                  )
                : null,
          ),
          if (link != null && !link.terminal)
            _paddedBanner(
              raftFormat(
                context,
                "This email already has a Raft account. Sign in the way you usually do, and we'll connect {provider} and take you into Raft.",
                {'provider': link.providerLabel},
              ),
            ),
          if (banner case final banner?) _paddedBanner(banner),
          if (notice case final notice?) _paddedBanner(tr(notice), info: true),
          if (mode == RaftAuthMode.reset)
            _paddedBanner(
              tr(
                "Setting a new password signs you out everywhere. Computers and agent credentials set up through a device login (Raft Computer, the raft CLI) stop working too, so you'll need to log in on them again.",
              ),
              key: const Key('reset-device-login-notice'),
              info: true,
            ),
          if (emailField != null && form)
            field('Email', emailField!, emailError),
          if (tokenField != null)
            field('Password reset link or code', tokenField!, tokenError),
          if (passwordField != null && form) ...[
            if (emailField != null || tokenField != null) SizedBox(height: gap),
            field(
              mode == RaftAuthMode.reset ? 'New password' : 'Password',
              passwordField!,
              passwordError,
              labelAction: mode == RaftAuthMode.login
                  ? RaftAuthTextLink(
                      key: const Key('login-forgot-password'),
                      label: tr('Forgot password?'),
                      onTap: () => onMode(RaftAuthMode.forgot),
                    )
                  : null,
            ),
          ],
          if (confirmField != null) ...[
            SizedBox(height: gap),
            field('Confirm password', confirmField!, confirmError),
          ],
          if (mode == RaftAuthMode.register) ...[
            SizedBox(height: gap),
            RaftAuthLegalCheckbox(
              checked: accepted,
              onChanged: busy ? null : onAccepted,
              onTerms: onTerms,
              onPrivacy: onPrivacy,
            ),
          ],
          if (form) ...[
            SizedBox(height: gap),
            RaftAuthSubmit(
              key: submitKey,
              label: link != null && !busy
                  ? raftFormat(context, 'Sign in and connect {provider}', {
                      'provider': link.providerLabel,
                    })
                  : tr(_submit),
              onPressed: onSubmit,
            ),
          ],
          if (link != null && !link.terminal && !link.passwordSignIn)
            RaftAuthTextLink(
              key: const Key('login-forgot-password'),
              label: tr('Forgot password?'),
              onTap: () => onMode(RaftAuthMode.forgot),
            ),
          if (mode == RaftAuthMode.register) ...[
            SizedBox(height: gap),
            const RaftAuthUsageDataNotice(),
          ],
          if (reserving)
            ExcludeSemantics(
              key: const ValueKey('auth-social-reserved'),
              child: Visibility.maintain(
                visible: false,
                child: IgnorePointer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      RaftAuthOrDivider(label: tr('or')),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 8,
                        children: [
                          for (var i = 0; i < reservedProviders; i++)
                            const RaftAuthSocialButton(
                              provider: 'google',
                              label: '',
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (providers.isNotEmpty && social && !(link?.terminal ?? false)) ...[
            RaftAuthOrDivider(label: tr('or')),
            Column(
              key: const ValueKey('auth-social-buttons'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8, // space-y-2
              children: [
                for (final provider in providers)
                  RaftAuthSocialButton(
                    key: ValueKey('auth-social-${provider.id}'),
                    provider: provider.id,
                    label: raftFormat(context, 'Continue with {provider}', {
                      'provider': provider.label,
                    }),
                    onPressed: onProvider == null
                        ? null
                        : () => onProvider!(provider.id),
                  ),
              ],
            ),
            if (onCancelBrowser != null &&
                onCopyLink != null &&
                onOpenAgain != null) ...[
              const SizedBox(height: 12),
              RaftAuthBrowserHelp(
                onCopyLink: onCopyLink!,
                onOpenAgain: onOpenAgain!,
              ),
            ],
            if (onCancelBrowser != null) ...[
              const SizedBox(height: 8),
              RaftAuthTextLink(
                label: tr('Cancel Browser Sign-in'),
                onTap: onCancelBrowser,
                centered: true,
              ),
            ],
          ],
          if (link != null) RaftAuthAccountLinkActions(link: link),
          if (mode == RaftAuthMode.login) ...[
            if (link == null) ...[
              const SizedBox(height: 16), // mt-4
              RaftAuthPrompt(
                template: 'No account? <create>Create one</create>',
                tag: 'create',
                onTap: () => onMode(RaftAuthMode.register),
              ),
            ],
            const SizedBox(height: 24), // mt-6
            RaftAuthLegalNotice(onTerms: onTerms, onPrivacy: onPrivacy),
          ] else if (mode == RaftAuthMode.register) ...[
            const SizedBox(height: 16), // mt-4
            RaftAuthPrompt(
              template: 'Already have an account? <signin>Sign in</signin>',
              tag: 'signin',
              onTap: () => onMode(RaftAuthMode.login),
            ),
          ] else ...[
            const SizedBox(height: 16),
            RaftAuthTextLink(
              key: const Key('auth-back-to-sign-in'),
              label: tr('Back to sign in'),
              primary: !RaftTokens.of(context).textLinksUnderlined,
              sans: true,
              onTap: busy ? null : () => onMode(RaftAuthMode.login),
              centered: true,
            ),
          ],
        ],
      ),
    );
  }
}

class RaftAuthResultPage extends StatelessWidget {
  const RaftAuthResultPage({
    super.key,
    required this.title,
    this.description,
    this.descriptionSpan,
    required this.buttonLabel,
    this.buttonIcon,
    this.onButton,
    this.gapBeforeButton = 0,
    this.below = const [],
    this.overlayLink,
    this.buttonKey,
  });
  final String title;
  final String? description;
  final InlineSpan? descriptionSpan;
  final String buttonLabel;
  final RaftGlyph? buttonIcon;
  final VoidCallback? onButton;

  final double gapBeforeButton;
  final List<Widget> below;

  final Widget? overlayLink;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) => RaftAuthShell(
    overlayLink: overlayLink,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftAuthIntro(
          title: title,
          description: description,
          descriptionSpan: descriptionSpan,
        ),
        if (gapBeforeButton > 0) SizedBox(height: gapBeforeButton),
        RaftButton(
          key: buttonKey,
          label: buttonLabel,
          glyph: buttonIcon,
          variant: RaftControlVariant.accent,
          size: RaftButtonRecipeSize.lg,
          expand: true,
          onPressed: onButton,
        ),
        ...below,
      ],
    ),
  );
}

class RaftAuthVerifyPage extends StatelessWidget {
  const RaftAuthVerifyPage({
    super.key,
    required this.email,
    required this.resending,
    required this.verifying,
    required this.manualOpen,
    required this.tokenField,
    required this.canVerify,
    this.error,
    this.resent = false,
    this.onResend,
    this.onToggleManual,
    this.onVerify,
    this.onLogOut,
  });
  final String email;
  final bool resending, verifying, manualOpen, canVerify, resent;
  final Widget tokenField;
  final String? error;
  final VoidCallback? onResend, onToggleManual, onVerify, onLogOut;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    String tr(String s) => raftText(context, s);
    final muted14 = _mutedHeading(t);
    final mono14 = TextStyle(
      fontFamily: t.monoFont,
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w700,
      color: t.semantic.foreground,
    );
    return RaftAuthShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftAuthIntro(
            title: tr('Check your email'),
            children: [
              const SizedBox(height: 8),
              Text(
                tr('We sent a verification link to'),
                textAlign: TextAlign.center,
                style: muted14,
              ),
              const SizedBox(height: 4),
              Text(email, textAlign: TextAlign.center, style: mono14),
              const SizedBox(height: 8),
              Text(
                tr("Can't find it? Check your spam folder."),
                key: const Key('verify-check-spam'),
                textAlign: TextAlign.center,
                style: _mutedHeading(t, size: 13, line: 18),
              ),
            ],
          ),
          if (error case final error?) _paddedBanner(error),
          if (resent)
            _paddedBanner(
              tr('Verification email resent! Check your inbox.'),
              success: true,
            ),
          if (verifying)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                tr('Verifying...'),
                textAlign: TextAlign.center,
                style: muted14,
              ),
            ),
          RaftButton(
            key: const Key('verify-resend'),
            label: resending ? tr('Sending…') : tr('Resend verification email'),
            glyph: RaftGlyph.refreshCw,
            variant: RaftControlVariant.accent,
            size: RaftButtonRecipeSize.lg,
            expand: true,
            onPressed: resending ? null : onResend,
          ),
          const SizedBox(height: 12), // space-y-3
          _touchLine(
            context,
            SizedBox(
              height: 24,
              child: Center(
                child: RaftInteractive(
                  key: const Key('verify-manual-toggle'),
                  onPressed: onToggleManual,
                  semanticLabel: manualOpen ? tr('Cancel') : tr('Paste link'),
                  builder: (context, state) {
                    final active = state.hovered || state.pressed;
                    final color = active ? t.semantic.foreground : t.muted;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        if (!manualOpen)
                          RaftIcon(RaftGlyph.link, size: 14, color: t.muted),
                        RaftUnderlinedText(
                          manualOpen ? tr('Cancel') : tr('Paste link'),
                          style: _linkStyle(
                            t,
                            size: 13,
                            underlined: true,
                          ).copyWith(color: color),
                          underline: state.hovered || state.focusVisible,
                          underlineOffset: 3,
                          underlineThickness: 1.5,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          if (manualOpen) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8, // gap-2
              children: [
                Expanded(child: tokenField),
                RaftPrimaryAction(
                  child: RaftButton(
                    key: const Key('verify-submit'),
                    label: verifying ? '…' : tr('Verify'),
                    tone: RaftButtonRecipeVariant.success,
                    size: RaftButtonRecipeSize.sm,
                    onPressed: verifying || !canVerify ? null : onVerify,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          RaftButton(
            key: const Key('verify-logout'),
            label: tr('Sign out'),
            glyph: RaftGlyph.logOut,
            variant: RaftControlVariant.surface,
            size: RaftButtonRecipeSize.lg,
            expand: true,
            onPressed: onLogOut,
          ),
        ],
      ),
    );
  }
}

class RaftOnboardingHeading extends StatelessWidget {
  const RaftOnboardingHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.description,
  });
  final String eyebrow, title, description;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final display = MediaQuery.sizeOf(context).width >= 640;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: RaftTypography.mono(
            t,
            size: 12,
            line: 16,
            color: t.colors['foreground-hint'],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: t
              .scale(
                display ? RaftTypeScale.display : RaftTypeScale.title,
                color: t.colors['foreground'],
              )
              .copyWith(fontFamily: t.headingFont),
        ),
        const SizedBox(height: 12),
        Text(
          description,
          style: t.scale(RaftTypeScale.subhead, color: t.muted),
        ),
      ],
    );
  }
}

class RaftOnboardingShell extends StatelessWidget {
  const RaftOnboardingShell({
    super.key,
    required this.child,
    this.preview,
    this.narrowPadding,
  });
  final Widget child;
  final Widget? preview;

  final EdgeInsets? narrowPadding;

  static const breakpoint = 1024.0;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= breakpoint;
    if (preview == null || !wide) {
      return RaftAuthShell(
        padding: narrowPadding,
        formPanel: narrowPadding == null,
        child: child,
      );
    }
    final t = RaftTokens.of(context);
    final divider = BorderSide(color: t.colors['line-onboarding-panel']!);
    return _authCanvas(
      context,
      t,
      Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 2,
            child: Container(
              decoration: BoxDecoration(
                color: t.canvas,
                border: Border(right: divider),
              ),
              child: Stack(
                children: [
                  LayoutBuilder(
                    builder: (context, box) => RaftKeyboardScrollView(
                      padding: const EdgeInsets.all(40),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(0, box.maxHeight - 80),
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 448),
                            child: RaftCssPixelSnap(child: child),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!RaftAuthHeaderScope.externalOf(context))
                    const Positioned(
                      left: 40,
                      top: 32,
                      child: RaftBrandMark(RaftBrandMarkKind.logo, height: 20),
                    ),
                ],
              ),
            ),
          ),
          Expanded(flex: 3, child: RaftOnboardingDotPane(child: preview!)),
        ],
      ),
    );
  }
}

class RaftOnboardingPage extends StatelessWidget {
  const RaftOnboardingPage({
    super.key,
    required this.title,
    required this.children,
    this.banner,
    this.notice,
    this.footer,
    this.preview,
  });
  final String title;
  final String? banner, notice;
  final List<Widget> children;
  final Widget? footer;

  final Widget? preview;

  @override
  Widget build(BuildContext context) => RaftOnboardingShell(
    preview: preview,
    narrowPadding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        RaftAuthIntro(title: title),
        if (banner != null) RaftAuthBanner(text: banner!),
        if (notice != null) RaftAuthBanner(text: notice!, info: true),
        ...children,
        ?footer,
      ],
    ),
  );
}

class RaftAuthFormColumn extends StatelessWidget {
  const RaftAuthFormColumn({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: children,
  );
}

class RaftAuthNote extends StatelessWidget {
  const RaftAuthNote(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: _mutedHeading(RaftTokens.of(context)));
}

class RaftAuthHandleInput extends StatelessWidget {
  const RaftAuthHandleInput({
    super.key,
    this.fieldKey,
    this.controller,
    this.focusNode,
    this.hintText,
    this.onChanged,
  });
  final Key? fieldKey;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => RaftInputGroup(
    leading: const RaftInputGroupAddon.text('@'),
    variant: RaftInputGroupRecipeVariant.container,
    fieldKey: fieldKey,
    controller: controller,
    focusNode: focusNode,
    hintText: hintText,
    onChanged: onChanged,
  );
}

InlineSpan raftAuthSignedInAsSpan(BuildContext context, String email) =>
    TextSpan(
      children: [
        TextSpan(text: '${raftText(context, 'Signed in as')} '),
        TextSpan(
          text: email,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    );

InlineSpan raftAuthMonoStrongSpan(BuildContext context, String text) =>
    TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: RaftTokens.of(context).monoFont,
        fontWeight: FontWeight.w700,
        fontSize: 14,
      ),
    );
