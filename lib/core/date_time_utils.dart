import 'package:intl/intl.dart';

class DateTimeUtils {
  static final _documentFormat = DateFormat('yyyyMMdd');
  static final _displayFormat = DateFormat('yyyy-MM-dd HH:mm');
  static final _fileFormat = DateFormat('yyyyMMdd_HHmmss');

  static String documentDateKey(DateTime value) =>
      _documentFormat.format(value);

  static String display(DateTime? value) =>
      value == null ? '' : _displayFormat.format(value);

  static String fileTimestamp(DateTime value) => _fileFormat.format(value);
}
