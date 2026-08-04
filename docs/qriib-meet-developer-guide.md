# دليل تطوير وتجربة `qriib_meet`

هذا الدليل مخصص لكتابة وتجربة باكدج `qriib_meet` الجديدة. الباكدج تضيف
واجهتين فقط للمستهلك:

- `rooms`: عمليات REST الحالية الخاصة بالغرف عبر باكدج `vcloud`.
- `meetings`: فتح اجتماع من `finalLink` وعرض الكاميرا والصوت والمشاركين.

لا تنقل كود التوول القديم إلى الباكدج، ولا تضف له dependency. منطق الوسائط
يوجد داخلياً تحت `lib/src/engine/` ولا يظهر في الـ API العام.

## 1. إنشاء الباكدج محلياً

من جذر هذا المستودع:

```bash
flutter create --template=package qriib_meet
cd qriib_meet
```

اسم الباكدج في `pubspec.yaml` يجب أن يكون `qriib_meet`، وليس اسم التطبيق
الذي يجربها. استخدم dependency منشورة لـ `vcloud` في `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  vcloud: ^0.3.0
```

تضاف dependencies الخاصة بمحرك الوسائط مباشرة إلى `qriib_meet` فقط. لا تضاف
إلى `vcloud`، ولا تستخدم `meet_tool` أو أي `path:` dependency في
`pubspec.yaml` الخاص بالباكدج المنشورة.

أثناء التطوير المحلي فقط، أنشئ الملف غير المتعقّب
`qriib_meet/pubspec_overrides.yaml`:

```yaml
dependency_overrides:
  vcloud:
    path: ../vcloud_flutter_sdk
```

هذا الملف لا يدخل في Git ولا في النشر. ثم نفّذ:

```bash
flutter pub get
```

## 2. هيكل الملفات المطلوب

```text
qriib_meet/
  lib/
    qriib_meet.dart
    src/
      qriib_meet_client.dart
      rooms/qriib_rooms.dart
      meetings/qriib_meetings.dart
      meetings/qriib_meet_exception.dart
      engine/final_link_parser.dart
      engine/meeting_screen.dart
  test/
    qriib_meet_client_test.dart
    rooms/qriib_rooms_test.dart
    engine/final_link_parser_test.dart
    meetings/qriib_meetings_test.dart
    engine/meeting_screen_test.dart
```

`lib/qriib_meet.dart` هو الاستيراد الوحيد للمستهلك. لا تصدّر أي ملف من
`src/engine` ولا أي نوع خاص بمزوّد الوسائط.

## 3. شكل الاستخدام الذي يجب أن ينجح

```dart
final qriib = QriibMeetClient(vcloudClient);

final room = await qriib.rooms.createQuickVideoRoom(
  projectId: 'project-id',
  clientRoomId: 'client-room-id',
  metadata: const V4RoomMetadata(roomTitle: 'Daily meeting'),
);

await qriib.meetings.join(
  context: context,
  finalLink: room['final_link'] as String,
);
```

الواجهة العامة تتضمن فقط:

```dart
class QriibMeetClient {
  QriibMeetClient(VCloudClient vcloud);

  QriibRooms get rooms;
  QriibMeetings get meetings;
}

Future<void> QriibMeetings.join({
  required BuildContext context,
  required String finalLink,
  String? userName,
  String? userImage,
  QriibMeetingConfiguration? configuration,
  VoidCallback? onDisconnected,
});
```

لا تستقبل `join` أي token مفكوك أو endpoint أو إعدادات اتصال. تحصل على
`finalLink` جديد من عملية الغرف في كل مرة، لأن الرابط قد تنتهي صلاحيته.

`configuration` اختيارية وتتحكم في ألوان وأيقونات الشاشة الافتراضية، أو تستبدل
بطاقات المشاركين والشريط العلوي وأزرار التحكم عبر builders. كل هذه الـ APIs
تستخدم أنواع Qriib فقط؛ لا يحتاج التطبيق لاستيراد محرك الوسائط.

## 4. غلاف عمليات الغرف

`QriibRooms` يمرر الطلب كما هو إلى `VCloudClient.rooms`. لا يكرر مسارات HTTP
أو التوقيع أو الموديلات. يجب أن يوفر هذه العمليات بنفس المعاملات وأنواع
الإرجاع الموجودة في `RoomsResource`:

