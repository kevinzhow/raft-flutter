import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

ThemeData raftAppTheme({
  required bool dark,
  required RaftAppearance appearance,
  required Locale locale,
  required Locale textLocale,
}) => raftTheme(
  dark: dark,
  pack: appearance.pack,
  locale: locale,
  textLocale: textLocale,
);
