import 'dart:async';

/// How long we wait for the Firestore server to confirm a save.
const firestoreSaveTimeout = Duration(seconds: 10);

/// Why a save failed, in plain words.
String describeSaveReason(Object error) {
  if (error is TimeoutException) {
    return 'the server did not answer. Check your internet and that the '
        'Firestore database is created in Firebase.';
  }
  final text = error.toString().toLowerCase();
  if (text.contains('permission-denied') || text.contains('permission_denied')) {
    return 'Firestore blocked this save (permission denied). '
        'Check the Rules tab in Firebase.';
  }
  if (text.contains('not-found') || text.contains('not_found')) {
    return 'the Firestore database was not found. '
        'Create it in Firebase > Firestore Database.';
  }
  if (text.contains('unavailable')) {
    return 'the server is not reachable. Check your internet.';
  }
  return '$error';
}

/// The message to show when a save fails.
/// Our own messages (thrown as StateError) are shown as they are.
String describeSaveError(Object error) {
  if (error is StateError) return error.message;
  return 'NOT SAVED: ${describeSaveReason(error)}';
}