import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meet_tool/translations/codegen_loader.g.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vcloud_flutter_sdk_meetings/vcloud_flutter_sdk_meetings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('joinMeeting pushes a meeting route for a finalLink token',
      (tester) async {
    const notificationsChannel =
        MethodChannel('dexterous.com/flutter/local_notifications');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notificationsChannel, (call) async => true);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notificationsChannel, null));

    final navigatorKey = GlobalKey<NavigatorState>();
    late BuildContext context;
    const finalLink =
        'https://meet.example.test/join?token=eyJhbGciOiJub25lIn0.eyJ0b29sX3Rva2VuIjoidG9vbCIsImxpdmtpdF90b2tlbiI6ImxpdmVraXQiLCJjaGF0X3Rva2VuIjoiY2hhdCJ9.signature';

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('ar'), Locale('en')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        assetLoader: const CodegenLoader(),
        child: MaterialApp(
          navigatorKey: navigatorKey,
          home: Builder(
            builder: (buildContext) {
              context = buildContext;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    final join = VCloudMeetings.joinMeeting(
      context: context,
      finalLink: finalLink,
      // locale: const Locale('ar'),
    );
    await tester.pump();

    expect(navigatorKey.currentState!.canPop(), isTrue);

    navigatorKey.currentState!.pop();
    await join;
  });
}
