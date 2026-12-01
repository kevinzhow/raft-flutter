import 'dart:async';

import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as database;
import 'package:timezone/timezone.dart' as tz;

Future<void>? _initialization;
Future<void> initializeSourceTimeFormatting() =>
    _initialization ??= _initialize();
Future<void> _initialize() async {
  database.initializeTimeZones();
  await initializeDateFormatting();
}

DateTime Function() sourceTimeNow = DateTime.now;

enum SourceTimeFormat { twelveHour, twentyFourHour }

SourceTimeFormat? sourceTimeFormatPreference(String? value) => switch (value) {
  '12h' => SourceTimeFormat.twelveHour,
  '24h' => SourceTimeFormat.twentyFourHour,
  _ => null,
};

class SourceTimeFormatter {
  SourceTimeFormatter({
    String locale = 'en',
    String? preferredTimezone,
    String? hostTimezone,
    this.preferredTimeFormat,
    this.systemTimeFormat,
    this.todayLabel = 'Today',
    this.yesterdayLabel = 'Yesterday',
  }) : locale = Intl.canonicalizedLocale(locale),
       preferredZone = _location(preferredTimezone),
       hostZone = _location(hostTimezone) {
    unawaited(initializeSourceTimeFormatting());
  }

  final String locale;
  final tz.Location? preferredZone, hostZone;
  final SourceTimeFormat? preferredTimeFormat, systemTimeFormat;
  final String todayLabel, yesterdayLabel;

  static tz.Location? _location(String? name) {
    final normalized = name?.trim();
    if (normalized == null || normalized.isEmpty) return null;
    unawaited(initializeSourceTimeFormatting());
    return tz.getLocation(normalized);
  }

  DateTime hostWallTime(DateTime instant) => hostZone == null
      ? DateTime.fromMicrosecondsSinceEpoch(instant.microsecondsSinceEpoch)
      : tz.TZDateTime.from(instant, hostZone!);

  DateTime wallTime(DateTime instant) => preferredZone == null
      ? hostWallTime(instant)
      : tz.TZDateTime.from(instant, preferredZone!);

  bool get _chinese => locale == 'zh' || locale.startsWith('zh_');

  bool get _localeUsesTwelveHours {
    return DateFormat.jm(locale).pattern!.contains('h');
  }

  SourceTimeFormat get effectiveTimeFormat =>
      preferredTimeFormat ??
      systemTimeFormat ??
      (_localeUsesTwelveHours
          ? SourceTimeFormat.twelveHour
          : SourceTimeFormat.twentyFourHour);

  String dayKey(DateTime instant) {
    final epoch = instant.microsecondsSinceEpoch;
    final cached = _dayKeys[epoch];
    if (cached != null) return cached;
    final date = wallTime(instant);
    final key =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    if (_dayKeys.length >= _dayKeyLimit) _dayKeys.clear();
    return _dayKeys[epoch] = key;
  }

  static const _dayKeyLimit = 4096;
  final _dayKeys = <int, String>{};

  _TodayContext? _today;

  _TodayContext _todayFor(DateTime current) {
    final at = current.microsecondsSinceEpoch;
    final cached = _today;
    if (cached != null && at >= cached.from && at < cached.until) {
      return cached;
    }
    final wall = wallTime(current), host = hostWallTime(current);
    int sinceMidnight(DateTime d) =>
        ((d.hour * 60 + d.minute) * 60 + d.second) * 1000000 +
        d.millisecond * 1000 +
        d.microsecond;
    const day = 24 * 3600 * 1000000, margin = 3 * 3600 * 1000000;
    final remaining =
        day -
        (sinceMidnight(wall) > sinceMidnight(host)
            ? sinceMidnight(wall)
            : sinceMidnight(host));
    return _today = _TodayContext(
      from: at,
      until: at + remaining - margin,
      today: dayKey(current),
      yesterday: dayKey(_previousHostDay(current)),
      year: wall.year,
      hostYear: host.year,
    );
  }

