import '../meetings/qriib_meeting_events.dart';
import 'qriib_service_connection.dart';

/// Poll service events and commands. Results arrive asynchronously as events;
/// the service remains responsible for authorization and input validation.
class QriibPollsClient {
  QriibPollsClient(
      {required QriibServiceConfiguration configuration,
      void Function(QriibMeetingEvent)? onEvent,
      QriibServiceTransportFactory? transportFactory})
      : _events = MeetingEventHub(onEvent) {
    _connection = ServiceConnection(
        configuration: configuration,
        channel: QriibEventChannel.polls,
        eventNames: eventNames,
        onData: (_, __) {},
        onEvent: _events.add,
        transportFactory: transportFactory);
  }
  static const eventNames = [
    'polls',
    'new-poll',
    'new-answer',
    'poll',
    'poll-ended',
    'poll-published',
    'poll-deleted'
  ];
  final MeetingEventHub _events;
  late final ServiceConnection _connection;
  Stream<QriibMeetingEvent> get events => _events.stream;
  Future<void> connect() => _connection.connect();
  void renewToken() => _connection.renewToken();
  void send(String command, Map<String, Object?> data) {
    if (!const [
      'create-poll',
      'create-answer',
      'end-poll',
      'publish-poll',
      'delete-poll',
      'read-poll'
    ].contains(command)) {
      throw ArgumentError.value(command, 'command', 'Unknown poll command');
    }
    _connection.send(command, data);
  }

  void dispose() {
    _connection.dispose();
    _events.close();
  }
}
