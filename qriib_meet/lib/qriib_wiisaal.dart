/// Room-management APIs and customizable Flutter meeting views for Qriib.
///
/// Create a [QriibMeetClient] with project credentials to use [QriibRooms]
/// and recording-enabled [QriibMeetings]. Room operations return response maps;
/// [finalLinkFromResponse] extracts a link for [QriibMeetings.join]. Joining
/// needs a mounted context with a navigator, platform media permissions, and a
/// fresh meeting link supplied by the service.
///
/// Customize the built-in UI with [QriibMeetingConfiguration], or use its
/// builders and [QriibMeetingSession] to render controls and participant tiles.
/// [QriibPreJoinConfiguration] optionally enables a local media preview.
/// Presentation flags do not replace media controls or permission handling.
/// Device selection and screen capture depend on platform and hardware.
///
/// Treat credentials and meeting links as sensitive. REST failures use
/// [QriibApiException]; link and meeting failures may use [QriibMeetException].
/// Close the client when its REST resources are no longer needed; this does not
/// leave an active meeting. A [QriibMeetingView] leaves its session on disposal.
library;

export 'src/meetings/qriib_meeting_events.dart'
    show
        QriibMeetingEvent,
        QriibToolMessageEvent,
        QriibToolMessageType,
        QriibEventChannel;
export 'src/services/qriib_service_connection.dart'
    show
        QriibServiceConfiguration,
        QriibServiceException,
        QriibServiceTransport,
        QriibServiceTransportFactory;
export 'src/services/qriib_polls.dart';

export 'src/core/qriib_api_exception.dart';
export 'src/core/qriib_credentials.dart';

export 'src/meetings/qriib_audio_device.dart';
export 'src/meetings/qriib_meet_exception.dart';
export 'src/meetings/qriib_meeting_link_helpers.dart';
export 'src/meetings/qriib_meetings.dart';
export 'src/meetings/qriib_prejoin_configuration.dart';
export 'src/meetings/qriib_prejoin_session.dart';
export 'src/recordings/qriib_recordings.dart';
export 'src/qriib_meet_client.dart';
export 'src/rooms/qriib_rooms.dart';
export 'src/rooms/qriib_room_models.dart';
export 'meeting_components.dart';
export 'src/meetings/meeting_view.dart' show QriibMeetingView;
export 'src/engine/prejoin_screen.dart' show QriibPreJoinView;