- `createInvitationLink`
- `createQuickAudioRoom` و`createQuickVideoRoom`
- `createScheduledAudioRoom` و`createScheduledVideoRoom`
- `endRoom` و`endRoomResponse`
- `fetchPastRooms`
- `getActiveRoomInfo` و`getActiveRoomsInfo`
- `joinRoom` و`joinRoomResponse`
- `getRoomStatus`
- `startScheduledRoom` و`startScheduledRoomResponse`

صدّر من المكتبة العامة موديلات `vcloud` التي يحتاجها المستهلك لهذه الاستدعاءات
مثل `V4RoomMetadata` و`V4UserInfo` والـ response types الموثقة، أو اجعل
المستهلك يستورد `package:vcloud/vcloud.dart` صراحةً.

## 5. سلوك `meetings.join`

عند الاستدعاء:

1. يقرأ المحرك فقط query parameter باسم `token` من `finalLink`.
2. يفك payload الرابط داخلياً ويستخرج credential الاتصال الداخلي.
3. يرفض الرابط الناقص أو غير الصالح أو منتهي الصلاحية باستخدام
   `QriibMeetException` برسالة محايدة.
4. يطلب صلاحية الكاميرا والميكروفون.
5. يتصل ثم يفتح route كاملة تعرض الفيديو المحلي والمشاركين البعيدين.
6. أزرار الكاميرا والمايك تغير حالة المسار المحلي، وزر الخروج ينهي الجلسة
   ويغلق الـ route.

لا تسجل `finalLink` أو JWT أو payload أو أي credential في console أو
exceptions أو الاختبارات.

## 6. ترتيب كتابة الاختبارات

اكتب الاختبار قبل كل جزء من التنفيذ، ثم شغله لتتأكد أنه يفشل، وبعد التنفيذ
شغله مرة أخرى.

| الاختبار | ما الذي يثبت صحته |
| --- | --- |
| `qriib_meet_client_test.dart` | أن `client.rooms.delegate` هو نفس `vcloud.rooms`. |
| `qriib_rooms_test.dart` | أن عمليات الغرف تمرر المسار والمعاملات كما يفعل `RoomsResource` من دون شبكة حقيقية. |
| `final_link_parser_test.dart` | قبول رابط اختبار صالح ورفض token المفقود أو malformed أو المنتهي من دون إظهار محتواه. |
| `qriib_meetings_test.dart` | أن `join` يمرر credential صحيح إلى محرك fake من دون كاميرا أو شبكة. |
| `meeting_screen_test.dart` | ظهور المشارك المحلي والبعيد، وعمل أزرار الكاميرا والمايك والخروج. |

في اختبارات parser استخدم JWTs وهمية مبنية من JSON غير حساس. في اختبارات
الواجهة استخدم `FakeMeetingEngine` و`FakeMeetingEngineSession`؛ لا تستخدم
غرفة حقيقية أو هاتفاً أو endpoint حقيقياً في unit/widget tests.

## 7. أوامر التحقق

من داخل `qriib_meet`:

```bash
flutter pub get
flutter test
flutter analyze
rg -n -i 'tool_token|livkit_token|chat_token|wss?://' lib/qriib_meet.dart README.md
```

يجب أن تنجح الأوامر الثلاثة الأولى. الأمر الأخير لا يجب أن يعطي نتائج في
الـ public library أو README. ملفات `lib/src/engine/` داخلية ولا تُصدّر.

## 8. تجربة حقيقية على الهاتف

تحتاج app المضيف إلى هذه الصلاحيات قبل ظهور الكاميرا أو الصوت:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

وفي `ios/Runner/Info.plist` أضف قيمتي `NSCameraUsageDescription` و
`NSMicrophoneUsageDescription` برسائل مناسبة للتطبيق.

للتجربة الحقيقية، أنشئ غرفة فيديو سريعة باستخدام `qriib.rooms` ثم مرر
`final_link` الجديد فقط إلى `qriib.meetings.join`. لا تضع رابطاً قديماً أو
ثابتاً في التطبيق، ولا تضف أسرار المشروع إلى الباكدج.

## مراجع التصميم

- [التصميم المعتمد](superpowers/specs/2026-08-03-qriib-meet-design.md)
- [خطة التنفيذ التفصيلية](superpowers/plans/2026-08-03-qriib-meet-implementation.md)
