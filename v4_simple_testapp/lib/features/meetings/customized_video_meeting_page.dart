// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../../ui/room_form_helpers.dart';

// /// Demonstrates the public Qriib meeting UI customization facade.
// ///
// /// This page intentionally uses only Qriib-owned state, widgets, and actions.
// /// A consuming app can replace these builders with its own branded widgets
// /// without receiving an implementation media room, track, or token.
// class CustomizedVideoMeetingPage extends StatefulWidget {
//   const CustomizedVideoMeetingPage({required this.client, super.key});

//   final QriibMeetClient client;

//   @override
//   State<CustomizedVideoMeetingPage> createState() =>
//       _CustomizedVideoMeetingPageState();
// }

// class _CustomizedVideoMeetingPageState
//     extends State<CustomizedVideoMeetingPage> {
//   static const _accentChoices = [
//     _AccentChoice('Violet', Color(0xff8B5CF6)),
//     _AccentChoice('Ocean', Color(0xff0EA5E9)),
//     _AccentChoice('Emerald', Color(0xff10B981)),
//     _AccentChoice('Rose', Color(0xffF43F5E)),
//   ];

//   final _finalLink = TextEditingController();
//   final _roomId = TextEditingController(text: Config.roomId);
//   final _userName = TextEditingController(text: 'Test user');
//   late _AccentChoice _accent = _accentChoices.first;
//   var _useCustomAppBar = true;
//   var _useCustomControls = true;
//   var _useCustomParticipantTiles = true;
//   var _useCustomParticipantsPanel = true;
//   var _useCustomLeaveDialog = true;
//   var _useCustomStates = true;
//   var _joining = false;

//   @override
//   void dispose() {
//     _finalLink.dispose();
//     _roomId.dispose();
//     _userName.dispose();
//     super.dispose();
//   }

//   Future<void> _openMeeting() async {
//     if (_joining) return;
//     setState(() => _joining = true);
//     try {
//       await widget.client.meetings.join(
//         context: context,
//         finalLink: requiredText(_finalLink, 'Final link'),
//         roomId: optionalText(_roomId),
//         userName: optionalText(_userName),
//         ui: _buildUiConfig(),
//       );
//     } on QriibMeetException catch (error) {
//       _showError(error.message);
//     } finally {
//       if (mounted) setState(() => _joining = false);
//     }
//   }

//   QriibMeetingUiConfig _buildUiConfig() => QriibMeetingUiConfig(
//     style: QriibMeetingStyle(
//       backgroundColor: const Color(0xff0B1020),
//       surfaceColor: const Color(0xff16213A),
//       accentColor: _accent.color,
//       dangerColor: const Color(0xffE5486D),
//       textStyle: const TextStyle(color: Colors.white),
//       appBar: const QriibMeetingAppBarStyle(backIcon: Icons.close_rounded),
//       controls: QriibMeetingControlsStyle(
//         microphone: QriibMeetingControlStyle(
//           enabledIcon: Icons.mic_none_rounded,
//           disabledIcon: Icons.mic_off_rounded,
//         ),
//         camera: QriibMeetingControlStyle(
//           enabledIcon: Icons.videocam_outlined,
//           disabledIcon: Icons.videocam_off_outlined,
//         ),
//         participants: const QriibMeetingControlStyle(
//           enabledIcon: Icons.people_alt_outlined,
//         ),
//         leave: const QriibMeetingControlStyle(
//           enabledIcon: Icons.phone_disabled_outlined,
//         ),
//       ),
//       participantTile: const QriibMeetingParticipantTileStyle(
//         borderRadius: BorderRadius.all(Radius.circular(24)),
//       ),
//     ),
//     controlIconBuilder: _controlIcon,
//     controlTooltipBuilder: _controlTooltip,
//     appBarBuilder: _useCustomAppBar ? _buildAppBar : null,
//     participantTileBuilder: _useCustomParticipantTiles
//         ? _buildParticipantTile
//         : null,
//     controlsBuilder: _useCustomControls ? _buildControls : null,
//     participantsSheetBuilder: _useCustomParticipantsPanel
//         ? _buildParticipantsSheet
//         : null,
//     leaveDialogBuilder: _useCustomLeaveDialog ? _buildLeaveDialog : null,
//     loadingBuilder: _useCustomStates ? _buildLoadingState : null,
//     errorBuilder: _useCustomStates ? _buildErrorState : null,
//     emptyVideoBuilder: _useCustomStates ? _buildEmptyVideoState : null,
//   );

