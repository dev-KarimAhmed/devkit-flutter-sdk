import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vcloud/vcloud.dart';
import 'package:v4_simple_testapp/main.dart';

void main() {
  testWidgets('shows a control for every V4 REST and webhook operation', (
    tester,
  ) async {
    await tester.pumpWidget(const VCloudTestApp());

    expect(find.byType(ElevatedButton), findsNWidgets(25));
    expect(find.text('Create Project'), findsOneWidget);
    expect(find.text('Get Projects'), findsOneWidget);
    expect(find.text('Create Quick Video Room'), findsOneWidget);
    expect(find.text('End Room'), findsOneWidget);
    expect(find.text('Get Active Room Info'), findsOneWidget);
    expect(find.text('Get All Active Rooms'), findsOneWidget);
    expect(find.text('Get Recording Link'), findsOneWidget);
    expect(find.text('Get Analytics'), findsOneWidget);
    expect(find.text('Create Branding'), findsOneWidget);
    expect(find.text('Get Room Events'), findsOneWidget);
    expect(find.byKey(const Key('room-id-input')), findsOneWidget);
    expect(find.byKey(const Key('project-id-input')), findsOneWidget);
    expect(find.byKey(const Key('recording-id-input')), findsOneWidget);
    expect(find.byKey(const Key('room-name-input')), findsOneWidget);
  });

  testWidgets('runs every V4 endpoint action through the injected client', (
    tester,
  ) async {
    final calls = <RequestOptions>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            calls.add(options);
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 200,
                data: options.responseType == ResponseType.bytes
                    ? <int>[]
                    : <String, dynamic>{},
              ),
            );
          },
        ),
      );
    final client = VCloudClient.fromConfig(
      const VCloudConfig(apiKey: 'project-key', secretKey: 'project-secret'),
      dio: dio,
    );
    final organizationClient = VCloudClient.fromConfig(
      const VCloudConfig(
        apiKey: 'organization-key',
        secretKey: 'organization-secret',
      ),
      dio: dio,
    );
    addTearDown(client.close);
    addTearDown(organizationClient.close);

    await tester.pumpWidget(
      VCloudTestApp(client: client, organizationClient: organizationClient),
    );

    const labels = <String>[
      'Create Project',
      'Get Project',
      'Get Projects',
      'Update Project',
      'Update Project Status',
      'Create Invitation Link',
      'Create Quick Audio Room',
      'Create Quick Video Room',
      'Create Scheduled Audio Room',
      'Create Scheduled Video Room',
      'End Room',
      'Fetch Past Rooms',
      'Get Active Room Info',
      'Get All Active Rooms',
      'Join Room',
      'Get Room Status',
      'Start Scheduled Room',
      'Get Record',
      'Get Recording Link',
      'Get Records',
      'Get Analytics',
      'Create Branding',
      'Update Branding',
      'Get Room Events',
      'Post Room Events',
    ];

    for (final label in labels) {
      final button = find.widgetWithText(ElevatedButton, label);
      await tester.ensureVisible(button);
      await tester.tap(button, warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    expect(calls, hasLength(25));
    expect(
      calls.map((call) => call.uri.path),
      containsAll(<String>[
        '/api/v4/projects/create_project',
        '/api/v4/projects/get_project',
        '/api/v4/projects/get_projects',
        '/api/v4/projects/update_project_status',
        '/api/v4/rooms/create_invitation_link',
        '/api/v4/rooms/create_quick_audio_room',
        '/api/v4/rooms/create_quick_video_room',
        '/api/v4/rooms/create_schedule_audio_room',
        '/api/v4/rooms/create_schedule_video_room',
        '/api/v4/rooms/end_room',
        '/api/v4/rooms/fetch_past_rooms',
        '/api/v4/rooms/get_active_room_info',
        '/api/v4/rooms/get_active_rooms_info',
        '/api/v4/rooms/join_room',
        '/api/v4/rooms/room_status',
        '/api/v4/rooms/start_schedule_room',
        '/api/v4/recordings/get_record',
        '/api/v4/recordings/get_recording_link/YOUR_RECORDING_ID',
        '/api/v4/recordings/get_records',
        '/api/v4/analytics/get_analytics',
        '/api/v4/branding',
        '/api/v4/webhook/get_room_events/YOUR_EXISTING_ROOM_ID',
      ]),
    );
    expect(
      calls.map((call) => call.uri.path),
      contains(startsWith('/api/v4/projects/update_project/')),
    );
    expect(
      calls.take(5).every((call) => call.headers['key'] == 'organization-key'),
      isTrue,
    );
    expect(
      calls.skip(5).every((call) => call.headers['key'] == 'project-key'),
      isTrue,
    );
  });
}
