class MessageLinkLanding {
  const MessageLinkLanding({
    required this.authority,
    required this.revision,
    required this.onBack,
  });

  final String authority;
  final int revision;
  final void Function() onBack;
}