  DateTime? _date(Object? value) {
    if (value is DateTime) return value;
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
        return DateTime.utc(parsed.year, parsed.month, parsed.day);
      }
      return parsed;
    }
    if (value is num && value.isFinite) {
      try {
        return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
      } on ArgumentError {
        return null;
      }
    }
    return null;
  }

  String _clock(DateTime date, {bool seconds = false, bool force24 = false}) {
    final wall = wallTime(date);
    if (!force24 && effectiveTimeFormat == SourceTimeFormat.twelveHour) {
      final pattern = _chinese
          ? (seconds ? 'ahh:mm:ss' : 'ahh:mm')
          : (seconds ? 'hh:mm:ss a' : 'hh:mm a');
      return DateFormat(pattern, locale).format(wall);
    }
    final hour = wall.hour;
    final clock =
        '${hour.toString().padLeft(2, '0')}:'
        '${wall.minute.toString().padLeft(2, '0')}';
    return seconds ? '$clock:${wall.second.toString().padLeft(2, '0')}' : clock;
  }

  String clock(Object? value, {bool seconds = false, bool force24 = false}) {
    final date = _date(value);
    return date == null
        ? (value?.toString() ?? '')
        : _clock(date, seconds: seconds, force24: force24);
  }

  String gutterClock(Object? value) {
    final date = _date(value);
    if (date == null) return value?.toString() ?? '';
    final wall = wallTime(date);
    final minute = wall.minute.toString().padLeft(2, '0');
    if (effectiveTimeFormat == SourceTimeFormat.twelveHour) {
      final hour = wall.hour % 12 == 0 ? 12 : wall.hour % 12;
      return '$hour:$minute';
    }
    return '${wall.hour.toString().padLeft(2, '0')}:$minute';
  }

  DateTime _previousHostDay(DateTime now) {
    final host = hostWallTime(now);
    return hostZone == null
        ? DateTime(
            host.year,
            host.month,
            host.day - 1,
            host.hour,
            host.minute,
            host.second,
            host.millisecond,
            host.microsecond,
          )
        : tz.TZDateTime(
            hostZone!,
            host.year,
            host.month,
            host.day - 1,
            host.hour,
            host.minute,
            host.second,
            host.millisecond,
            host.microsecond,
          );
  }

  String _numericDate(DateTime date, {required bool year}) {
    final format =
        (year ? _numericWithYear : _numericWithoutYear) ??
        _numericFormat(year: year);
    return format.format(wallTime(date));
  }

  DateFormat? _numericWithYear, _numericWithoutYear;

  DateFormat _numericFormat({required bool year}) {
    final template = year ? DateFormat.yMd(locale) : DateFormat.Md(locale);
    final pattern = template.pattern!
        .replaceAll(RegExp(r'M+'), 'MM')
        .replaceAll(RegExp(r'd+'), 'dd');
    final format = DateFormat(pattern, locale);
    if (year) {
      _numericWithYear = format;
    } else {
      _numericWithoutYear = format;
    }
    return format;
  }

  String messageTime(Object? value, {DateTime? now}) {
    final date = _date(value);
    if (date == null) return value?.toString() ?? '';
    final today = _todayFor(now ?? sourceTimeNow());
    final epoch = date.microsecondsSinceEpoch;
    final cached = _messageTimes[epoch];
    if (cached != null && identical(cached.$1, today)) return cached.$2;
    final time = _clock(date);
    final key = dayKey(date);
    final String label;
    if (key == today.today) {
      label = time;
    } else if (key == today.yesterday) {
      label = '$yesterdayLabel $time';
    } else {
      label =
          '${_numericDate(date, year: wallTime(date).year != today.year)} $time';
    }
    if (_messageTimes.length >= _dayKeyLimit) _messageTimes.clear();
    _messageTimes[epoch] = (today, label);
    return label;
  }

  final _messageTimes = <int, (_TodayContext, String)>{};

  String compactDate(Object? value, {DateTime? now}) {
    final date = _date(value);
    if (date == null) return value?.toString() ?? '';
    final today = _todayFor(now ?? sourceTimeNow());
    final key = dayKey(date);
    if (key == today.today) return _clock(date);
    if (wallTime(date).year == today.year) {
      return DateFormat.MMMd(locale).format(wallTime(date));
    }
    return key;
  }

  String shortDateTime(Object? value) {
    final date = _date(value);
    if (date == null) return value?.toString() ?? '';
    final day = DateFormat.MMMd(locale).format(wallTime(date));
    return '$day${_chinese ? ' ' : ', '} ${_clock(date)}'.replaceAll('  ', ' ');
  }

  String mediumDateTime(Object? value, {bool followPreference = true}) {
    final date = _date(value);
    if (date == null) return value?.toString() ?? '';
    final wall = wallTime(date);
    final day = DateFormat.yMMMd(locale).format(wall);
    final String clock;
    if (!followPreference) {
      clock = DateFormat.jm(locale).format(wall);
    } else if (effectiveTimeFormat == SourceTimeFormat.twelveHour) {
      clock = DateFormat(_chinese ? 'ah:mm' : 'h:mm a', locale).format(wall);
    } else {
      clock = DateFormat('HH:mm', locale).format(wall);
    }
    return '$day${_chinese ? ' ' : ', '}$clock';
  }

  String shortDate(Object? value) {
    final date = _date(value);
    if (date == null) return value?.toString() ?? '';
    return DateFormat.MMMd(locale).format(wallTime(date));
  }

  String dayLabel(Object? value, {DateTime? now}) {
    final date = _date(value);
    if (date == null) return '';
    final today = _todayFor(now ?? sourceTimeNow());
    final key = dayKey(date);
    if (key == today.today) return todayLabel;
    if (key == _previousDayKey(today.today)) return yesterdayLabel;
    final sameYear = key.substring(0, 4) == today.today.substring(0, 4);
    final format = sameYear
        ? DateFormat.MMMMEEEEd(locale)
        : DateFormat.yMMMMEEEEd(locale);
    return format.format(wallTime(date));
  }
}

String _previousDayKey(String dayKey) {
  final day = DateTime.parse('${dayKey}T12:00:00Z')
      .subtract(const Duration(days: 1));
  return '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}

class _TodayContext {
  _TodayContext({
    required this.from,
    required this.until,
    required this.today,
    required this.yesterday,
    required this.year,
    required this.hostYear,
  });

  final int from, until;
  final String today, yesterday;
  final int year, hostYear;
}
