import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../platform/oauth_broker.dart';
import '../platform/local_network_access.dart';
import '../platform/app_services.dart';
import '../platform/content_links.dart';
import '../platform/system_bars.dart';

import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/password_disconnect_preview.dart';
import '../data/second_factor_last_method.dart';
import '../data/server_error_code.dart';
import '../data/source_time_formatter.dart';
import '../data/user_error.dart';
import 'account_security_recovery.dart';
import 'auth_account_link.dart';
import 'auth_provider_count.dart';
import 'auth_reset_disconnect_notice.dart';
import 'management_support.dart';
import 'social_sign_in_failure.dart';

// The server issues 32 random bytes as hex. Do not preview partial typing.
final _completeResetCode = RegExp(r'^[0-9a-f]{64}$', caseSensitive: false);

bool isValidAuthEmail(String value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim());
String? authEmailError(String value) =>
    isValidAuthEmail(value) ? null : 'Invalid email format';
String? authOriginError(String value) {
  final uri = Uri.tryParse(value.trim());
  return uri != null &&
          ['http', 'https'].contains(uri.scheme) &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty &&
          (uri.path.isEmpty || uri.path == '/') &&
          uri.query.isEmpty &&
          uri.fragment.isEmpty
      ? null
      : 'Enter the server origin, such as https://raft.example.com.';
}

/// Web `authServerErrorMessage(err, fallback)`: bad credentials get the
/// localized sentence, otherwise the server's own text, else [fallback].
String authFailureText(Object error, String fallback, {String? where}) =>
    serverErrorIs(error, 'Invalid email or password')
    ? 'Incorrect email or password.'
    // Native only (no Web counterpart): the Android local-network permission
    // the person has to grant is actionable, so it is shown as is.
    : serverErrorIs(error, localNetworkPermissionError)
    ? localNetworkPermissionError
    : userErrorText(
        error,
        fallback: fallback,
        codeText: {
          'AUTH_INVALID_CREDENTIALS': 'Incorrect email or password.',
          // Server v1.24 legacy_mobile_oauth_upgrade_required_v0: the native
          // social sign-in / old sign-up answers 426 with this sentence
          // (services/legacyMobileOAuthUpgrade.ts). Shown in the app's own
          // language even though the request sent no Accept-Language.
          'APP_UPDATE_REQUIRED': where == 'auth register'
              ? appUpdateRequiredRegisterText
              : appUpdateRequiredText,
        },
        where: where,
      );

/// Server v1.24 `APP_UPDATE_REQUIRED_MESSAGES.en` / `REGISTER_UPDATE_REQUIRED_MESSAGES.en`.
const appUpdateRequiredText =
    'This version of Raft is no longer supported. Download the latest version at app.raft.build/download, then sign in.';
const appUpdateRequiredRegisterText =
    'Please refresh the page, or download the latest Raft at app.raft.build/download, to sign up.';

String authLinkToken(String value, {String parameter = 'token'}) {
  final uri = Uri.tryParse(value);
  return uri != null && uri.hasScheme
      ? (uri.queryParameters[parameter] ?? '')
      : value;
}

class AuthView extends StatefulWidget {
  const AuthView({
    super.key,
    required this.origin,
    required this.onLogin,
    required this.onRegister,
    this.bootError,
    this.purpose,
    this.onOAuth,
    this.anonymousClientFactory,
    this.oauthBrokerFactory,
    this.initialMode = 'login',
    this.resetToken,
    this.authenticate,
  });
  final Future<void> Function(String, String, String, bool)? onOAuth;

  /// Runs a sign-in step on the app's session client. With it the browser
  /// sign-in completes through it (so [onOAuth] is not needed), and the
  /// "sign in and connect" continuation can add its handle to the request.
  final AuthAuthenticate? authenticate;

  /// First mode shown: 'login', 'register', 'forgot' or 'reset' (a reset or
  /// verification link opens straight into its page, like the Web query
  /// params).
  final String initialMode;

  /// Token of a password-reset link that opened the app (`?reset=`); the
  /// reset page then asks only for the new password, like Web. Without it the
  /// page also asks for the link or code (native clients have no URL).
  final String? resetToken;
  final RaftClient Function(String)? anonymousClientFactory;

  /// The browser sign-in broker (tests inject a fake launcher).
  final NativeOAuthBroker Function()? oauthBrokerFactory;
  final String origin;
  final String? bootError, purpose;
  final Future<void> Function(String, String, String) onLogin;
  final Future<void> Function(String, String, String, bool) onRegister;
  @override
  State<AuthView> createState() => _AuthState();
}

class _AuthState extends State<AuthView> {
  LocalNetworkAccess get networkAccess =>
      AppServicesScope.maybeReadOf(context)?.localNetwork ??
      const LocalNetworkAccess();

