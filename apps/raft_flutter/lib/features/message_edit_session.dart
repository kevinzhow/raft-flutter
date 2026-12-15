import 'dart:async';
import 'dart:math' show max;

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/quote_content.dart';

import '../data/message_mutation_apply.dart' show applySavedEdit;
import '../data/workspace_controller.dart';
import 'download_notices.dart' show downloadNotices;
import 'icu_message.dart';
import 'message_mutation.dart' show mutationWindowMinutes;

// Editing your own message (#proj-chat:#55, design 2b), without its box.
// Web's store/messageEditStore.ts (the one open edit, the hand-off to the
// composer) and components/message/useMessageEditor.tsx (opening, saving,
// other devices' changes) are this module's source; Web keeps the hook's
// state in refs and the box's text in a draft, here [MessageEdit] holds both.
// The text is never a draft: the conversation's own draft is untouched until
// an edit that can't be saved hands its text over.

/// Where the edit box is: in the message's row (desktop), or in place of the
/// conversation's bottom composer (phone). Web `MessageEditSurface`.
enum MessageEditSurface { inline, composer }

/// Why Save left the box open (Web's `ComposerSendRefusal`); the UI words
/// the line under the box.
enum MessageEditRefusal { notReady, conflict, rateLimited, failed }

/// Save's answer while the box stays open. [retrySeconds] is set for
/// [MessageEditRefusal.rateLimited] only.
typedef MessageEditKept = ({MessageEditRefusal refusal, int? retrySeconds});

/// The toast an edit asks for as it ends without keeping its text.
enum MessageEditToast { unavailable, readOnly, openFailed }

/// [copyText]: the read-only toast's "Copy edited text".
typedef MessageEditEnded = ({MessageEditToast toast, String? copyText});

/// The sign-in and server an edit was opened in: its answers count only
/// while they hold.
typedef _Authority = (int generation, String? principal, String? server);

const _expiredNotice =
    'Sent more than {minutes, plural, one {# minute} other {# minutes}} ago, '
    "so it can't be edited. Your edited text is in the box, to send as a new "
    'message.';
const _limitNotice =
    "This message has been edited {count} times and can't be edited again. "
    'Your edited text is in the box, to send as a new message.';
const _deletedNotice =
    'This message was deleted on another device. Your edited text is in the '
    'box.';

const MessageEditKept _notReady = (
  refusal: MessageEditRefusal.notReady,
  retrySeconds: null,
);

/// One edit (Web `MessageEditSession`): a message edited again is a new
/// one, and a late answer for an earlier one changes nothing.
class MessageEdit {
  MessageEdit._(
    this._session,
    this._authority,
    this._notices,
    this.messageId,
    this.channelId,
    this.composerScope,
    this.surface,
    this.windowMinutes,
    String text,
  ) : _openedText = text,
      _text = text;

  final MessageEditSession _session;
  final _Authority _authority;
  final BuildContext? Function() _notices;
  final String messageId;

  /// The message's own conversation.
  final String channelId;

  /// The conversation's bottom composer (its draft scope), where text that
  /// can't be saved goes.
  final String composerScope;
  final MessageEditSurface surface;

  /// The server's window, for the "sent more than N minutes ago" notice.
  final int windowMinutes;
  String _openedText, _text;
  MessageBodySnapshot? _base, _conflict;
  bool _saving = false;
  int _seed = 0;

  /// The text a save is sending.
  String? _sending;

  /// The last save tried: a retry of the same text from the same revision
  /// keeps its request id, so a save whose answer was lost is answered
  /// again rather than made twice.
  ({BigInt revision, String content, String requestId})? _attempt;

  /// The text the box opened with: the visible text, or the server's copy
  /// that replaced it.
  String get openedText => _openedText;
  String get text => _text;

  /// The revision the next save is made from; null until the server's copy
  /// arrives.
  MessageBodySnapshot? get base => _base;

  /// The message changed elsewhere since [base] (the conflict notice).
  MessageBodySnapshot? get conflict => _conflict;
  bool get saving => _saving;

  /// Bumped when [text] is replaced from outside: the box re-reads it.
  int get seed => _seed;

  /// Save waits for the revision to save from, for a save on its way, and
  /// for a conflict to be settled.
  bool get canSave => _base != null && !_saving && _conflict == null;

  /// What the box holds now.
  void updateText(String text) {
    if (identical(_session._open, this)) _text = text;
  }

