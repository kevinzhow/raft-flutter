import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:raft_ui/raft_ui.dart';

abstract final class OAuthReturnPage {
  static const path = '/auth/done';

  static ({String html, String csp}) render({
    String? languageCode,
    String? error,
  }) {
    final zh = languageCode == 'zh', c = zh ? _zh : _en, r = reasonFor(error);
    final css = _css();
    final reasons = [
      for (final e in c.$6.entries)
        '<p class="reason" data-r="${e.key}">${_e(e.value)}</p>',
    ].join();
    final html =
        '<!doctype html><html lang="${zh ? 'zh-CN' : 'en'}"><head>'
        '<meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width,initial-scale=1">'
        '<meta name="color-scheme" content="light dark">'
        '<meta name="referrer" content="no-referrer">'
        '<title>Raft</title><link rel="icon" href="${_favicon()}">'
        '<style>$css</style></head>'
        '<body data-state="${r == null ? 'checking' : 'failed'}" '
        'data-reason="${r ?? 'generic'}"><main role="status" aria-live="polite">'
        '${_brand()}<section class="s-checking"><h1>${_e(c.$1)}</h1>'
        '<p class="wait"><span class="spin" aria-hidden="true"></span>'
        '${_e(c.$2)}</p></section>'
        '<section class="s-done"><h1>${_e(c.$1)}</h1>'
        '<div class="banner ok">${_ico('<path d="m9 12 2 2 4-4"/>')}'
        '<p>${_e(c.$3)}</p></div></section>'
        '<section class="s-failed"><h1>${_e(c.$4)}</h1>'
        '<div class="banner warn">${_ico('<path d="M12 8v4"/><path d="M12 16h.01"/>')}'
        '<div>$reasons</div></div><p class="next">${_e(c.$5)}</p></section>'
        '</main><script>$_js</script></body></html>';
    return (html: html, csp: _csp(css));
  }

  static String? reasonFor(String? error) => error == null || error.isEmpty
      ? null
      : switch (error) {
          'access_denied' || 'provider_cancelled' => 'cancelled',
          'expired' => 'expired',
          'request_not_pending' => 'used',
          'account_conflict' => 'conflict',
          'registration_disabled' => 'registration',
          'provider_exchange_failed' => 'provider',
          _ => 'generic',
        };

  static List<String> get reasonIds => List.unmodifiable(_en.$6.keys);

  static String _csp(String css) =>
      "default-src 'none'; script-src '${_h(_js)}'; style-src '${_h(css)}'; "
      "img-src data:; connect-src 'self'; "
      "base-uri 'none'; form-action 'none'; frame-ancestors 'none'";

  static String _h(String s) =>
      'sha256-${base64.encode(sha256.convert(utf8.encode(s)).bytes)}';
  static String _e(String s) => const HtmlEscape().convert(s);
  static String _ico(String d) =>
      '<svg viewBox="0 0 24 24" width="18" height="18" fill="none" '
      'stroke="currentColor" stroke-width="2" stroke-linecap="round" '
      'stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/>$d</svg>';

  static const _js =
      "(async()=>{const d=document.body.dataset,q=new URLSearchParams(location.search),"
      "h=new URLSearchParams(location.hash.slice(1)),"
      "data={state:h.get('state'),provider:q.get('provider'),mode:q.get('mode'),code:q.get('code'),error:q.get('error')};"
      "history.replaceState(null,'','/auth/done');"
      "const no=r=>{d.state='failed';d.reason=r;};"
      "try{const r=await fetch('/auth/callback',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(data)});"
      "if(r.status===403)no('mismatch');else if(!r.ok)no('generic');"
      "else if(!data.error){d.state='done';try{window.close()}catch(_){}}"
      "}catch(_){no('unreachable')}})();";

  static String _brand() {
    final s = RaftBrandMarkKind.icon.svg;
    final p = s.paths.map((e) => '<path d="${e.$2}"/>').join();
    return '<svg class="brand" viewBox="0 0 ${s.width.round()} ${s.height.round()}" '
        'fill="currentColor" aria-hidden="true">$p</svg>';
  }

  static String _favicon() {
    final p = RaftBrandMarkKind.icon.svg.paths
        .map((e) => "<path d='${e.$2}'/>")
        .join();
    return 'data:image/svg+xml,${Uri.encodeComponent("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 320 320'><rect width='320' height='320' rx='72' fill='#ffd441'/><g transform='translate(36.7 46) scale(.9)' fill='#191815'>$p</g></svg>")}';
  }

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0')}';