  late final base = TextEditingController(text: widget.origin);
  final email = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController(),
      token = TextEditingController();
  bool busy = false, visible = false, accepted = false;
  bool forgotSent = false, resetDone = false;
  String sentEmail = '';
  // ignore: raft_lints/avoid_imperative_notice_state -- Each clears when its field is edited, on submit revalidation and on mode switch.
  String? emailError, passwordError, confirmError, tokenError;
  List<Map<String, dynamic>> providers = [];

  /// `/auth/providers` is on its way: the page keeps the buttons' space.
  bool providersLoading = false;
  NativeOAuthBroker? broker;

  /// The pending "sign in and connect" this page continues, and why its last
  /// attempt failed (a server `code`). Kept across the forgot-password page.
  PendingAccountLink? link;

  /// The sign-in code waits for an explicit acceptance of the terms.
  SocialLegalStep? legal;
  bool legalChecked = false;

  /// The terms the server named when an email sign-up was refused with
  /// `TERMS_CHANGED` (this build predates them): the next explicit
  /// acceptance names these, like the social legal step.
  LegalVersions? registerLegal;
  // ignore: raft_lints/avoid_imperative_notice_state -- Clears on submit, social sign-in start, cancel, restart and when a new link starts.
  String? linkFailure;
  Timer? providerDebounce;
  int providerRequest = 0;

  /// Web SecondFactorSignInStep: the first step passed and the server asks
  /// for the second (password or social sign-in). Memory only, like Web.
  SecondFactorRequired? secondFactor;
  RaftSecondFactorCodeMethod? secondFactorMethod;
  final secondFactorCode = TextEditingController();
  Timer? secondFactorExpiry;
  // ignore: raft_lints/avoid_imperative_notice_state -- Each clears when the code is edited, on submit, on a method switch and when the step starts or ends.
  String? secondFactorFieldError, secondFactorBanner, secondFactorEnded;

  /// "Can't use any of these?" and Finish reset take the second step's page.
  SecondFactorRecoveryView? recoveryView;

  @override
  void initState() {
    super.initState();
    loadProviders();
  }

  bool get hasOAuth => widget.onOAuth != null || widget.authenticate != null;

  Future<void> loadProviders({bool requestPermission = false}) async {
    final request = ++providerRequest;
    if (!hasOAuth || authOriginError(base.text) != null) {
      if (mounted) {
        setState(() {
          providers = [];
          providersLoading = false;
        });
      }
      return;
    }
    providersLoading = true;
    final client =
        widget.anonymousClientFactory?.call(base.text.trim()) ??
        RaftClient(
          origin: base.text.trim(),
          sessionStore: MemorySessionStore(),
        );
    try {
      await networkAccess.ensure(client.origin, request: requestPermission);
      if (!mounted || request != providerRequest) return;
      final data = await client.request(
        'GET',
        '/auth/providers',
        query: {'platform': 'mobile'},
        authorized: false,
      );
      if (mounted && request == providerRequest) {
        setState(() {
          providers = managementRows(data['providers'])
              .where((p) => p['enabled'] == true)
              .toList();
          providersLoading = false;
          rememberAuthProviders(base.text.trim(), providers.length);
        });
      }
    } catch (e) {
      if (mounted && request == providerRequest) {
        setState(() {
          providers = [];
          providersLoading = false;
          if (requestPermission && e is RaftApiException) {
            error = authFailureText(
              e,
              'Sign-in failed',
              where: 'auth providers',
            );
          }
        });
      }
    } finally {
      await client.dispose();
    }
  }

