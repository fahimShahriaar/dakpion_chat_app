import 'package:flutter/material.dart';
import 'app_exceptions.dart';

class ErrorHandler {
  ErrorHandler._();

  /// Show a user-friendly snackbar error.
  static void showError(BuildContext context, Object error) {
    final message = _extractMessage(error);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating, backgroundColor: Theme.of(context).colorScheme.error, duration: const Duration(seconds: 4)));
  }

  static String _extractMessage(Object error) {
    if (error is AppException) return error.message;
    return 'Something went wrong. Please try again.';
  }
}
