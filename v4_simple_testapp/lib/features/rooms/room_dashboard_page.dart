// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';
// import 'package:v4_simple_testapp/features/analytics/get_analytics_page.dart';
// import 'package:v4_simple_testapp/features/projects/create_project_page.dart';
// import 'package:v4_simple_testapp/features/projects/get_project_page.dart';
// import 'package:v4_simple_testapp/features/projects/get_projects_page.dart';
// import 'package:v4_simple_testapp/features/projects/update_project_page.dart';
// import 'package:v4_simple_testapp/features/projects/update_project_status_page.dart';
// import 'package:v4_simple_testapp/features/recordings/get_record_page.dart';
// import 'package:v4_simple_testapp/features/recordings/get_recording_link_page.dart';
// import 'package:v4_simple_testapp/features/recordings/get_records_page.dart';

// import '../meetings/open_video_meeting_page.dart';
// import '../meetings/customized_video_meeting_page.dart';

// import 'create_invitation_link_page.dart';
// import 'create_quick_audio_room_page.dart';
// import 'create_quick_video_room_page.dart';
// import 'create_scheduled_audio_room_page.dart';
// import 'create_scheduled_video_room_page.dart';
// import 'end_room_page.dart';
// import 'fetch_past_rooms_page.dart';
// import 'get_active_room_info_page.dart';
// import 'get_active_rooms_info_page.dart';
// import 'get_room_status_page.dart';
// import 'join_room_page.dart';
// import 'start_scheduled_room_page.dart';

// class DashboardPage extends StatelessWidget {
//   const DashboardPage({required this.client, super.key});

//   final QriibMeetClient client;

//   @override
//   Widget build(BuildContext context) => Scaffold(
//     appBar: AppBar(
//       title: const Text('Qriib API playground'),
//       actions: const [
//         Padding(
//           padding: EdgeInsets.only(right: 20),
//           child: Icon(Icons.bolt_rounded, color: Color(0xFFAFA2FF)),
//         ),
//       ],
//     ),
//     body: SafeArea(
//       child: ListView(
//         padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
//         children: [
//           const _DashboardHero(),
//           const SizedBox(height: 28),
//           _EndpointSection(
//             title: 'Video meeting',
//             subtitle: 'Open and inspect the embedded Qriib meeting experience.',
//             cards: [
//               _EndpointCardData(
//                 title: 'Open video meeting',
//                 description:
//                     'Paste a final link to test camera, mic, and participants.',
//                 icon: Icons.video_call_rounded,
//                 page: OpenVideoMeetingPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Customized video meeting',
//                 description:
//                     'Open a meeting with Qriib colors and custom UI slots.',
//                 icon: Icons.tune_rounded,
//                 page: CustomizedVideoMeetingPage(client: client),
//               ),
//             ],
//           ),
//           const SizedBox(height: 28),
//           _EndpointSection(
//             title: 'Create rooms',
//             subtitle: 'Create a room or generate an invitation.',
//             cards: [
//               _EndpointCardData(
//                 title: 'Create invitation link',
//                 description: 'Generate a shareable link for an existing room.',
//                 icon: Icons.link_rounded,
//                 page: CreateInvitationLinkPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Create quick audio room',
//                 description: 'Start an audio room immediately.',
//                 icon: Icons.graphic_eq_rounded,
//                 page: CreateQuickAudioRoomPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Create quick video room',
//                 description: 'Start a video room and open the meeting.',
//                 icon: Icons.videocam_rounded,
//                 page: CreateQuickVideoRoomPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Create scheduled audio room',
//                 description: 'Schedule an audio room for later.',
//                 icon: Icons.schedule_rounded,
//                 page: CreateScheduledAudioRoomPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Create scheduled video room',
//                 description: 'Schedule a video room for later.',
//                 icon: Icons.video_camera_front_rounded,
//                 page: CreateScheduledVideoRoomPage(client: client),
//               ),
//             ],
//           ),
//           const SizedBox(height: 28),
//           _EndpointSection(
//             title: 'Manage a room',
//             subtitle: 'Control a known room and its participants.',
//             cards: [
//               _EndpointCardData(
//                 title: 'Join room',
//                 description: 'Add a named user to a room.',
//                 icon: Icons.login_rounded,
//                 page: JoinRoomPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Start scheduled room',
//                 description: 'Start a scheduled room now.',
//                 icon: Icons.play_circle_rounded,
//                 page: StartScheduledRoomPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'End room',
//                 description: 'End an active room by ID.',
//                 icon: Icons.stop_circle_rounded,
//                 page: EndRoomPage(client: client),
//               ),
//             ],
//           ),
//           const SizedBox(height: 28),
//           _EndpointSection(
//             title: 'Inspect rooms',
//             subtitle: 'Read current state, history, and room status.',
//             cards: [
//               _EndpointCardData(
//                 title: 'Fetch past rooms',
//                 description: 'List completed rooms with pagination.',
//                 icon: Icons.history_rounded,
//                 page: FetchPastRoomsPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Get active room info',
//                 description: 'Read one active room.',
//                 icon: Icons.info_outline_rounded,
//                 page: GetActiveRoomInfoPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Get active rooms info',
//                 description: 'List all active rooms.',
//                 icon: Icons.groups_rounded,
//                 page: GetActiveRoomsInfoPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Get room status',
//                 description: 'Check a room’s current state.',
//                 icon: Icons.radar_rounded,
//                 page: GetRoomStatusPage(client: client),
//               ),
//             ],
//           ),
//           const SizedBox(height: 28),
//           _EndpointSection(
//             title: 'Analytics',
//             subtitle: 'Inspect activity and metrics for a room.',
//             cards: [
//               _EndpointCardData(
//                 title: 'Get analytics',
//                 description: 'Read the analytics payload for a room.',
//                 icon: Icons.insights_rounded,
//                 page: GetAnalyticsPage(client: client),
//               ),
//             ],
//           ),
//           const SizedBox(height: 28),
//           _EndpointSection(
//             title: 'Projects',
//             subtitle: 'Create, inspect, and update project configuration.',
//             cards: [
//               _EndpointCardData(
//                 title: 'Create project',
//                 description: 'Create a project in an organization.',
//                 icon: Icons.add_business_rounded,
//                 page: CreateProjectPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Get project',
//                 description: 'Read one project by its ID.',
//                 icon: Icons.business_center_outlined,
//                 page: GetProjectPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Get projects',
//                 description: 'List projects in an organization.',
//                 icon: Icons.account_tree_outlined,
//                 page: GetProjectsPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Update project',
//                 description: 'Send the documented project update request.',
//                 icon: Icons.edit_note_rounded,
//                 page: UpdateProjectPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Update project status',
//                 description: 'Activate or deactivate a project.',
//                 icon: Icons.toggle_on_outlined,
//                 page: UpdateProjectStatusPage(client: client),
//               ),
//             ],
//           ),
//           const SizedBox(height: 28),
//           _EndpointSection(
//             title: 'Recordings',
//             subtitle: 'Inspect recording payloads and playback links.',
//             cards: [
//               _EndpointCardData(
//                 title: 'Get record',
//                 description: 'Read a recording payload for a room.',
//                 icon: Icons.video_file_outlined,
//                 page: GetRecordPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Get recording link',
//                 description: 'Read a recording link by its ID.',
//                 icon: Icons.link_rounded,
//                 page: GetRecordingLinkPage(client: client),
//               ),
//               _EndpointCardData(
//                 title: 'Get records',
//                 description: 'List recordings for a project.',
//                 icon: Icons.video_library_outlined,
//                 page: GetRecordsPage(client: client),
//               ),
//             ],
//           ),
//         ],
//       ),
//     ),
//   );
// }

