import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

import '../engine/final_link_parser.dart';
import '../engine/media_meeting_engine.dart';
import '../engine/meeting_engine.dart';
import '../engine/meeting_screen.dart';
import 'qriib_meeting_configuration.dart';
import 'qriib_meeting_session.dart';
import 'qriib_meet_exception.dart';

/// Entry point for the meeting experience.
class QriibMeetings {
  QriibMeetings({MeetingEngine? engine})
      : _engine = engine ?? const MediaMeetingEngine();

  final MeetingEngine _engine;

  /// Joins a meeting from a fresh V.cloud final link.
  ///
  /// The optional user display values are reserved for the meeting surface.
  /// Resolve stored preferences in the consuming application before calling.
  Future<void> join({
    required BuildContext context,
    required String finalLink,
    String? userName,
    String? userImage,
    QriibMeetingConfiguration? configuration,
    VoidCallback? onDisconnected,
  }) async {
    final credentials = const FinalLinkParser().parse(finalLink);
    final permissions =
        await <Permission>[Permission.camera, Permission.microphone].request();
    if (permissions.values.any((status) => !status.isGranted)) {
      throw const QriibMeetException(
        'Camera and microphone permissions are required to join a meeting.',
      );
    }
    final engineSession = await _engine.connect(credentials);
    if (!context.mounted) {
      await engineSession.leave();
      return;
    }
    final session = createQriibMeetingSession(engineSession);
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => QriibMeetingView(
          session: session,
          configuration: configuration ?? const QriibMeetingConfiguration(),
        ),
        fullscreenDialog: true,
      ),
    );
    onDisconnected?.call();
  }
}
