import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DateHelper {
  const DateHelper._();

  static String friendlyDateTime(DateTime? dt, {String locale = 'en'}) {
    if (dt == null) return '--';
    return DateFormat('dd MMM yyyy, hh:mm a', locale).format(dt);
  }

  static String friendlyDate(DateTime? dt, {String locale = 'en'}) {
    if (dt == null) return '--';
    return DateFormat('dd MMM yyyy', locale).format(dt);
  }

  static String relativeCountdown(DateTime dt, {DateTime? from}) {
    final now = from ?? DateTime.now();
    final diff = dt.difference(now);

    if (diff.isNegative) {
      final past = now.difference(dt);
      if (past.inMinutes < 60) return '${past.inMinutes}m overdue';
      if (past.inHours < 24) return '${past.inHours}h overdue';
      return '${past.inDays}d overdue';
    }

    if (diff.inMinutes < 60) return 'in ${diff.inMinutes}m';
    if (diff.inHours < 24) return 'in ${diff.inHours}h';
    return 'in ${diff.inDays}d';
  }

  static String dateKey(DateTime dt) {
    return DateFormat('yyyy-MM-dd').format(dt);
  }

  static TimeOfDay parseTime(String value, {TimeOfDay fallback = const TimeOfDay(hour: 8, minute: 0)}) {
    final parts = value.split(':');
    if (parts.length != 2) return fallback;
    final h = int.tryParse(parts.first);
    final m = int.tryParse(parts.last);
    if (h == null || m == null) return fallback;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  static String timeToString(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
