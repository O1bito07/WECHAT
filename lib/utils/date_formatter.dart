/// Formats timestamps for conversation previews and chat bubbles.
class DateFormatter {
  DateFormatter._();

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Returns a 12-hour clock time string such as `2:05 PM`.
  static String formatTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final hour24 = local.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }

  /// Returns a compact timestamp for the dashboard conversation list.
  static String formatChatListTime(DateTime? dateTime, {DateTime? now}) {
    if (dateTime == null) return '';
    final local = dateTime.toLocal();
    final current = (now ?? DateTime.now()).toLocal();

    final today = DateTime(current.year, current.month, current.day);
    final date = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(date).inDays;

    if (diffDays == 0) {
      return formatTime(local);
    }
    if (diffDays == 1) {
      return 'Yesterday';
    }
    if (local.year == current.year) {
      return '${local.day} ${_months[local.month - 1]}';
    }
    return '${local.day}/${local.month}/${local.year}';
  }

  /// Returns a readable date separator label for message groups.
  static String formatDayHeader(DateTime dateTime, {DateTime? now}) {
    final local = dateTime.toLocal();
    final current = (now ?? DateTime.now()).toLocal();
    final today = DateTime(current.year, current.month, current.day);
    final date = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(date).inDays;

    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Yesterday';
    return '${local.day} ${_months[local.month - 1]} ${local.year}';
  }
}