  /// Close, the text dropped (Esc, the phone's ×).
  void cancel() => _session._close(this);

  /// Save [content]: null once the edit is over (saved, unchanged, or ended
  /// by a refusal with its toast or hand-off), else why the box stays.
  Future<MessageEditKept?> save(String content) =>
      _session._save(this, content);

  /// See current version: the box takes the other device's text.
  void showCurrent() {
    final current = _conflict;
    if (current == null || _saving || !_session._holds(this)) return;
    // The box starts over from theirs: a save tried before is not ours to
    // find in a later copy.
    _base = current;
    _conflict = null;
    _attempt = null;
    _replaceText(current.content);
    _session._changed();
  }

  /// Overwrite with mine: saves the box's text from the other device's
  /// revision.
  Future<MessageEditKept?> overwrite() {
    final current = _conflict;
    if (current == null || _saving || !_session._holds(this)) {
      return Future.value();
    }
    _base = current;
    _conflict = null;
    _session._changed();
    return save(_text);
  }

  /// The server's copy replaces the text; it counts as untouched again.
  void _replaceText(String text) {
    _text = text;
    _openedText = text;
    _seed++;
  }

  bool _changedFrom(String text) =>
      text.trim().isNotEmpty && text != _openedText;

  /// The text to keep when the edit ends during or after a save: the box's,
  /// else the text that was sent.
  String _latestText(String? sent) =>
      _text.trim().isNotEmpty || sent == null ? _text : sent;

  String _word(String source, Map<String, Object?> values) {
    final context = _notices();
    return context == null
        ? expandIcuMessage(source, values)
        : icuText(context, source, values);
  }
}

/// A root workspace's edits, shared by the presentations that borrow it.
/// One edit is open per client (Web's `useMessageEditStore`, one per tab):
/// opening one in a task panel ends the one open in the main workspace, and
/// the other way round. An edit's rows, drafts and toasts are those of the
/// workspace it was opened from, and it ends with that workspace. It hears
/// the workspace and the live events only while it is open.
class MessageEditSession extends ChangeNotifier {
  MessageEditSession._(this._w) {
    if (_w.services.isDisposed()) {
      dispose();
    } else {
      _w.services.disposeWithSession(dispose);
    }
  }

  static final _owners = Expando<MessageEditSession>('message edit session');

  /// The edit open on each client, whichever workspace opened it.
  static final _openOn = Expando<MessageEdit>('open message edit');

  /// The session of [w]'s root workspace, which ends it.
  static MessageEditSession of(WorkspaceController w) {
    while (w.presentationSource != null) {
      w = w.presentationSource!;
    }
    final session = _owners[w] ?? MessageEditSession._(w);
    // Once the workspace is gone it keeps none: this one opens nothing.
    if (!session._disposed) _owners[w] = session;
    return session;
  }

  final WorkspaceController _w;
  final _ended = StreamController<MessageEditEnded>.broadcast(sync: true);
  final _handedOff = StreamController<String>.broadcast(sync: true);
  StreamSubscription<RaftEvent>? _events;
  void Function()? _stopWorkspaceEnds;
  bool _disposed = false;

  /// The client's open edit when it was opened here, else null.
  MessageEdit? get open => _open;

  MessageEdit? get _open {
    final edit = _openOn[_w.client];
    return edit != null && identical(edit._session, this) ? edit : null;
  }

  /// The toasts of edits that end without keeping their text.
  Stream<MessageEditEnded> get toasts => _ended.stream;

  /// The composer (its draft scope) each edit that ended handed its text to.
  Stream<String> get handoffs => _handedOff.stream;

  _Authority get _authorityNow =>
      (_w.client.generation, _w.client.user?.id, _w.client.serverId);

  /// Open the box on [message] with its visible text (Web `beginEdit` in
  /// MessageItem.tsx); the client's other open edit ends, wherever it was
  /// opened. Null once the workspace is gone. [context] words its notices in
  /// the reader's language.
  MessageEdit? start(
    BuildContext context,
    RaftMessage message, {
    required String composerScope,
    required MessageEditSurface surface,
  }) {
    if (_disposed || _w.services.isDisposed()) return null;
    // Closing one tells its listeners, which may open another or end this
    // workspace.
    for (
      var previous = _openOn[_w.client];
      previous != null;
      previous = _openOn[_w.client]
    ) {
      previous._session._close(previous);
      if (_disposed || _w.services.isDisposed()) return null;
    }
    final edit = MessageEdit._(
      this,
      _authorityNow,
      downloadNotices(context),
      message.id,
      message.channelId,
      composerScope,
      surface,
      mutationWindowMinutes(message) ?? 2,
      message.content,
    );
    _openOn[_w.client] = edit;
    _w.addListener(_workspaceChanged);
    _events = _w.client.events.listen(_event);
    // A server switch, a sign-out or the client going ends it at once,
    // whichever workspace opened it (client.dart `whenWorkspaceEnds`).
    _stopWorkspaceEnds = _w.client.whenWorkspaceEnds(() => _close(edit));
    _changed();
    unawaited(_begin(edit));
    return edit;
  }

