import 'package:flutter/widgets.dart';

bool isCompact(BuildContext context) => MediaQuery.sizeOf(context).width < 600;

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Labels for times, relative to [now]. [offset] replaces the time zone of
/// the device.
final class TimeFormat {
  const TimeFormat(this.now, {this.offset});

  final DateTime now;
  final Duration? offset;

  DateTime _local(DateTime time) => switch (offset) {
    null => time.toLocal(),
    final offset => time.toUtc().add(offset),
  };

  static DateTime _date(DateTime local) =>
      DateTime.utc(local.year, local.month, local.day);

  int _daysAgo(DateTime time) =>
      _date(_local(now)).difference(_date(_local(time))).inDays;

  static String _two(int value) => value.toString().padLeft(2, '0');

  /// Such as "2 min ago" or "Yesterday".
  String ago(DateTime time) {
    final age = now.difference(time);
    if (age.inMinutes < 1) return 'Just now';
    if (age.inHours < 1) return '${age.inMinutes} min ago';
    if (age.inHours < 24) return '${age.inHours} h ago';
    final days = _daysAgo(time);
    if (days <= 1) return 'Yesterday';
    if (days < 30) return '$days days ago';
    return date(time);
  }

  /// Heading for a group of entries.
  String day(DateTime time) => switch (_daysAgo(time)) {
    <= 0 => 'Today',
    1 => 'Yesterday',
    _ => date(time),
  };

  String date(DateTime time) {
    final local = _local(time);
    return '${_months[local.month - 1]} ${local.day}, ${local.year}';
  }

  /// Relative for today, otherwise the time of day.
  String entry(DateTime time) => _daysAgo(time) <= 0 ? ago(time) : clock(time);

  /// Such as "2:14 PM".
  String clock(DateTime time) {
    final local = _local(time);
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    return '$hour:${_two(local.minute)} ${local.hour < 12 ? 'AM' : 'PM'}';
  }

  /// Such as "14:05".
  String hour(DateTime time) {
    final local = _local(time);
    return '${_two(local.hour)}:${_two(local.minute)}';
  }

  /// Such as "14:05:09".
  String log(DateTime time) => '${hour(time)}:${_two(_local(time).second)}';
}

String formatDuration(Duration duration) {
  final seconds = duration.inSeconds;
  return seconds < 60 ? '${seconds}s' : '${seconds ~/ 60}m ${seconds % 60}s';
}

String plural(int count, String noun) => '$count $noun${count == 1 ? '' : 's'}';
