/// A neutral error emitted by the meeting experience.
class QriibMeetException implements Exception {
  const QriibMeetException(this.message);

  final String message;

  @override
  String toString() => message;
}