//   Widget _controlIcon(
//     BuildContext context,
//     QriibMeetingControl control,
//     QriibMeetingState state,
//   ) => switch (control) {
//     QriibMeetingControl.microphone => Icon(
//       state.isMicrophoneEnabled ? Icons.mic_rounded : Icons.mic_off_rounded,
//     ),
//     QriibMeetingControl.camera => Icon(
//       state.isCameraEnabled
//           ? Icons.videocam_rounded
//           : Icons.videocam_off_rounded,
//     ),
//     QriibMeetingControl.participants => const Icon(Icons.groups_rounded),
//     QriibMeetingControl.leave => const Icon(Icons.call_end_rounded),
//   };

//   String _controlTooltip(
//     QriibMeetingControl control,
//     QriibMeetingState state,
//   ) => switch (control) {
//     QriibMeetingControl.microphone =>
//       state.isMicrophoneEnabled ? 'Mute microphone' : 'Unmute microphone',
//     QriibMeetingControl.camera =>
//       state.isCameraEnabled ? 'Turn camera off' : 'Turn camera on',
//     QriibMeetingControl.participants => 'View participants',
//     QriibMeetingControl.leave => 'Leave meeting',
//   };

//   PreferredSizeWidget _buildAppBar(
//     BuildContext context,
//     QriibMeetingChromeContext chrome,
//   ) => AppBar(
//     backgroundColor: const Color(0xff16213A),
//     foregroundColor: Colors.white,
//     title: const Text('Qriib meeting'),
//     actions: [
//       Center(child: Text('${chrome.participantCount} online')),
//       IconButton(
//         tooltip: 'View participants',
//         onPressed: chrome.actions.showParticipants,
//         icon: const Icon(Icons.groups_rounded),
//       ),
//     ],
//   );

//   Widget _buildParticipantTile(
//     BuildContext context,
//     QriibParticipantTileContext tile,
//   ) => DecoratedBox(
//     decoration: BoxDecoration(
//       color: const Color(0xff16213A),
//       borderRadius: BorderRadius.circular(24),
//       border: Border.all(color: _accent.color.withValues(alpha: 0.45)),
//     ),
//     child: Stack(
//       fit: StackFit.expand,
//       children: [
//         ClipRRect(
//           borderRadius: BorderRadius.circular(23),
//           child: tile.hasVideo ? tile.video : tile.placeholder,
//         ),
//         Align(
//           alignment: Alignment.bottomLeft,
//           child: Container(
//             margin: const EdgeInsets.all(12),
//             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//             decoration: BoxDecoration(
//               color: Colors.black54,
//               borderRadius: BorderRadius.circular(99),
//             ),
//             child: Text(
//               tile.isLocal
//                   ? '${tile.participant.name} (You)'
//                   : tile.participant.name,
//               style: const TextStyle(color: Colors.white),
//             ),
//           ),
//         ),
//       ],
//     ),
//   );

//   Widget _buildControls(
//     BuildContext context,
//     QriibMeetingControlsContext controls,
//   ) => SafeArea(
//     top: false,
//     child: Wrap(
//       alignment: WrapAlignment.spaceEvenly,
//       spacing: 12,
//       runSpacing: 8,
//       children: [
//         _meetingControl(
//           tooltip: controls.state.isMicrophoneEnabled
//               ? 'Mute microphone'
//               : 'Unmute microphone',
//           icon: controls.state.isMicrophoneEnabled
//               ? Icons.mic_rounded
//               : Icons.mic_off_rounded,
//           onPressed: () async => controls.actions.setMicrophoneEnabled(
//             !controls.state.isMicrophoneEnabled,
//           ),
//         ),
//         _meetingControl(
//           tooltip: controls.state.isCameraEnabled
//               ? 'Turn camera off'
//               : 'Turn camera on',
//           icon: controls.state.isCameraEnabled
//               ? Icons.videocam_rounded
//               : Icons.videocam_off_rounded,
//           onPressed: () async => controls.actions.setCameraEnabled(
//             !controls.state.isCameraEnabled,
//           ),
//         ),
//         _meetingControl(
//           tooltip: 'View participants',
//           icon: Icons.groups_rounded,
//           onPressed: controls.actions.showParticipants,
//         ),
//         _meetingControl(
//           tooltip: 'Leave meeting',
//           icon: Icons.call_end_rounded,
//           color: const Color(0xffE5486D),
//           onPressed: () async => controls.actions.requestLeave(),
//         ),
//       ],
//     ),
//   );

