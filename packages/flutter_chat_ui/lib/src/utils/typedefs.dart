import 'package:flutter/widgets.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';

/// Callback signature for when a message is tapped.
/// [context] is the BuildContext from the widget tree where the tap occurs.
/// Provides the tapped [message], its [index], and [TapUpDetails].
typedef OnMessageTapCallback =
    void Function(
      BuildContext context,
      Message message, {
      required int index,
      required TapUpDetails details,
    });

/// Callback signature for when a message is long-pressed.
/// [context] is the BuildContext from the widget tree where the long press occurs.
/// Provides the long-pressed [message], its [index], and [LongPressStartDetails].
typedef OnMessageLongPressCallback =
    void Function(
      BuildContext context,
      Message message, {
      required int index,
      required LongPressStartDetails details,
    });

/// Callback signature for when a message is right-clicked (secondary tapped).
/// [context] is the BuildContext from the widget tree where the secondary tap occurs.
/// Provides the secondary tapped [message], its [index], and [TapUpDetails].
typedef OnMessageSecondaryTapCallback =
    void Function(
      BuildContext context,
      Message message, {
      required int index,
      // TODO: When provider is removed make definition same as OnMessageTapCallback
      TapUpDetails? details,
    });

/// Callback signature for when the user attempts to send a message.
/// Provides the [text] entered by the user.
typedef OnMessageSendCallback = void Function(String text);

/// Callback signature for when the attachment button in the composer is tapped.
typedef OnAttachmentTapCallback = VoidCallback;
