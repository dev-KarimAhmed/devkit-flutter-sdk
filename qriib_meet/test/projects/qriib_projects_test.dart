import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/http/qriib_api_transport.dart';

void main() {
  test('creates a project with organization credentials and a signed body',
      () async {
    RequestOptions? captured;
    final projects = QriibProjects(_transport((options) => captured = options));

    await projects.createProject(
      organizationId: 'organization-1',
      projectName: 'Mobile',
    );

    expect(captured!.method, 'POST');
    expect(captured!.uri.path, '/api/v4/projects/create_project');
    expect(jsonDecode(captured!.data as String), {
      'organization_id': 'organization-1',
      'project_name': 'Mobile',
    });
    expect(captured!.headers['key'], 'organization-key');
    expect(captured!.headers['hash-signature'], isNotEmpty);
  });

  test('gets one project with its query identifier', () async {
    RequestOptions? captured;
    final projects = QriibProjects(_transport((options) => captured = options));

    await projects.getProject(projectId: 'project-1');

    expect(captured!.uri.path, '/api/v4/projects/get_project');
    expect(captured!.uri.queryParameters['project_id'], 'project-1');
    expect(captured!.headers['key'], 'organization-key');
    expect(captured!.headers['hash-signature'], isNotEmpty);
  });

  test('gets projects by organization identifier', () async {
    RequestOptions? captured;
    final projects = QriibProjects(_transport((options) => captured = options));

    await projects.getProjects(organizationId: 'organization-1');

    expect(captured!.uri.path, '/api/v4/projects/get_projects');
    expect(captured!.uri.queryParameters['organization_id'], 'organization-1');
    expect(captured!.headers['key'], 'organization-key');
    expect(captured!.headers['hash-signature'], isNotEmpty);
  });

  test('sends the documented empty update body', () async {
    RequestOptions? captured;
    final projects = QriibProjects(_transport((options) => captured = options));

    await projects.updateProject(projectId: 'project-1');

    expect(captured!.method, 'PUT');
    expect(captured!.uri.path, '/api/v4/projects/update_project/project-1');
    expect(captured!.data, '{}');
    expect(captured!.headers['key'], 'organization-key');
  });

  test('updates project status with a signed status body', () async {
    RequestOptions? captured;
    final projects = QriibProjects(_transport((options) => captured = options));

    await projects.updateProjectStatus(
      projectId: 'project-1',
      status: QriibProjectStatus.active,
    );

    expect(captured!.uri.path, '/api/v4/projects/update_project_status');
    expect(captured!.uri.queryParameters['project_id'], 'project-1');
    expect(jsonDecode(captured!.data as String), {'status': 'active'});
    expect(captured!.headers['key'], 'organization-key');
    expect(captured!.headers['hash-signature'], isNotEmpty);
  });
}

QriibApiTransport _transport(void Function(RequestOptions) capture) {
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capture(options);
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: const <String, dynamic>{},
            ),
          );
        },
      ),
    );
  return QriibApiTransport(
    dio: dio,
    baseUrl: 'https://api.example.test',
    organization: const QriibOrganizationCredentials(
      apiKey: 'organization-key',
      secretKey: 'organization-secret',
    ),
    project: const QriibProjectCredentials(
      apiKey: 'project-key',
      secretKey: 'project-secret',
    ),
  );
}
