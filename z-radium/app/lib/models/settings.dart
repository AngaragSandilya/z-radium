import 'package:flutter/material.dart';

/// How many stories the feed offers.
enum DailyLimit { count, dateRange, none }

/// The publication-date window used when [DailyLimit.dateRange] is on.
enum DateWindow {
  past24Hours('Last 24 hours'),
  pastMonth('Last month'),
  pastSixMonths('Last 6 months'),
  pastYear('Last year'),
  anyTime('Any time'),
  customRange('Custom range'),
  specificDate('Specific date'),
  specificMonth('Specific month'),
  specificYear('Specific year');

  const DateWindow(this.label);
  final String label;
}

const avatarColors = [
  Color(0xFF5B2EE0), Color(0xFF2F6FDE), Color(0xFF1F8F6A),
  Color(0xFFC2572B), Color(0xFFB0306A), Color(0xFF4A4D57),
];

@immutable
class Settings {
  const Settings({
    this.dailyLimit = DailyLimit.count,
    this.storiesPerDay = 6,
    this.dateWindow = DateWindow.pastMonth,
    this.rangeStart,
    this.rangeEnd,
    this.anchorDate,
    this.themeMode = ThemeMode.dark,
    this.autoplay = true,
    this.soundOnByDefault = true,
    this.reshuffleOnReturn = true,
    this.nickname = 'Reader',
    this.avatarColor = 0,
  });

  final DailyLimit dailyLimit;
  final int storiesPerDay;
  final DateWindow dateWindow;
  final DateTime? rangeStart;
  final DateTime? rangeEnd;

  /// The day, month, or year picked for the specific-date windows.
  final DateTime? anchorDate;
  final ThemeMode themeMode;
  final bool autoplay;
  final bool soundOnByDefault;

  /// Coming back to the app, or a change of network, moves the feed on.
  final bool reshuffleOnReturn;
  final String nickname;
  final int avatarColor;

  Settings copyWith({
    DailyLimit? dailyLimit,
    int? storiesPerDay,
    DateWindow? dateWindow,
    DateTime? rangeStart,
    DateTime? rangeEnd,
    DateTime? anchorDate,
    ThemeMode? themeMode,
    bool? autoplay,
    bool? soundOnByDefault,
    bool? reshuffleOnReturn,
    String? nickname,
    int? avatarColor,
  }) =>
      Settings(
        dailyLimit: dailyLimit ?? this.dailyLimit,
        storiesPerDay: storiesPerDay ?? this.storiesPerDay,
        dateWindow: dateWindow ?? this.dateWindow,
        rangeStart: rangeStart ?? this.rangeStart,
        rangeEnd: rangeEnd ?? this.rangeEnd,
        anchorDate: anchorDate ?? this.anchorDate,
        themeMode: themeMode ?? this.themeMode,
        autoplay: autoplay ?? this.autoplay,
        soundOnByDefault: soundOnByDefault ?? this.soundOnByDefault,
        reshuffleOnReturn: reshuffleOnReturn ?? this.reshuffleOnReturn,
        nickname: nickname ?? this.nickname,
        avatarColor: avatarColor ?? this.avatarColor,
      );

  /// Whether a story published at [published] falls inside the date window.
  bool admits(DateTime? published, DateTime now) {
    if (dailyLimit != DailyLimit.dateRange || dateWindow == DateWindow.anyTime) return true;
    if (published == null) return false;
    final local = published.toLocal();
    final anchor = anchorDate ?? now;
    switch (dateWindow) {
      case DateWindow.past24Hours:
        return now.difference(local) <= const Duration(hours: 24);
      case DateWindow.pastMonth:
        return now.difference(local) <= const Duration(days: 31);
      case DateWindow.pastSixMonths:
        return now.difference(local) <= const Duration(days: 183);
      case DateWindow.pastYear:
        return now.difference(local) <= const Duration(days: 366);
      case DateWindow.anyTime:
        return true;
      case DateWindow.customRange:
        final start = rangeStart ?? DateTime(1900);
        final end = (rangeEnd ?? now).add(const Duration(days: 1));
        return !local.isBefore(start) && local.isBefore(end);
      case DateWindow.specificDate:
        return DateUtils.isSameDay(local, anchor);
      case DateWindow.specificMonth:
        return local.year == anchor.year && local.month == anchor.month;
      case DateWindow.specificYear:
        return local.year == anchor.year;
    }
  }

  factory Settings.fromJson(Map<String, dynamic> json) {
    T byName<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.firstWhere((value) => value.name == name, orElse: () => fallback);
    DateTime? date(Object? value) => value is String ? DateTime.tryParse(value) : null;
    const defaults = Settings();
    return Settings(
      dailyLimit: byName(DailyLimit.values, json['dailyLimit'], defaults.dailyLimit),
      storiesPerDay: json['storiesPerDay'] as int? ?? defaults.storiesPerDay,
      dateWindow: byName(DateWindow.values, json['dateWindow'], defaults.dateWindow),
      rangeStart: date(json['rangeStart']),
      rangeEnd: date(json['rangeEnd']),
      anchorDate: date(json['anchorDate']),
      themeMode: byName(ThemeMode.values, json['themeMode'], defaults.themeMode),
      autoplay: json['autoplay'] as bool? ?? defaults.autoplay,
      soundOnByDefault: json['soundOnByDefault'] as bool? ?? defaults.soundOnByDefault,
      reshuffleOnReturn: json['reshuffleOnReturn'] as bool? ?? defaults.reshuffleOnReturn,
      nickname: json['nickname'] as String? ?? defaults.nickname,
      avatarColor: json['avatarColor'] as int? ?? defaults.avatarColor,
    );
  }

  Map<String, dynamic> toJson() => {
        'dailyLimit': dailyLimit.name,
        'storiesPerDay': storiesPerDay,
        'dateWindow': dateWindow.name,
        if (rangeStart != null) 'rangeStart': rangeStart!.toIso8601String(),
        if (rangeEnd != null) 'rangeEnd': rangeEnd!.toIso8601String(),
        if (anchorDate != null) 'anchorDate': anchorDate!.toIso8601String(),
        'themeMode': themeMode.name,
        'autoplay': autoplay,
        'soundOnByDefault': soundOnByDefault,
        'reshuffleOnReturn': reshuffleOnReturn,
        'nickname': nickname,
        'avatarColor': avatarColor,
      };
}