  /// Whether [edit] is open and its sign-in, server and conversation still
  /// current; when they are not, it ends silently (Web `registerServerReset`,
  /// messageEditStore.ts:155-158). A revoked conversation retires its
  /// composers, a thread's too (session_scope.dart): nothing goes to them.
  bool _holds(MessageEdit edit) {
    if (!identical(_open, edit)) return false;
    if (_current(edit)) return true;
    _close(edit);
    return false;
  }

  bool _current(MessageEdit edit) =>
      !_disposed &&
      !_w.services.isDisposed() &&
      edit._authority == _authorityNow &&
      !_w.messageDomain.context.isChannelRevoked(edit.channelId);

  void _workspaceChanged() {
    final edit = _open;
    if (edit != null && _holds(edit)) _checkLedger(edit);
  }

  /// The message as the workspace holds it: a change learned without a live
  /// event (the sync log after being away), or one heard while opening or
  /// saving, which the edit could not take then. Web hears both through one
  /// path.
  void _checkLedger(MessageEdit edit) {
    final row = _w.messageDomain.ledger.message(edit.channelId, edit.messageId);
    if (row != null) _seen(edit, RaftMessage(row));
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// Ends [edit] once, if it is the open one.
  void _close(MessageEdit edit) {
    if (!identical(_open, edit)) return;
    _openOn[_w.client] = null;
    _w.removeListener(_workspaceChanged);
    unawaited(_events?.cancel());
    _events = null;
    _stopWorkspaceEnds?.call();
    _stopWorkspaceEnds = null;
    _changed();
  }

  void _toast(MessageEditToast toast, {String? copyText}) {
    if (!_ended.isClosed) _ended.add((toast: toast, copyText: copyText));
  }

  /// Opening: the server's copy and revision (useMessageEditor.tsx:166-190).
  Future<void> _begin(MessageEdit edit) async {
    final MessageEditStart start;
    try {
      start = await _w.client.beginEdit(edit.messageId);
    } on Object catch (error) {
      if (!_holds(edit) ||
          _endOnRefusal(edit, error, edit._text, atOpen: true)) {
        return;
      }
      _close(edit);
      _toast(MessageEditToast.openFailed);
      return;
    }
    if (!_holds(edit)) return;
    final snapshot = (content: start.content, bodyRevision: start.bodyRevision);
    edit._base = snapshot;
    if (_sameButQuoteWords(edit._openedText, start.content)) {
      // Not Web, which takes the copy into an untouched box (and calls a
      // touched one a conflict), so a save stores the stand-ins for good.
      edit._base = (
        content: edit._openedText,
        bodyRevision: snapshot.bodyRevision,
      );
    } else if (start.content != edit._openedText) {
      if (edit._text == edit._openedText) {
        edit._replaceText(start.content);
      } else {
        edit._conflict = snapshot;
      }
    }
    _checkLedger(edit);
    _changed();
  }

  /// The server's copy stands in for the words of every same-conversation
  /// quote (server messageMutationService.ts `beginMessageEdit`, shared
  /// quoteReply.ts `projectInlineQuoteContent` with no excerpts), which the
  /// row shows: otherwise it is [shown].
  static bool _sameButQuoteWords(String shown, String copy) {
    if (shown == copy) return false;
    final ours = RaftQuoteDraft.parse(shown).parts;
    final theirs = RaftQuoteDraft.parse(copy).parts;
    if (ours.length != theirs.length) return false;
    for (var i = 0; i < ours.length; i++) {
      final same = switch ((ours[i], theirs[i])) {
        (RaftQuoteText(text: final a), RaftQuoteText(text: final b)) => a == b,
        (
          RaftQuoteReference(messageId: final a),
          RaftQuoteReference(messageId: final b, :final excerpt),
        ) =>
          a == b && excerpt == '(quoted message unavailable)',
        _ => false,
      };
      if (!same) return false;
    }
    return true;
  }

  /// useMessageEditor.tsx:217-261.
  Future<MessageEditKept?> _save(MessageEdit edit, String content) async {
    if (!_holds(edit)) return null;
    final base = edit._base;
    if (base == null || edit._saving || edit._conflict != null) {
      return _notReady;
    }
    if (content == base.content) {
      _close(edit); // Nothing changed: no edit, no "(edited)".
      return null;
    }
    final last = edit._attempt;
    final attempt =
        last != null &&
            last.revision == base.bodyRevision &&
            last.content == content
        ? last
        : (
            revision: base.bodyRevision,
            content: content,
            requestId: _w.client.newRandomId(),
          );
    // The box holds what is sent, typed into it or not.
    edit
      .._attempt = attempt
      .._text = content
      .._sending = content
      .._saving = true;
    _changed();
    MessageEditSaved? saved;
    MessageEditKept? kept;
    try {
      try {
        saved = await _w.client.saveEdit(
          edit.messageId,
          content: content,
          expectedRevision: base.bodyRevision,
          requestId: attempt.requestId,
        );
      } on Object catch (error) {
        kept = _refused(edit, error, content);
      }
      // A save that landed shows, even when its box was closed meanwhile;
      // not once its sign-in, server or conversation is gone.
      if (saved != null && _current(edit)) {
        applySavedEdit(
          _w.messageDomain,
          messageId: edit.messageId,
          channelId: edit.channelId,
          content: content,
          saved: saved,
        );
        edit._attempt = null;
        if (_holds(edit)) {
          _keepEditingAfterSaved(edit, (
            content: content,
            bodyRevision: saved.bodyRevision,
          ));
        }
      }
    } finally {
      edit
        .._sending = null
        .._saving = false;
    }
    if (!_holds(edit)) return null;
    // Its own echo, or another device's change, heard on its way. An echo of
    // this save, heard before its answer was lost, means it landed: no
    // refusal to word, whether the box closed or keeps text typed since.
    final sent = edit._attempt;
    _checkLedger(edit);
    _changed();
    if (sent != null && edit._attempt == null) return null;
    return identical(_open, edit) ? kept : null;
  }

  MessageEditKept? _refused(MessageEdit edit, Object error, String content) {
    if (!_holds(edit) ||
        _endOnRefusal(edit, error, edit._latestText(content))) {
      return null;
    }
    final refused = error is MessageMutationException ? error : null;
    final current = refused?.current;
    switch (refused?.refusal) {
      case MessageMutationRefusal.revisionConflict when current != null:
        // Refused, so it can't land later.
        edit
          .._attempt = null
          .._conflict = current;
        _changed();
        return (refusal: MessageEditRefusal.conflict, retrySeconds: null);
      case MessageMutationRefusal.rateLimited:
        final wait = refused?.retryAfter;
        return (
          refusal: MessageEditRefusal.rateLimited,
          retrySeconds: wait == null
              ? 60
              : max(1, (wait.inMilliseconds / 1000).ceil()),
        );
      default:
        return (refusal: MessageEditRefusal.failed, retrySeconds: null);
    }
  }

  /// A refusal that ends the edit; false when the box stays (the caller
  /// words it). [atOpen]: it answered opening, not a save
  /// (useMessageEditor.tsx:126-164).
  bool _endOnRefusal(
    MessageEdit edit,
    Object error,
    String text, {
    bool atOpen = false,
  }) {
    final refusal = error is MessageMutationException
        ? error.refusal
        : MessageMutationRefusal.unknown;
    switch (refusal) {
      case MessageMutationRefusal.windowExpired:
        _endKeepingText(
          edit,
          text,
          edit._word(_expiredNotice, {'minutes': edit.windowMinutes}),
          MessageEditToast.unavailable,
        );
      case MessageMutationRefusal.editLimitReached:
        _endKeepingText(
          edit,
          text,
          edit._word(_limitNotice, {'count': messageEditLimit}),
          MessageEditToast.unavailable,
        );
      case MessageMutationRefusal.messageDeleted:
        _endKeepingText(
          edit,
          text,
          edit._word(_deletedNotice, const {}),
          atOpen ? MessageEditToast.unavailable : null,
        );
      case MessageMutationRefusal.channelReadOnly:
        // The composer can't take the text either: the toast can copy it
        // when the box was changed.
        _close(edit);
        _toast(
          MessageEditToast.readOnly,
          copyText: edit._changedFrom(text) ? text : null,
        );
      case MessageMutationRefusal.editUnavailable ||
          MessageMutationRefusal.notFound ||
          MessageMutationRefusal.assistantMutationForbidden:
        _close(edit);
        _toast(MessageEditToast.unavailable);
      default:
        return false;
    }
    return true;
  }

  /// End the edit, changed text kept before the composer's draft under
  /// [notice]; text left as it opened just closes, with [untouched] as a
  /// toast when there is one (useMessageEditor.tsx:97-104).
  void _endKeepingText(
    MessageEdit edit,
    String text,
    String notice,
    MessageEditToast? untouched,
  ) {
    _close(edit);
    if (edit._changedFrom(text)) {
      _handToComposer(edit.composerScope, text, notice);
    } else if (untouched != null) {
      _toast(untouched);
    }
  }

  /// The text first, a blank line, then the draft that was there (2b: never
  /// overwrite a draft), with [notice] in that composer until its draft is
  /// sent or emptied, or the conversation is left (messageEditStore.ts:116-
  /// 124, :150-153). A composer that isn't showing shows it on arrival.
  void _handToComposer(String scope, String text, String notice) {
    final w = _w;
    final drafts = w.composer.drafts, draft = drafts[scope] ?? '';
    drafts[scope] = draft.trim().isEmpty ? text : '$text\n\n$draft';
    unawaited(w.composer.saveScope(scope));
    // ignore: raft_lints/avoid_imperative_notice_state -- Raised with its cause: it reads null once the draft is emptied or sent, and the visit binding ends it when the conversation is left.
    w.setComposerError(
      notice,
      scope: scope,
      whileTrue: () => (drafts[scope] ?? '').trim().isNotEmpty,
    );
    if (!_handedOff.isClosed) _handedOff.add(scope);
  }

  /// `saved` is in the message now (our save, answered or echoed): a box
  /// still holding that text closes; text typed after the save was tried
  /// stays, made from `saved` (useMessageEditor.tsx:106-120).
  void _keepEditingAfterSaved(MessageEdit edit, MessageBodySnapshot saved) {
    final text = edit._text;
    if (text.trim().isEmpty || text == saved.content) {
      _close(edit);
      return;
    }
    final conflict = edit._conflict;
    edit
      .._base = saved
      .._conflict =
          conflict != null && conflict.bodyRevision > saved.bodyRevision
          ? conflict
          : null;
    _changed();
  }

  /// Another device's edit or delete while the box is open
  /// (useMessageEditor.tsx:192-214). A hide on another device leaves it
  /// open, as on Web: its row goes, or keeps a placeholder with no revision.
  void _event(RaftEvent event) {
    final edit = _open, payload = event.payload;
    if (edit != null &&
        event.name == 'message:updated' &&
        payload is Map &&
        payload['id'] == edit.messageId &&
        _holds(edit)) {
      _seen(edit, RaftMessage(Map<String, dynamic>.from(payload)));
    }
  }

  /// The message's copy as another device left it.
  void _seen(MessageEdit edit, RaftMessage patch) {
    if (patch.retracted) return _deletedElsewhere(edit);
    final revision = patch.bodyRevision, base = edit._base;
    final content = patch.json['content'];
    // Our own save's echo can arrive before its answer: not another device.
    if (edit._saving ||
        revision == null ||
        base == null ||
        content is! String) {
      return;
    }
    // The text of a save whose answer was lost, landed after all.
    final attempt = edit._attempt;
    if (attempt != null &&
        attempt.content == content &&
        revision > attempt.revision) {
      edit._attempt = null;
      return _keepEditingAfterSaved(edit, (
        content: content,
        bodyRevision: revision,
      ));
    }
    if (revision > (edit._conflict ?? base).bodyRevision) {
      edit._conflict = (content: content, bodyRevision: revision);
      _changed();
    }
  }

  void _deletedElsewhere(MessageEdit edit) => _endKeepingText(
    edit,
    edit._latestText(edit._sending),
    edit._word(_deletedNotice, const {}),
    null,
  );

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    final edit = _open;
    if (edit != null) _close(edit);
    _owners[_w] = null;
    unawaited(_ended.close());
    unawaited(_handedOff.close());
    super.dispose();
  }
}
