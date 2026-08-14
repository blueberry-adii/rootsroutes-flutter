import 'package:flutter/material.dart';

import 'api_exception.dart';

/// Central mapper from backend error codes / network failures to human copy.
/// Used by any screen that catches an [ApiException] and wants a message
/// to render — never surface raw JSON or Dio exceptions to the user.
String friendlyError(Object? e, {String? fallback}) {
  if (e is ApiException) {
    switch (e.code) {
      case 'INVALID_PHONE':
        return 'Phone must be in E.164 format (e.g. +919876543210).';
      case 'EMAIL_ALREADY_EXISTS':
        return 'An account with this email already exists.';
      case 'VALIDATION_ERROR':
        return e.message;
      case 'UNAUTHORIZED':
      case 'TOKEN_EXPIRED':
        return 'Your session expired. Please sign in again.';
      case 'RESOURCE_NOT_FOUND':
        return 'We couldn\'t find what you were looking for.';
      case 'FORBIDDEN':
        return 'You don\'t have access to that.';
      case 'TIMEOUT':
        return 'The server took too long to respond. Try again.';
      case 'NETWORK_ERROR':
        return 'You appear to be offline. Try again once you\'re connected.';
    }
    if (e.statusCode == 500) {
      return 'Something went wrong on our side. Please try again.';
    }
    // Fallback: use backend's human message.
    if (e.message.isNotEmpty) return e.message;
  }
  return fallback ?? 'Something went wrong. Please try again.';
}

/// Show a SnackBar with a friendly translation of [error] and an optional
/// "Retry" action.
void showFriendlyError(
  BuildContext context,
  Object? error, {
  VoidCallback? onRetry,
  String? fallback,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(friendlyError(error, fallback: fallback)),
      action: onRetry == null
          ? null
          : SnackBarAction(label: 'Retry', onPressed: onRetry),
    ),
  );
}
