import 'dart:convert';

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
    expect(
      find.byKey(const Key('quick-room-moderator-id-input')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('quick-room-max-participants-input')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('quick-room-empty-timeout-input')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('quick-room-duration-input')), findsOneWidget);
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
    final client = VCloudClient(
      dio: dio,
      organization: const VCloudOrganizationCredentials(
        apiKey: 'organization-key',
        secretKey: 'organization-secret',
      ),
      project: const VCloudProjectCredentials(
        apiKey: 'project-key',
        secretKey: 'project-secret',
      ),
    );
    addTearDown(client.close);

    await tester.pumpWidget(VCloudTestApp(client: client));
    await tester.enterText(
      find.byKey(const Key('quick-room-moderator-id-input')),
      'moderator-1',
    );
    await tester.enterText(
      find.byKey(const Key('quick-room-max-participants-input')),
      '20',
    );
    await tester.enterText(
      find.byKey(const Key('quick-room-empty-timeout-input')),
      '1000',
    );
    await tester.enterText(
      find.byKey(const Key('quick-room-duration-input')),
      '10',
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
    expect(calls.first.headers['key'], 'organization-key');
    expect(
      calls.skip(1).every((call) => call.headers['key'] == 'project-key'),
      isTrue,
    );
    const scheduledRoomPaths = <String>{
      '/api/v4/rooms/create_schedule_audio_room',
      '/api/v4/rooms/create_schedule_video_room',
    };
    for (final call in calls.where(
      (call) => scheduledRoomPaths.contains(call.uri.path),
    )) {
      final body = jsonDecode(call.data as String) as Map<String, dynamic>;
      expect(body['max_participants'], 10);
      expect(body['empty_timeout'], 300);
    }
    const quickRoomPaths = <String>{
      '/api/v4/rooms/create_quick_audio_room',
      '/api/v4/rooms/create_quick_video_room',
    };
    for (final call in calls.where(
      (call) => quickRoomPaths.contains(call.uri.path),
    )) {
      final body = jsonDecode(call.data as String) as Map<String, dynamic>;
      expect(body['moderator_id'], 'moderator-1');
      expect(body['max_participants'], '20');
      expect(body['empty_timeout'], '1000');
      expect(
        body['metadata'],
        containsPair('room_features', <String, dynamic>{'room_duration': 10}),
      );
    }
  });

  testWidgets('displays a typed V4 validation error', (tester) async {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.reject(
            DioException(
              requestOptions: options,
              response: Response<dynamic>(
                requestOptions: options,
                statusCode: 400,
                data: <String, dynamic>{'message': 'invalid request'},
              ),
              type: DioExceptionType.badResponse,
            ),
          ),
        ),
      );
    final client = VCloudClient(
      dio: dio,
      organization: const VCloudOrganizationCredentials(
        apiKey: 'organization-key',
        secretKey: 'organization-secret',
      ),
      project: const VCloudProjectCredentials(
        apiKey: 'project-key',
        secretKey: 'project-secret',
      ),
    );
    addTearDown(client.close);

    await tester.pumpWidget(VCloudTestApp(client: client));
    final createProject = find.widgetWithText(ElevatedButton, 'Create Project');
    await tester.ensureVisible(createProject);
    await tester.tap(createProject);
    await tester.pumpAndSettle();

    expect(find.textContaining('ValidationError: '), findsOneWidget);
    expect(find.textContaining('invalid request'), findsOneWidget);
  });
}
