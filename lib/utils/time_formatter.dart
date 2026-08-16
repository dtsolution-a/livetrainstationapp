class TimeFormatter {
  /// Converts a 24-hour time string (e.g., "16:25") or an ISO string to a 12-hour AM/PM string (e.g., "4:25 PM").
  static String format12Hour(String timeStr) {
    if (timeStr.isEmpty) return timeStr;
    
    try {
      // Check if it's an ISO string by trying to parse it as DateTime
      if (timeStr.contains('T') || timeStr.contains('-')) {
        final dt = DateTime.parse(timeStr).toLocal();
        final h = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
        final m = dt.minute.toString().padLeft(2, '0');
        final ampm = dt.hour >= 12 ? 'PM' : 'AM';
        return '$h:$m $ampm';
      }

      // Fallback for "HH:mm" format
      if (timeStr.contains(':')) {
        final parts = timeStr.split(':');
        int hour = int.parse(parts[0].trim());
        final String minute = parts[1].trim();
        
        final String amPm = hour >= 12 ? 'PM' : 'AM';
        
        hour = hour % 12;
        if (hour == 0) hour = 12; // Midnight (0) or Noon (12) becomes 12
        
        return '$hour:$minute $amPm';
      }
      
      return timeStr;
    } catch (e) {
      // If parsing fails, just return the original string
      return timeStr;
    }
  }
}
