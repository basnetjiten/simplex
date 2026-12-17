/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'package:logger/logger.dart';

import 'log_output.dart';

/// Static logging helpers used across the package.
///
/// Assign [logger] to change where logs go or how they look, for example a
/// quieter printer in release builds or a test [LogOutput] that records
/// lines. [defaultLogger] builds the original pretty-printed logger.
class SimplexAppLogger {
  /// The logger every helper writes to.
  static Logger logger = defaultLogger();

  /// A [Logger] with a [PrettyPrinter] that writes through [AppLogOutput].
  static Logger defaultLogger() => Logger(
    output: AppLogOutput(),
    printer: PrettyPrinter(dateTimeFormat: DateTimeFormat.dateAndTime),
  );

  static void logAppError(dynamic error, StackTrace stackTrace) => logger.log(
    Level.fatal,
    ':::APP_ERROR:: $error :::StackTrace:::$stackTrace',
  );

  static void logError({required dynamic error}) => logger.e(error);

  static void logInfo({required dynamic info}) => logger.i(info);

  static void logDebug({required dynamic info}) => logger.d(info);

  static void logFatal({required dynamic info}) => logger.f(info);
}