//   Widget _meetingControl({
//     required String tooltip,
//     required IconData icon,
//     required VoidCallback onPressed,
//     Color? color,
//   }) => IconButton.filled(
//     tooltip: tooltip,
//     style: IconButton.styleFrom(
//       backgroundColor: color ?? _accent.color,
//       foregroundColor: Colors.white,
//     ),
//     onPressed: onPressed,
//     icon: Icon(icon),
//   );

//   Widget _buildParticipantsSheet(
//     BuildContext context,
//     QriibMeetingParticipantsContext participants,
//   ) => SafeArea(
//     child: ListView(
//       padding: const EdgeInsets.all(20),
//       children: [
//         Text(
//           'Participants (${participants.participants.length})',
//           style: Theme.of(context).textTheme.titleLarge,
//         ),
//         const SizedBox(height: 12),
//         for (final participant in participants.participants)
//           ListTile(
//             leading: CircleAvatar(
//               backgroundColor: _accent.color,
//               child: Text(
//                 participant.name.isEmpty
//                     ? '?'
//                     : participant.name[0].toUpperCase(),
//               ),
//             ),
//             title: Text(participant.name),
//           ),
//       ],
//     ),
//   );

//   Future<QriibMeetingExitIntent?> _buildLeaveDialog(
//     BuildContext context,
//     QriibMeetingExitContext exit,
//   ) => showDialog<QriibMeetingExitIntent>(
//     context: context,
//     builder: (dialogContext) => AlertDialog(
//       title: const Text('Leave this Qriib meeting?'),
//       content: const Text('Your camera and microphone will disconnect.'),
//       actions: [
//         TextButton(
//           onPressed: () => Navigator.of(dialogContext).pop(),
//           child: const Text('Stay'),
//         ),
//         if (exit.canEndForAll)
//           TextButton(
//             onPressed: () => Navigator.of(
//               dialogContext,
//             ).pop(QriibMeetingExitIntent.endForAll),
//             child: const Text('End for everyone'),
//           ),
//         FilledButton(
//           onPressed: () =>
//               Navigator.of(dialogContext).pop(QriibMeetingExitIntent.leave),
//           child: const Text('Leave'),
//         ),
//       ],
//     ),
//   );

//   Widget _buildLoadingState(
//     BuildContext context,
//     QriibMeetingChromeContext chrome,
//   ) => Center(
//     child: Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         CircularProgressIndicator(color: _accent.color),
//         const SizedBox(height: 16),
//         const Text('Connecting to the Qriib meeting…'),
//       ],
//     ),
//   );

//   Widget _buildErrorState(
//     BuildContext context,
//     QriibMeetingErrorContext error,
//   ) => Center(
//     child: Padding(
//       padding: const EdgeInsets.all(24),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           const Icon(Icons.error_outline_rounded, size: 48),
//           const SizedBox(height: 12),
//           Text(error.error.message, textAlign: TextAlign.center),
//           if (error.retry != null) ...[
//             const SizedBox(height: 16),
//             FilledButton(
//               onPressed: () async => error.retry!(),
//               child: const Text('Try again'),
//             ),
//           ],
//         ],
//       ),
//     ),
//   );

//   Widget _buildEmptyVideoState(
//     BuildContext context,
//     QriibParticipantTileContext tile,
//   ) => Center(
//     child: Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Icon(Icons.videocam_off_rounded, color: _accent.color, size: 42),
//         const SizedBox(height: 8),
//         Text('${tile.participant.name} has no video'),
//       ],
//     ),
//   );

