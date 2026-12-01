import 'dart:ui' show Locale;

import 'package:flutter/scheduler.dart';

import '../data/message_translation_store.dart';

void followDisplayLanguage(Locale locale) {
  final id = locale.languageCode == 'zh' ? 'zh-cn' : 'en';
  if (id == MessageTranslationStore.displayLanguageTarget) return;
  SchedulerBinding.instance.addPostFrameCallback((_) {
    MessageTranslationStore.followDisplayLanguage(id);
  });
}
