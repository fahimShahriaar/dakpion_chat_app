import 'package:intl/intl.dart';

class AppDateUtils {
  AppDateUtils._();

  static String formatMessageTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (_isSameDay(date, now)) return DateFormat.jm().format(date);
    if (_isSameDay(date, now.subtract(const Duration(days: 1)))) {
      return 'Yesterday';
    }
    if (diff.inDays < 7) return DateFormat.E().format(date);
    if (date.year == now.year) return DateFormat('MMM d').format(date);
    return DateFormat('MMM d, y').format(date);
  }

  static String formatChatListTime(DateTime date) {
    final now = DateTime.now();
    if (_isSameDay(date, now)) return DateFormat.jm().format(date);
    if (_isSameDay(date, now.subtract(const Duration(days: 1)))) {
      return 'Yesterday';
    }
    if (now.difference(date).inDays < 7) return DateFormat.E().format(date);
    return DateFormat('MM/dd/yy').format(date);
  }

  static String formatCallDuration(Duration duration) {
    final h = duration.inHours;
    final m = duration.inMinutes.remainder(60);
    final s = duration.inSeconds.remainder(60);
    if (h > 0) return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
