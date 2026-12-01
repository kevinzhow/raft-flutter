import 'package:cross_cache/cross_cache.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'utils/typedefs.dart';

class Chat extends StatefulWidget {
  final UserID currentUserId;

  final ResolveUserCallback resolveUser;

  final ChatController chatController;

  final Builders? builders;

  final CrossCache? crossCache;

  final UserCache? userCache;

  final ChatTheme? theme;

  final OnMessageSendCallback? onMessageSend;

  final OnMessageTapCallback? onMessageTap;

  final OnMessageLongPressCallback? onMessageLongPress;

  final OnMessageSecondaryTapCallback? onMessageSecondaryTap;

  final OnAttachmentTapCallback? onAttachmentTap;

  final Color? backgroundColor;

  final Decoration? decoration;

  final DateFormat? timeFormat;

  const Chat({
    super.key,
    required this.currentUserId,
    required this.resolveUser,
    required this.chatController,
    this.builders,
    this.crossCache,
    this.userCache,
    this.theme,
    this.onMessageSend,
    this.onMessageTap,
    this.onMessageLongPress,
    this.onMessageSecondaryTap,
    this.onAttachmentTap,
    this.backgroundColor,
    this.decoration,
    this.timeFormat,
  });

  @override
  State<Chat> createState() => _ChatState();
}

class _ChatState extends State<Chat> with WidgetsBindingObserver {
  late ChatTheme _theme;
  late Builders _builders;
  late final CrossCache _crossCache;
  late final UserCache _userCache;
  late DateFormat _timeFormat;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateTheme();
    _updateBuilders();
    _crossCache = widget.crossCache ?? CrossCache();
    _userCache = widget.userCache ?? UserCache(maxSize: 100);
    _timeFormat = widget.timeFormat ?? DateFormat('HH:mm');
  }

  @override
  void didUpdateWidget(covariant Chat oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.theme != widget.theme) {
      _updateTheme();
    }

    if (oldWidget.builders != widget.builders) {
      _updateBuilders();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (widget.crossCache == null) {
      _crossCache.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: widget.currentUserId),
        Provider.value(value: widget.resolveUser),
        Provider.value(value: widget.chatController),
        Provider.value(value: _theme),
        Provider.value(value: _builders),
        Provider.value(value: _crossCache),
        if (widget.userCache != null)
          ChangeNotifierProvider.value(value: _userCache)
        else
          ChangeNotifierProvider(create: (_) => _userCache),
        Provider.value(value: _timeFormat),
        Provider.value(value: widget.onMessageSend),
        Provider.value(value: widget.onMessageTap),
        Provider.value(value: widget.onMessageLongPress),
        Provider.value(value: widget.onMessageSecondaryTap),
        Provider.value(value: widget.onAttachmentTap),
      ],
      child: Container(
        color: widget.decoration != null
            ? null
            : (widget.backgroundColor ?? _theme.colors.surface),
        decoration: widget.decoration,
        child: Stack(
          children: [
            _builders.chatAnimatedListBuilder?.call(context, _buildItem) ??
                const SizedBox.shrink(),
            _builders.composerBuilder?.call(context) ?? const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(
    BuildContext context,
    Message message,
    int index,
    Animation<double> animation, {
    MessagesGroupingMode? messagesGroupingMode,
    int? messageGroupingTimeoutInSeconds,
    bool? isRemoved,
  }) => const SizedBox.shrink();

  void _updateTheme() {
    _theme = widget.theme ?? ChatTheme.light();
  }

  void _updateBuilders() {
    _builders = widget.builders ?? const Builders();
  }
}
