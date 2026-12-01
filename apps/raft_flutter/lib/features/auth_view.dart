import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../platform/oauth_broker.dart';
import '../platform/local_network_access.dart';
import '../platform/app_services.dart';
import '../platform/system_bars.dart';

import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/second_factor_last_method.dart';
import '../data/server_error_code.dart';
import '../data/source_time_formatter.dart';
import '../data/user_error.dart';
import 'account_security_recovery.dart';
import 'auth_account_link.dart';
import 'auth_provider_count.dart';
import 'management_support.dart';
import 'social_sign_in_failure.dart';

bool isValidAuthEmail(String value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim());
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

String authFailureText(Object error, String fallback, {String? where}) =>
    serverErrorIs(error, 'Invalid email or password')
    ? 'Incorrect email or password.'
    : serverErrorIs(error, localNetworkPermissionError)
    ? localNetworkPermissionError
    : userErrorText(
        error,
        fallback: fallback,
        codeText: {
          'AUTH_INVALID_CREDENTIALS': 'Incorrect email or password.',
          'APP_UPDATE_REQUIRED': where == 'auth register'
              ? appUpdateRequiredRegisterText
              : appUpdateRequiredText,
        },
        where: where,
      );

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

  final AuthAuthenticate? authenticate;

  final String initialMode;

  final String? resetToken;
  final RaftClient Function(String)? anonymousClientFactory;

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

  PendingAccountLink? link;

  SocialLegalStep? legal;
  bool legalChecked = false;

  LegalVersions? registerLegal;
  // ignore: raft_lints/avoid_imperative_notice_state -- Clears on submit, social sign-in start, cancel, restart and when a new link starts.
  String? linkFailure;
  Timer? providerDebounce;
  int providerRequest = 0;

  SecondFactorRequired? secondFactor;
  RaftSecondFactorCodeMethod? secondFactorMethod;
  final secondFactorCode = TextEditingController();
  Timer? secondFactorExpiry;
  // ignore: raft_lints/avoid_imperative_notice_state -- Each clears when the code is edited, on submit, on a method switch and when the step starts or ends.
  String? secondFactorFieldError, secondFactorBanner, secondFactorEnded;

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

  String _clock(DateTime value) => SourceTimeFormatter(
    locale: Localizations.localeOf(context).toLanguageTag(),
    systemTimeFormat: MediaQuery.alwaysUse24HourFormatOf(context)
        ? SourceTimeFormat.twentyFourHour
        : null,
  ).clock(value);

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

  Future<dynamic> anonymous(String path, Map<String, dynamic> data) async {
    final client =
        widget.anonymousClientFactory?.call(base.text.trim()) ??
        RaftClient(
          origin: base.text.trim(),
          sessionStore: MemorySessionStore(),
        );
    try {
      await networkAccess.ensure(base.text.trim(), request: true);
      if (!mounted) return null;
      return await client.request('POST', path, data: data, authorized: false);
    } finally {
      await client.dispose();
    }
  }

  bool validate() {
    String? email, pass, conf, tok;
    if (mode != 'reset' && !isValidAuthEmail(this.email.text)) {
      email = 'Invalid email format';
    } else if (mode == 'reset' &&
        widget.resetToken == null &&
        token.text.trim().isEmpty) {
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
          final code = widget.resetToken ?? authLinkToken(token.text.trim());
          if (code.isEmpty) {
            throw const RaftUserError('Enter a password reset link or code.');
          }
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
        gapBeforeButton: 4,
        buttonLabel: tr('Back to sign in'),
        buttonIcon: RaftGlyph.arrowLeft,
        onButton: () => switchMode('login'),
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
                onChanged: (_) {
                  if (tokenError != null) setState(() => tokenError = null);
                },
                onSubmitted: submitFromField,
              ),
        passwordField: mode == 'forgot'
            ? null
            : RaftTextInput(
                key: Key(mode == 'reset' ? 'reset-password' : 'login-password'),
                controller: password,
                autofocus: pending != null,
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
    return LayoutBuilder(
      builder: (context, box) => box.hasBoundedHeight ? bars(page) : page,
    );
  }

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
