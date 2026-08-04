/// A neutral error emitted by the meeting experience.
class QriibMeetException implements Exception {
  const QriibMeetException(this.message);

  final String message;

  const QriibMeetException.invalidMeetingLink()
      : message = 'The meeting link is invalid.';

  const QriibMeetException.expiredMeetingLink()
      : message = 'The meeting link has expired.';

  @override
  String toString() => message;
}

/// A meeting session could not be started or continued.
class QriibSessionException extends QriibMeetException {
  const QriibSessionException(super.message);
}

/// The meeting service could not be reached.
class QriibNetworkException extends QriibMeetException {
  const QriibNetworkException(super.message);
}
