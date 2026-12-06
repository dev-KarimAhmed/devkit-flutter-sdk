// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// /// The meeting fields a room endpoint must return before the test app can open
// /// the embedded Qriib video experience.
// class MeetingDetails {
//   const MeetingDetails({required this.finalLink, this.roomId});

//   final String finalLink;
//   final String? roomId;
// }

// /// A readable endpoint error for a response that cannot open a meeting.
// class MeetingLinkMissingException extends QriibMeetException {
//   const MeetingLinkMissingException()
//     : super('The room response has no meeting link.');
// }

// /// Reads a meeting link from a room response.
// ///
// /// Room APIs may return `room_id` directly or wrap the values inside `data`.
// /// [fallbackRoomId] preserves the ID typed by the tester for join/start calls.
// MeetingDetails meetingDetailsFromResponse(
//   Map<String, dynamic> response, {
//   String? fallbackRoomId,
// }) {
//   final payload = response['data'] is Map
//       ? Map<String, dynamic>.from(response['data'] as Map)
//       : response;
//   final finalLink = payload['final_link'];
//   if (finalLink is! String || finalLink.trim().isEmpty) {
//     throw const MeetingLinkMissingException();
//   }
//   final responseRoomId = payload['room_id'] ?? payload['id'];
//   final roomId = responseRoomId is String && responseRoomId.trim().isNotEmpty
//       ? responseRoomId.trim()
//       : fallbackRoomId?.trim();
//   return MeetingDetails(finalLink: finalLink.trim(), roomId: roomId);
// }

// /// Opens the public Qriib meeting UI from a successful room endpoint response.
// Future<void> openMeetingFromResponse({
//   required BuildContext context,
//   required QriibMeetClient client,
//   required Map<String, dynamic> response,
//   String? fallbackRoomId,
//   String? userName,
// }) async {
//   final details = meetingDetailsFromResponse(
//     response,
//     fallbackRoomId: fallbackRoomId,
//   );
//   await client.meetings.join(
//     context: context,
//     finalLink: details.finalLink,
//     roomId: details.roomId,
//     userName: userName,
//   );
// }

// /// Opens the public Qriib meeting UI from a manually pasted link.
// Future<void> openMeetingFromDetails({
//   required BuildContext context,
//   required QriibMeetClient client,
//   required String finalLink,
//   String? roomId,
//   String? userName,
// }) => client.meetings.join(
//   context: context,
//   finalLink: finalLink.trim(),
//   roomId: roomId?.trim(),
//   userName: userName?.trim(),
// );