//   void _showError(String message) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(
//       context,
//     ).showSnackBar(SnackBar(content: Text(message)));
//   }

//   @override
//   Widget build(BuildContext context) => Scaffold(
//     appBar: AppBar(title: const Text('Customized video meeting')),
//     body: SafeArea(
//       child: ListView(
//         padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
//         children: [
//           Text(
//             'Use this screen as a complete public-API example. It changes '
//             'the meeting surface without accessing internal media objects.',
//             style: Theme.of(context).textTheme.bodyLarge,
//           ),
//           const SizedBox(height: 24),
//           TextField(
//             controller: _finalLink,
//             minLines: 3,
//             maxLines: 6,
//             decoration: const InputDecoration(
//               labelText: 'Final link',
//               alignLabelWithHint: true,
//               hintText: 'https://…?token=…',
//             ),
//           ),
//           const SizedBox(height: 14),
//           TextField(
//             controller: _roomId,
//             decoration: const InputDecoration(labelText: 'Room ID'),
//           ),
//           const SizedBox(height: 14),
//           TextField(
//             controller: _userName,
//             decoration: const InputDecoration(labelText: 'User name'),
//           ),
//           const SizedBox(height: 22),
//           DropdownButtonFormField<_AccentChoice>(
//             key: ValueKey(_accent.label),
//             initialValue: _accent,
//             decoration: const InputDecoration(labelText: 'Accent color'),
//             items: [
//               for (final choice in _accentChoices)
//                 DropdownMenuItem(
//                   value: choice,
//                   child: Row(
//                     children: [
//                       CircleAvatar(backgroundColor: choice.color, radius: 8),
//                       const SizedBox(width: 10),
//                       Text(choice.label),
//                     ],
//                   ),
//                 ),
//             ],
//             onChanged: (choice) {
//               if (choice != null) setState(() => _accent = choice);
//             },
//           ),
//           const SizedBox(height: 12),
//           SwitchListTile(
//             contentPadding: EdgeInsets.zero,
//             title: const Text('Use custom app bar'),
//             value: _useCustomAppBar,
//             onChanged: (value) => setState(() => _useCustomAppBar = value),
//           ),
//           SwitchListTile(
//             contentPadding: EdgeInsets.zero,
//             title: const Text('Use custom controls'),
//             value: _useCustomControls,
//             onChanged: (value) => setState(() => _useCustomControls = value),
//           ),
//           SwitchListTile(
//             contentPadding: EdgeInsets.zero,
//             title: const Text('Use custom participant tiles'),
//             value: _useCustomParticipantTiles,
//             onChanged: (value) =>
//                 setState(() => _useCustomParticipantTiles = value),
//           ),
//           SwitchListTile(
//             contentPadding: EdgeInsets.zero,
//             title: const Text('Use custom participants panel'),
//             value: _useCustomParticipantsPanel,
//             onChanged: (value) =>
//                 setState(() => _useCustomParticipantsPanel = value),
//           ),
//           SwitchListTile(
//             contentPadding: EdgeInsets.zero,
//             title: const Text('Use custom leave confirmation'),
//             value: _useCustomLeaveDialog,
//             onChanged: (value) => setState(() => _useCustomLeaveDialog = value),
//           ),
//           SwitchListTile(
//             contentPadding: EdgeInsets.zero,
//             title: const Text('Use custom loading, error, and no-video states'),
//             value: _useCustomStates,
//             onChanged: (value) => setState(() => _useCustomStates = value),
//           ),
//           const SizedBox(height: 18),
//           ElevatedButton.icon(
//             onPressed: _joining ? null : _openMeeting,
//             icon: _joining
//                 ? const SizedBox(
//                     height: 18,
//                     width: 18,
//                     child: CircularProgressIndicator(strokeWidth: 2),
//                   )
//                 : const Icon(Icons.tune_rounded),
//             label: Text(
//               _joining
//                   ? 'Joining customized meeting…'
//                   : 'Open customized meeting',
//             ),
//           ),
//         ],
//       ),
//     ),
//   );
// }

// class _AccentChoice {
//   const _AccentChoice(this.label, this.color);

//   final String label;
//   final Color color;
// }