  Future<void> social(String provider) async {
    if (busy || !hasOAuth || authOriginError(base.text) != null) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
      notice = null;
      linkFailure = null;
      legal = null;
      legalChecked = false;
    });
    final client =
        widget.anonymousClientFactory?.call(base.text.trim()) ??
        RaftClient(
          origin: base.text.trim(),
          sessionStore: MemorySessionStore(),
        );
    final active =
        widget.oauthBrokerFactory?.call() ??
        NativeOAuthBroker(locale: Localizations.maybeLocaleOf(context));
    broker = active;
    void helpChanged() {
      if (mounted) setState(() {});
    }

    active.helpUrl.addListener(helpChanged);
    OAuthHandoff? handoff;
    try {
      await networkAccess.ensure(base.text.trim(), request: true);
      if (!mounted) return;
      handoff = await active.begin(client, provider);
      if (mounted) await exchange(handoff, provider);
    } catch (e) {
      // A sign-in the person cancelled reports nothing.
      if (mounted && !active.cancelled) {
        setState(() => socialFailed(e, handoff, provider));
      }
    } finally {
      active.helpUrl.removeListener(helpChanged);
      await active.cancel();
      await client.dispose();
      broker = null;
      if (mounted) setState(() => busy = false);
    }
  }

  /// The browser's one-time code, exchanged for a session. [accepting] adds
  /// the explicit acceptance of the terms the server asked for.
  Future<void> exchange(
    OAuthHandoff handoff,
    String provider, {
    LegalVersions? accepting,
  }) {
    final pending = link?.continuation, run = widget.authenticate;
    return run != null
        ? run(
            base.text.trim(),
            (c) => c.completeMobileOAuth(
              handoff.code,
              handoff.verifier,
              acceptTerms: accepting != null,
              legal: accepting ?? LegalVersions.current,
              link: pending,
            ),
          )
        : widget.onOAuth!(
            base.text.trim(),
            handoff.code,
            handoff.verifier,
            accepting != null,
          );
  }

  /// Web SocialAuthCallbackPage: the account-link page, the legal-acceptance
  /// step, or `finishFailed` unless the server sent text.
  void socialFailed(Object e, OAuthHandoff? handoff, String provider) {
    final conflict = PendingAccountLink.fromError(e);
    legal = null;
    if (e is SecondFactorRequired) {
      startSecondFactor(e);
    } else if (conflict != null) {
      startLink(conflict);
    } else if (handoff != null && isLegalAcceptanceRejection(e)) {
      legal = SocialLegalStep(
        handoff,
        provider,
        changed: (e as RaftApiException).message == 'TERMS_CHANGED',
        versions: LegalVersions.fromError(e),
      );
    } else if (link != null && isAccountLinkFailure(e)) {
      linkFailure = serverErrorCode(e);
    } else {
      error =
          socialSignInFailureText(context, e, socialProviderLabel(provider)) ??
          authFailureText(
            e,
            'Failed to finish sign-in',
            where: 'social sign-in',
          );
    }
  }

  /// "Continue" on the legal-acceptance step: the same code, now accepted.
  Future<void> continueLegal() async {
    final step = legal;
    if (step == null || busy || !legalChecked) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await exchange(
        step.handoff,
        step.provider,
        accepting: step.versions ?? LegalVersions.current,
      );
    } catch (e) {
      if (mounted) setState(() => socialFailed(e, step.handoff, step.provider));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Web `startSecondFactorSignIn` + SecondFactorSignInStep: start with the
  /// method this device used last (Web `initialMethod`), else the first
  /// usable one; at the challenge's end the page says it expired (no
  /// countdown).
  void startSecondFactor(SecondFactorRequired pending) {
    final usable = usableSecondFactorMethods(pending.challenge.methods);
    secondFactorExpiry?.cancel();
    secondFactor = pending;
    final first = initialSecondFactorMethod(usable.methods);
    secondFactorMethod = first == null ? null : _codeMethod(first);
    secondFactorCode.clear();
    secondFactorFieldError = secondFactorBanner = secondFactorEnded = null;
    recoveryView = null;
    error = null;
    final remaining = pending.challenge.expiresAt.difference(DateTime.now());
    secondFactorExpiry = Timer(
      remaining.isNegative ? Duration.zero : remaining,
      () {
        if (!mounted || !identical(secondFactor, pending)) return;
        setState(
          () =>
              secondFactorEnded ??= 'This sign-in has expired. Sign in again.',
        );
      },
    );
  }

  static RaftSecondFactorCodeMethod _codeMethod(SecondFactorMethod method) =>
      method == SecondFactorMethod.backupCode
      ? RaftSecondFactorCodeMethod.backupCode
      : RaftSecondFactorCodeMethod.totp;

  /// "Back to sign in": drop this sign-in (Web `clearSecondFactorSignIn`).
  void endSecondFactor() {
    secondFactorExpiry?.cancel();
    secondFactorExpiry = null;
    secondFactor = null;
    secondFactorMethod = null;
    secondFactorCode.clear();
    secondFactorFieldError = secondFactorBanner = secondFactorEnded = null;
    recoveryView = null;
  }

  void switchSecondFactor(RaftSecondFactorCodeMethod next) {
    if (busy) return;
    setState(() {
      secondFactorMethod = next;
      secondFactorCode.clear();
      secondFactorFieldError = null;
      secondFactorBanner = null;
    });
  }

  /// Web SecondFactorSignInStep `submit` -> POST /auth/second-factor/verify;
  /// its answer signs in exactly as the first step would have.
  Future<void> verifySecondFactor() async {
    final pending = secondFactor, method = secondFactorMethod;
    final run = widget.authenticate;
    final entered = normalizeSecondFactorCode(secondFactorCode.text);
    if (pending == null ||
        method == null ||
        entered.isEmpty ||
        busy ||
        secondFactorEnded != null) {
      return;
    }
    setState(() {
      busy = true;
      secondFactorBanner = null;
      secondFactorFieldError = null;
    });
    try {
      if (run == null) throw const RaftApiException('Sign-in failed');
      final totp = method == RaftSecondFactorCodeMethod.totp;
      await run(base.text.trim(), (c) async {
        await c.verifySecondFactor(
          pending,
          code: totp ? entered : null,
          backupCode: totp ? null : entered,
        );
        // Web: remembered once the answer passed, before signing in.
        rememberSecondFactorMethod(
          totp ? SecondFactorMethod.totp : SecondFactorMethod.backupCode,
        );
      });
      if (mounted && identical(secondFactor, pending)) {
        setState(endSecondFactor);
      }
    } catch (e) {
      if (mounted && identical(secondFactor, pending)) {
        setState(() => secondFactorFailed(e, method));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Web `useCodeFailure`: a wrong or used code under the field; an expired
  /// challenge, too many tries or a lock end this sign-in; anything else in
  /// the banner. A pending account link that failed returns to its page.
  void secondFactorFailed(Object e, RaftSecondFactorCodeMethod method) {
    if (link != null && isAccountLinkFailure(e)) {
      endSecondFactor();
      linkFailure = serverErrorCode(e);
      return;
    }
    final failure = SecondFactorFailure.of(e);
    final backup = method == RaftSecondFactorCodeMethod.backupCode;
    switch (failure.code) {
      case 'second_factor_code_invalid':
        secondFactorFieldError = backup
            ? "That backup code didn't work. Check it and try again."
            : "That code didn't work. Check your authenticator app and try again.";
      case 'backup_code_used':
        secondFactorFieldError = 'That backup code was already used. Each code works once, so try another one.';
      case 'challenge_expired':
        secondFactorEnded = 'This sign-in has expired. Sign in again.';
      case 'challenge_attempts_exhausted':
        secondFactorEnded =
            'Too many wrong codes for this sign-in. Sign in again.';
      case 'second_factor_locked':
        secondFactorEnded = raftFormat(
          context,
          "Too many wrong tries. The second step is paused until {time}, and we've emailed you.",
          {
            'time': failure.lockedUntil == null
                ? ''
                : _clock(failure.lockedUntil!),
          },
        );
      case 'second_factor_unavailable':
        secondFactorBanner =
            "Two-step verification isn't available right now. Try again later.";
      default:
        secondFactorBanner = 'Sign-in failed';
    }
  }

  /// Web `formatClock` before sign-in: no account preference yet, so the
  /// locale and the system's 12/24-hour setting decide.
  String _clock(DateTime value) => SourceTimeFormatter(
    locale: Localizations.localeOf(context).toLanguageTag(),
    systemTimeFormat: MediaQuery.alwaysUse24HourFormatOf(context)
        ? SourceTimeFormat.twentyFourHour
        : null,
  ).clock(value);

  /// The server asked to sign in to the account that owns this email: the
  /// page becomes "Connect to your existing account" (Web `accountLink`).
  void startLink(PendingAccountLink pending) {
    link = pending;
    linkFailure = null;
    error = null;
    mode = 'login';
    accepted = false;
    email.text = pending.email;
    password.clear();
    emailError = passwordError = null;
  }

  /// "Don't connect {provider}" / "Back to sign in": drop the pending link on
  /// the server, then show the ordinary sign-in page.
  Future<void> cancelLink() async {
    final pending = link;
    if (pending == null || busy) return;
    setState(() {
      busy = true;
      error = null;
      linkFailure = null;
    });
    try {
      await anonymous('/auth/pending-link/cancel', {
        'pendingLinkToken': pending.token,
      });
      if (mounted) setState(() => link = null);
    } catch (_) {
      if (mounted) setState(() => error = 'Sign-in failed');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// An expired link only continues by starting the provider again.
  void restartLink() {
    final pending = link;
    if (pending == null || busy) return;
    setState(() {
      link = null;
      linkFailure = null;
    });
    unawaited(social(pending.provider));
  }

  late String mode = widget.initialMode;
  // ignore: raft_lints/avoid_imperative_notice_state -- error clears on submit, social sign-in start, mode switch and server edit; notice is never raised (always null).
  String? error, notice;
  @override
  void dispose() {
    providerDebounce?.cancel();
    secondFactorExpiry?.cancel();
    secondFactorCode.dispose();
    unawaited(broker?.cancel() ?? Future<void>.value());
    base.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    token.dispose();
    super.dispose();
  }

  String get resetCode {
    if (widget.resetToken case final code?) return code;
    final input = token.text.trim();
    final uri = Uri.tryParse(input);
    if (uri == null || !uri.hasScheme) return input;
    final origin = base.text.trim();
    if (authOriginError(origin) != null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.origin != Uri.parse(origin).origin &&
            uri.origin != ContentLinks.originFor(origin).origin)) {
      return '';
    }
    return uri.queryParameters['reset'] ?? uri.queryParameters['token'] ?? '';
  }

  Widget? resetDisconnectNotice() {
    if (mode != 'reset') return null;
    final code = resetCode;
    final origin = base.text.trim();
    if (authOriginError(origin) != null ||
        code.isEmpty ||
        (widget.resetToken == null && !_completeResetCode.hasMatch(code))) {
      return null;
    }
    return AuthResetDisconnectNotice(
      scope: (origin: origin, token: code),
      load: () async => parseResetDisconnectPreview(
        await anonymous('/auth/reset-password/disconnect-preview', {
          'token': code,
        }, requestPermission: false),
      ),
    );
  }

  Future<dynamic> anonymous(
    String path,
    Map<String, dynamic> data, {
    bool requestPermission = true,
  }) async {
    final origin = base.text.trim();
    final client =
        widget.anonymousClientFactory?.call(origin) ??
        RaftClient(origin: origin, sessionStore: MemorySessionStore());
    try {
      await networkAccess.ensure(origin, request: requestPermission);
      if (!mounted) return null;
      return await client.request('POST', path, data: data, authorized: false);
    } finally {
      await client.dispose();
    }
  }

  /// Web validation order (LoginPage / RegisterPage / ResetPasswordPage): the
  /// first failing field shows its message under the control and nothing is
  /// sent.
  bool validate() {
    String? email, pass, conf, tok;
    if (mode != 'reset' && !isValidAuthEmail(this.email.text)) {
      email = 'Invalid email format';
    } else if (mode == 'reset' && resetCode.isEmpty) {
      tok = 'Enter a password reset link or code.';
    } else if (mode == 'login' && password.text.isEmpty) {
      pass = 'Password is required';
    } else if ((mode == 'register' || mode == 'reset') &&
        password.text.length < 8) {
      pass = 'Password must be at least 8 characters';
    } else if (mode == 'reset' && password.text != confirm.text) {
      conf = 'Passwords do not match';
    }
    setState(() {
      emailError = email;
      passwordError = pass;
      confirmError = conf;
      tokenError = tok;
    });
    return email == null && pass == null && conf == null && tok == null;
  }

  Future<void> submit() async {
    if (busy) return;
    setState(() {
      error = null;
      notice = null;
      linkFailure = null;
    });
    if (!validate()) return;
    if (mode == 'register' && !accepted) {
      setState(
        () => error = 'You must agree to the Terms of Service and acknowledge the Privacy Policy to create an account.',
      );
      return;
    }
    setState(() => busy = true);
    try {
      switch (mode) {
        case 'login':
          final pending = link?.continuation;
          final run = widget.authenticate;
          if (pending != null && run != null) {
            await run(
              base.text.trim(),
              (c) => c.login(email.text.trim(), password.text, link: pending),
            );
          } else {
            await widget.onLogin(
              base.text.trim(),
              email.text.trim(),
              password.text,
            );
          }
        case 'register':
          final versions = registerLegal, run = widget.authenticate;
          if (versions != null && run != null) {
            await run(
              base.text.trim(),
              (c) => c.register(
                email.text.trim(),
                password.text,
                acceptTerms: accepted,
                legal: versions,
              ),
            );
          } else {
            await widget.onRegister(
              base.text.trim(),
              email.text.trim(),
              password.text,
              accepted,
            );
          }
        case 'forgot':
          await anonymous('/auth/forgot-password', {
            'email': email.text.trim(),
          });
          if (mounted) {
            setState(() {
              forgotSent = true;
              sentEmail = email.text.trim();
            });
          }
        case 'reset':
          final code = resetCode;
          await anonymous('/auth/reset-password', {
            'token': code,
            'password': password.text,
          });
          if (mounted) setState(() => resetDone = true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          if (mode == 'login' && e is SecondFactorRequired) {
            startSecondFactor(e);
          } else if (mode == 'register' &&
              isLegalAcceptanceRejection(e) &&
              LegalVersions.fromError(e) != null) {
            // Review the changed terms and agree again before retrying.
            registerLegal = LegalVersions.fromError(e);
            accepted = false;
            error = 'The Terms of Service or Privacy Policy changed. Review and continue.';
          } else if (mode == 'login' &&
              link != null &&
              isAccountLinkFailure(e)) {
            linkFailure = serverErrorCode(e);
          } else {
            error = authFailureText(e, switch (mode) {
              'register' => 'Registration failed',
              'forgot' => 'Failed to send reset email',
              'reset' => 'Password reset failed. The link may be expired.',
              _ => 'Sign-in failed',
            }, where: 'auth $mode');
          }
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void switchMode(String next) {
    if (busy) return;
    TextInput.finishAutofillContext(shouldSave: false);
    setState(() {
      mode = next;
      error = null;
      notice = null;
      emailError = passwordError = confirmError = tokenError = null;
      forgotSent = false;
      resetDone = false;
      password.clear();
      confirm.clear();
      token.clear();
      accepted = false;
    });
  }

  RaftAuthMode get authMode => switch (mode) {
    'register' => RaftAuthMode.register,
    'forgot' => RaftAuthMode.forgot,
    'reset' => RaftAuthMode.reset,
    _ => RaftAuthMode.login,
  };

  /// Platform exception (native client only): the Web page is served by its
  /// own origin, a native client must be told which server to use. The origin
  /// is edited from the brand bar instead of adding a form row, so the Web
  /// card keeps its exact layout.
  Future<void> editServer() async {
    if (busy) return;
    String? next;
    // ds-allow: native-only server origin editor (no Web counterpart); opens the shared RaftFormDialog.
    await showRaftForm<void>(
      context,
      builder: (context) => RaftFormDialog(
        title: raftText(context, 'Server URL'),
        fields: [
          RaftFormField(
            'origin',
            'Server URL',
            initial: base.text.trim(),
            required: true,
            validator: authOriginError,
          ),
        ],
        onSubmit: (values) async => next = values['origin'],
      ),
    );
    if (!mounted || next == null) return;
    setState(() {
      base.text = next!;
      providers = [];
      error = null;
    });
    providerRequest++;
    providerDebounce?.cancel();
    await loadProviders(requestPermission: true);
  }

  /// Web `<form onSubmit>` on LoginPage, RegisterPage, ForgotPasswordPage
  /// and ResetPasswordPage: Enter in any field submits, unless the submit
  /// button is disabled (RegisterPage before the terms are accepted).
  void submitFromField(String _) {
    if (busy || (mode == 'register' && !accepted)) return;
    unawaited(submitChecked());
  }

  Future<void> submitChecked() async {
    final originError = authOriginError(base.text);
    if (originError != null) {
      setState(() => error = originError);
      return;
    }
    await submit();
  }

  Widget secondFactorPage(BuildContext context, SecondFactorRequired pending) {
    String tr(String s) => raftText(context, s);
    final usable = usableSecondFactorMethods(pending.challenge.methods);
    final view = recoveryView;
    if (view != null &&
        (view == SecondFactorRecoveryView.lost || secondFactorEnded == null)) {
      final backup =
          secondFactorEnded == null &&
          usable.methods.contains(SecondFactorMethod.backupCode);
      return SecondFactorRecoveryScreen(
        key: ValueKey('recovery-${view.name}'),
        view: view,
        pending: pending,
        request: (email) =>
            anonymous('/auth/second-factor/recovery', {'email': email}),
        finish: () async {
          final run = widget.authenticate;
          if (run == null) throw const RaftApiException('Sign-in failed');
          await run(
            base.text.trim(),
            (c) => c.verifySecondFactor(pending, recovery: true),
          );
          if (mounted && identical(secondFactor, pending)) {
            setState(endSecondFactor);
          }
        },
        onBack: () => setState(() => recoveryView = null),
        onBackToSignIn: () => setState(endSecondFactor),
        onExpired: () => setState(() {
          secondFactorEnded = 'This sign-in has expired. Sign in again.';
          recoveryView = null;
        }),
        onUseBackupCode: backup
            ? () => setState(() {
                recoveryView = null;
                secondFactorMethod = RaftSecondFactorCodeMethod.backupCode;
                secondFactorCode.clear();
                secondFactorFieldError = secondFactorBanner = null;
              })
            : null,
      );
    }
    final method = secondFactorMethod;
    final totp = method == RaftSecondFactorCodeMethod.totp;
    return RaftAuthSecondFactorPage(
      maskedEmail: pending.challenge.maskedEmail,
      expiresAt: _clock(pending.challenge.expiresAt),
      method: method,
      ended: secondFactorEnded == null ? null : tr(secondFactorEnded!),
      passkeyUnsupported: usable.passkeyUnsupported,
      banner: secondFactorBanner == null ? null : tr(secondFactorBanner!),
      fieldError: secondFactorFieldError == null
          ? null
          : tr(secondFactorFieldError!),
      busy: busy,
      canVerify: normalizeSecondFactorCode(secondFactorCode.text).isNotEmpty,
      onVerify: verifySecondFactor,
      recoveryReady: pending.challenge.recoveryReady,
      onFinishRecovery: () =>
          setState(() => recoveryView = SecondFactorRecoveryView.finish),
      onCantVerify: () =>
          setState(() => recoveryView = SecondFactorRecoveryView.lost),
      onBack: () {
        if (busy) return;
        setState(endSecondFactor);
      },
      codeField: method == null
          ? null
          : RaftTextInput(
              key: ValueKey('second-factor-code-${method.name}'),
              controller: secondFactorCode,
              autofocus: true,
              mono: true,
              enabled: !busy,
              invalid: secondFactorFieldError != null,
              keyboardType: totp ? TextInputType.number : TextInputType.text,
              autofillHints: totp ? const [AutofillHints.oneTimeCode] : null,
              hintText: totp ? '123456' : 'xxxxx-xxxxx',
              semanticLabel: tr(totp ? 'Authenticator code' : 'Backup code'),
              onChanged: (_) => setState(() => secondFactorFieldError = null),
              onSubmitted: (_) => verifySecondFactor(),
            ),
      switches: [
        for (final other in usable.methods)
          if (_codeMethod(other) != method)
            RaftSecondFactorSwitch(
              _codeMethod(other),
              () => switchSecondFactor(_codeMethod(other)),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    String tr(String s) => raftText(context, s);
    final pendingSecondFactor = secondFactor;
    if (pendingSecondFactor != null) {
      final t = RaftTokens.of(context);
      final page = secondFactorPage(context, pendingSecondFactor);
      return LayoutBuilder(
        builder: (context, box) => box.hasBoundedHeight
            ? RaftSystemBarSurface(statusBarFallback: t.canvas, child: page)
            : page,
      );
    }
    final step = legal;
    if (step != null) {
      return RaftAuthLegalPage(
        providerLabel: socialProviderLabel(step.provider),
        accepted: legalChecked,
        busy: busy,
        changed: step.changed,
        error: error == null ? null : tr(error!),
        onAccepted: (v) => setState(() => legalChecked = v),
        onContinue: continueLegal,
        onBack: () => setState(() {
          legal = null;
          legalChecked = false;
        }),
        onTerms: () => managementLaunch('https://raft.build/terms'),
        onPrivacy: () => managementLaunch('https://raft.build/privacy'),
      );
    }
    if (mode == 'forgot' && forgotSent) {
      // ForgotPasswordPage `sent`: "Check your email" + Back to Sign In.
      return RaftAuthResultPage(
        title: tr('Check your email'),
        descriptionSpan: _sentSpan(context),
        // AuthBrandIntro `mb-5` and the `<div className="mb-6" />` that follows
        // collapse to 24px: 4px on top of the intro's own 20.
        gapBeforeButton: 4,
        buttonLabel: tr('Back to sign in'),
        buttonIcon: RaftGlyph.arrowLeft,
        onButton: () => switchMode('login'),
        // Native only: Web opens the reset link in the browser; a native
        // client takes the link or code here. Pinned over the page bottom so
        // the Web composition keeps its geometry.
        overlayLink: RaftAuthTextLink(
          label: tr('I Have a Reset Link'),
          onTap: () => switchMode('reset'),
        ),
      );
    }
    if (mode == 'reset' && resetDone) {
      return RaftAuthResultPage(
        title: tr('Password reset'),
        description: tr('Your password has been updated. You can now sign in.'),
        buttonLabel: tr('Back to sign in'),
        buttonIcon: RaftGlyph.arrowLeft,
        onButton: () => switchMode('login'),
      );
    }
    final t = RaftTokens.of(context);
    final pending = link;
    final failure = pending == null || linkFailure == null
        ? null
        : accountLinkFailureText(context, linkFailure, pending);
    Widget bars(Widget page) =>
        RaftSystemBarSurface(statusBarFallback: t.canvas, child: page);
    final page = AutofillGroup(
      key: ValueKey(mode),
      onDisposeAction: mode == 'login'
          ? AutofillContextAction.commit
          : AutofillContextAction.cancel,
      child: RaftAuthPage(
        mode: authMode,
        busy: busy,
        server: Uri.tryParse(base.text.trim())?.authority ?? base.text.trim(),
        onServer: busy ? null : editServer,
        banner: failure ?? (error == null ? widget.bootError : tr(error!)),
        accountLink: pending == null || mode != 'login'
            ? null
            : RaftAuthAccountLink(
                providerLabel: socialProviderLabel(pending.provider),
                passwordSignIn: pending.passwordSignIn,
                expired: linkFailure == 'pending_link_expired',
                conflict: linkFailure == 'provider_conflict',
                onCancel: busy ? null : cancelLink,
                onRestart: busy ? null : restartLink,
              ),
        notice: notice ?? (widget.purpose == null ? null : tr(widget.purpose!)),
        resetDisconnectNotice: resetDisconnectNotice(),
        emailError: emailError == null ? null : tr(emailError!),
        tokenError: tokenError == null ? null : tr(tokenError!),
        passwordError: passwordError == null ? null : tr(passwordError!),
        confirmError: confirmError == null ? null : tr(confirmError!),
        emailField: mode == 'reset'
            ? null
            : RaftTextInput(
                key: const Key('login-email'),
                controller: email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: mode == 'login'
                    ? const [AutofillHints.username]
                    : null,
                invalid: emailError != null,
                semanticLabel: tr('Email'),
                onChanged: (_) {
                  if (emailError != null) setState(() => emailError = null);
                },
                onSubmitted: submitFromField,
              ),
        tokenField: mode != 'reset' || widget.resetToken != null
            ? null
            : RaftTextInput(
                key: const Key('reset-token'),
                controller: token,
                obscureText: true,
                invalid: tokenError != null,
                semanticLabel: tr('Password reset link or code'),
                onChanged: (_) => setState(() => tokenError = null),
                onSubmitted: submitFromField,
              ),
        passwordField: mode == 'forgot'
            ? null
            : RaftTextInput(
                key: Key(mode == 'reset' ? 'reset-password' : 'login-password'),
                controller: password,
                autofocus: pending != null,
                // Web: plain Input type=password, no visibility toggle
                // (LoginPage.tsx, RegisterPage.tsx).
                obscureText: true,
                autofillHints: mode == 'login'
                    ? const [AutofillHints.password]
                    : null,
                invalid: passwordError != null,
                semanticLabel: tr(
                  mode == 'reset' ? 'New password' : 'Password',
                ),
                hintText: mode == 'login' ? null : tr('Min 8 characters'),
                onChanged: (_) {
                  if (passwordError != null) {
                    setState(() => passwordError = null);
                  }
                },
                onSubmitted: submitFromField,
              ),
        confirmField: mode != 'reset'
            ? null
            : RaftTextInput(
                key: const Key('reset-confirm'),
                controller: confirm,
                obscureText: true,
                invalid: confirmError != null,
                semanticLabel: tr('Confirm password'),
                onChanged: (_) {
                  if (confirmError != null) {
                    setState(() => confirmError = null);
                  }
                },
                onSubmitted: submitFromField,
              ),
        accepted: accepted,
        onAccepted: (v) => setState(() => accepted = v),
        submitKey: const Key('login-submit'),
        // RegisterPage: disabled={loading || !acceptedLegal}.
        onSubmit: busy || (mode == 'register' && !accepted)
            ? null
            : submitChecked,
        providers: [
          for (final p in providers)
            if (pending == null || pending.providers.contains(p['id']))
              RaftAuthProviderEntry('${p['id']}', '${p['label']}'),
        ],
        reservedProviders: providersLoading
            ? expectedAuthProviders(base.text.trim())
            : 0,
        onProvider: (id) => social(id),
        onCancelBrowser: broker == null ? null : () => broker!.cancel(),
        // "Browser didn't open?": the launcher failed or nothing came back
        // after a few seconds (desktop). The URL stays out of logs.
        onCopyLink: broker?.helpUrl.value == null
            ? null
            : () => unawaited(
                Clipboard.setData(
                  ClipboardData(text: broker!.helpUrl.value.toString()),
                ),
              ),
        onOpenAgain: broker?.helpUrl.value == null
            ? null
            : () => unawaited(broker!.openAgain()),
        onMode: (next) => switchMode(next.name),
        onTerms: () => managementLaunch('https://raft.build/terms'),
        onPrivacy: () => managementLaunch('https://raft.build/privacy'),
      ),
    );
    // The system-bar overlay fills its parent: a host that gives the page
    // unbounded height (a scroll view) keeps the bare page.
    return LayoutBuilder(
      builder: (context, box) => box.hasBoundedHeight ? bars(page) : page,
    );
  }

  /// pages.forgotPassword.sentTo: the address in `<strong font-mono
  /// text-sm>`.
  InlineSpan _sentSpan(BuildContext context) {
    final template = raftText(
      context,
      "If an account exists with {email}, we've sent a password reset link.",
    );
    final at = template.indexOf('{email}');
    return TextSpan(
      children: [
        TextSpan(text: template.substring(0, at)),
        raftAuthMonoStrongSpan(context, sentEmail),
        TextSpan(text: template.substring(at + '{email}'.length)),
      ],
    );
  }
}
