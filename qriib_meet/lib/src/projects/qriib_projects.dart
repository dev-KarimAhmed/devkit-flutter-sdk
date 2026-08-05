import '../http/qriib_api_transport.dart';
import '../meetings/qriib_meet_exception.dart';

/// Project-management API entry point.
class QriibProjects {
  const QriibProjects(this._transport);

  final QriibApiTransport _transport;

  /// Creates a project for [organizationId].
  Future<Map<String, dynamic>> createProject({
    required String organizationId,
    required String projectName,
  }) =>
      _transport.request(
        scope: QriibCredentialScope.organization,
        method: 'POST',
        path: '/projects/create_project',
        data: {
          'organization_id': organizationId,
          'project_name': projectName,
        },
      );

  /// Returns one project by [projectId].
  Future<Map<String, dynamic>> getProject({required String projectId}) =>
      _request('GET', '/projects/get_project',
          query: {'project_id': projectId});

  /// Returns projects belonging to [organizationId].
  Future<Map<String, dynamic>> getProjects({required String organizationId}) =>
      _request(
        'GET',
        '/projects/get_projects',
        query: {'organization_id': organizationId},
      );

  /// Updates the documented optional settings for [projectId].
  Future<Map<String, dynamic>> updateProject({
    required String projectId,
    bool? defaultProject,
    String? webhookUrl,
    String? logoutUrl,
    List<Map<String, dynamic>>? roomFeatures,
    Map<String, dynamic>? defaultLockSettings,
  }) async {
    final updates = <String, dynamic>{
      if (defaultProject != null) 'default_project': defaultProject,
      if (webhookUrl != null) 'webhook_url': webhookUrl,
      if (logoutUrl != null) 'logout_url': logoutUrl,
      if (roomFeatures != null) 'room_features': roomFeatures,
      if (defaultLockSettings != null)
        'default_lock_settings': defaultLockSettings,
    };
    if (updates.isEmpty) {
      throw const QriibMeetException(
          'Provide at least one project update field.');
    }
    return _request('PUT', '/projects/update_project/$projectId',
        data: updates);
  }

  /// Changes [projectId] to [status].
  Future<Map<String, dynamic>> updateProjectStatus({
    required String projectId,
    required QriibProjectStatus status,
  }) =>
      _request(
        'PUT',
        '/projects/update_project_status',
        query: {'project_id': projectId},
        data: {'status': status.name},
      );

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? data,
  }) =>
      _transport.request(
        scope: QriibCredentialScope.organization,
        method: method,
        path: path,
        queryParameters: query,
        data: data,
      );
}

/// Values accepted by the project-status API.
enum QriibProjectStatus { active, inactive }
