import '../http/qriib_api_transport.dart';

/// Analytics API entry point.
class QriibAnalytics {
  const QriibAnalytics(this._transport);

  final QriibApiTransport _transport;

  /// Returns the analytics payload for [roomId].
  Future<Map<String, dynamic>> getAnalytics({required String roomId}) =>
      _transport.request(
        scope: QriibCredentialScope.project,
        method: 'GET',
        path: '/analytics/get_analytics',
        queryParameters: {'room_id': roomId},
        signed: false,
      );
}