  static String _vars(bool dark) {
    final c = RaftTokens.theme(dark: dark).colors;
    String t(String k) => _hex(c[k]!);
    return '--canvas:${t('layer-canvas')};--ink:${t('foreground-strong')};'
        '--text:${t('foreground')};--muted:${t('foreground-muted')};'
        '--line:${t('line-muted')};--accent:${t('accent-strong')};'
        '--ok:${t('success')};';
  }

  static String _css() {
    final rr = _en.$6.keys
        .map((k) => 'body[data-reason=$k] .reason[data-r=$k]{display:block}')
        .join();
    return ':root{color-scheme:light dark;${_vars(false)}'
        '--warn-bg:oklch(.955 .035 50);--warn-fg:oklch(.476 .114 61.907);'
        '--ok-bg:oklch(.94 .035 153.079)}'
        '@media(prefers-color-scheme:dark){:root{${_vars(true)}'
        '--warn-bg:oklch(.5 .08 50/.18);--warn-fg:oklch(.82 .12 61.907);'
        '--ok-bg:oklch(.5 .12 153/.18)}}'
        '*{box-sizing:border-box}html,body{margin:0;min-height:100%}'
        'body{min-height:100vh;display:flex;align-items:flex-start;justify-content:center;'
        'padding:max(40px,22vh) 20px 40px;background:var(--canvas);color:var(--text);'
        'font:14px/1.5 ui-sans-serif,system-ui,-apple-system,"Segoe UI","Helvetica Neue",'
        '"PingFang SC","Hiragino Sans GB","Microsoft YaHei","Noto Sans CJK SC",sans-serif;'
        '-webkit-font-smoothing:antialiased}'
        'main{width:100%;max-width:448px;text-align:center}'
        '.brand{display:block;width:36px;height:auto;margin:0 auto 16px;color:var(--ink)}'
        'h1{margin:0;font-size:20px;line-height:28px;font-weight:700;color:var(--ink)}'
        'section{display:none}'
        'body[data-state=checking] .s-checking,body[data-state=done] .s-done,'
        'body[data-state=failed] .s-failed{display:block}'
        '.wait{display:flex;align-items:center;justify-content:center;gap:8px;'
        'margin:8px 0 0;color:var(--muted)}'
        '.spin{width:16px;height:16px;border-radius:50%;border:2px solid var(--line);'
        'border-top-color:var(--accent);animation:spin .8s linear infinite}'
        '@keyframes spin{to{transform:rotate(360deg)}}'
        '@media(prefers-reduced-motion:reduce){.spin{animation:none}}'
        '.banner{display:grid;grid-template-columns:auto minmax(0,1fr);align-items:center;'
        'gap:0 8px;margin:20px 0 0;padding:12px;border-radius:4px;text-align:left;'
        'font-size:13px;line-height:20px;letter-spacing:-.005em}'
        '.banner svg{flex:none}.banner p{margin:0}'
        '.banner.ok{background:var(--ok-bg);color:var(--text)}.banner.ok svg{color:var(--ok)}'
        '.banner.warn{background:var(--warn-bg);color:var(--warn-fg)}'
        '.next{margin:12px 0 0;color:var(--muted)}.reason{display:none}$rr';
  }
}

typedef _Copy = (String, String, String, String, String, Map<String, String>);

const _Copy _en = (
  'Returning to Raft',
  'Finishing sign-in…',
  'Sign-in is complete. You can close this browser page.',
  'Failed to finish sign-in',
  'Return to Raft and try again.',
  {
    'cancelled': 'Sign-in was cancelled, or access was denied.',
    'expired': 'This sign-in request has expired.',
    'used': 'This sign-in request was already used or is no longer valid.',
    'mismatch': "This sign-in link doesn't match the request Raft started.",
    'conflict': 'An account with this email already exists.',
    'registration': 'Registration is currently disabled.',
    'provider': "The sign-in provider couldn't confirm your account.",
    'unreachable': 'Raft could not be reached. It may have been closed.',
    'generic': 'Sign-in could not be completed.',
  },
);

const _Copy _zh = (
  '正在返回 Raft',
  '正在完成登录…',
  '登录已完成，你可以关闭此浏览器页面。',
  '完成登录失败',
  '请返回 Raft 重试。',
  {
    'cancelled': '登录已取消，或授权被拒绝。',
    'expired': '这个登录请求已过期。',
    'used': '这个登录请求已被使用或已失效。',
    'mismatch': '这个登录链接与 Raft 发起的请求不匹配。',
    'conflict': '该邮箱对应的账户已存在。',
    'registration': '当前已关闭注册。',
    'provider': '登录提供方无法确认你的账户。',
    'unreachable': '无法连接到 Raft，它可能已被关闭。',
    'generic': '无法完成登录。',
  },
);
