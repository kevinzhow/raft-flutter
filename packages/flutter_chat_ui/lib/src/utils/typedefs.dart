import 'package:flutter/widgets.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';

typedef OnMessageTapCallback =
    void Function(
      BuildContext context,
      Message message, {
      required int index,
      required TapUpDetails details,
    });

typedef OnMessageLongPressCallback =
    void Function(
      BuildContext context,
      Message message, {
      required int index,
      required LongPressStartDetails details,
    });

typedef OnMessageSecondaryTapCallback =
    void Function(
      BuildContext context,
      Message message, {
      required int index,
      TapUpDetails? details,
    });

typedef OnMessageSendCallback = void Function(String text);

typedef OnAttachmentTapCallback = VoidCallback;
