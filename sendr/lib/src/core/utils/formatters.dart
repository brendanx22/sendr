import 'package:intl/intl.dart';

/// Display formatters shared across onboarding and KYC screens.
abstract final class Formatters {
  static final _dayMonthYear = DateFormat('d MMMM y');
  static final _dayMonth = DateFormat('d MMM');
  static final _time = DateFormat('HH:mm');

  static String formatDate(DateTime date) => _dayMonthYear.format(date);

  static String formatShortDate(DateTime date) => _dayMonth.format(date);

  static String formatTime(DateTime time) => _time.format(time);

  /// MM:SS countdown text for resend/lock timers.
  static String formatCountdown(Duration duration) {
    final seconds = duration.inSeconds.clamp(0, 3599);
    final m = (seconds ~/ 60).toString();
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// Obscure all but the last [visible] characters.
  static String obscure(String value, {int visible = 2}) {
    if (value.length <= visible) return value;
    return '•' * (value.length - visible) +
        value.substring(value.length - visible);
  }
}