// class _DashboardHero extends StatelessWidget {
//   const _DashboardHero();

//   @override
//   Widget build(BuildContext context) => Container(
//     padding: const EdgeInsets.all(22),
//     decoration: BoxDecoration(
//       borderRadius: BorderRadius.circular(24),
//       gradient: const LinearGradient(
//         colors: [Color(0xFF342868), Color(0xFF171E36)],
//         begin: Alignment.topLeft,
//         end: Alignment.bottomRight,
//       ),
//     ),
//     child: const Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Icon(Icons.terminal_rounded, color: Color(0xFFD7D0FF), size: 30),
//         SizedBox(height: 16),
//         Text(
//           'Test every Qriib endpoint',
//           style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
//         ),
//         SizedBox(height: 8),
//         Text(
//           'Choose an endpoint, enter its inputs, and inspect the formatted API response.',
//         ),
//       ],
//     ),
//   );
// }

// class _EndpointSection extends StatelessWidget {
//   const _EndpointSection({
//     required this.title,
//     required this.subtitle,
//     required this.cards,
//   });

//   final String title;
//   final String subtitle;
//   final List<_EndpointCardData> cards;

//   @override
//   Widget build(BuildContext context) => Column(
//     crossAxisAlignment: CrossAxisAlignment.start,
//     children: [
//       Text(title, style: Theme.of(context).textTheme.titleLarge),
//       const SizedBox(height: 4),
//       Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
//       const SizedBox(height: 12),
//       ...cards.map(
//         (card) => Padding(
//           padding: const EdgeInsets.only(bottom: 10),
//           child: _EndpointCard(data: card),
//         ),
//       ),
//     ],
//   );
// }

// class _EndpointCardData {
//   const _EndpointCardData({
//     required this.title,
//     required this.description,
//     required this.icon,
//     required this.page,
//   });

//   final String title;
//   final String description;
//   final IconData icon;
//   final Widget page;
// }

// class _EndpointCard extends StatelessWidget {
//   const _EndpointCard({required this.data});

//   final _EndpointCardData data;

//   @override
//   Widget build(BuildContext context) => Material(
//     color: const Color(0xFF131927),
//     borderRadius: BorderRadius.circular(18),
//     child: InkWell(
//       borderRadius: BorderRadius.circular(18),
//       onTap: () => Navigator.of(
//         context,
//       ).push(MaterialPageRoute<void>(builder: (_) => data.page)),
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Row(
//           children: [
//             DecoratedBox(
//               decoration: BoxDecoration(
//                 color: const Color(0xFF29234A),
//                 borderRadius: BorderRadius.circular(14),
//               ),
//               child: Padding(
//                 padding: const EdgeInsets.all(11),
//                 child: Icon(data.icon, color: const Color(0xFFAFA2FF)),
//               ),
//             ),
//             const SizedBox(width: 14),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     data.title,
//                     style: const TextStyle(fontWeight: FontWeight.w600),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     data.description,
//                     style: Theme.of(context).textTheme.bodySmall,
//                   ),
//                 ],
//               ),
//             ),
//             const Icon(Icons.chevron_right_rounded),
//           ],
//         ),
//       ),
//     ),
//   );
// }
