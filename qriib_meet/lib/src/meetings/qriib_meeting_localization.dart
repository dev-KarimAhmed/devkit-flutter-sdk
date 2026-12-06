import 'package:flutter/widgets.dart';

/// Built-in meeting copy. English remains the fallback for existing consumers.
/// Unknown messages (including server and application messages) pass through.
class QriibMeetingStrings {
  const QriibMeetingStrings({this.languageCode = 'en'});
  final String languageCode;
  bool get isArabic =>
      languageCode.toLowerCase().split(RegExp('[-_]')).first == 'ar';
  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;
  String text(String source) => isArabic ? (_arabic[source] ?? source) : source;
  String participantCount(int count) =>
      isArabic ? '$count مشارك' : "$count participant${count == 1 ? '' : 's'}";
  String participantsTitle(int count) => '${text('Participants')} ($count)';
  static QriibMeetingStrings of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_QriibMeetingLocalizationScope>()
          ?.strings ??
      QriibMeetingStrings(
          languageCode:
              Localizations.maybeLocaleOf(context)?.languageCode ?? 'en');
  static const Map<String, String> _arabic = {
    "Thin": "رفيع",
    "Regular": "عادي",
    "Bold": "سميك",
    "Hachure": "تهشير",
    "Solid": "مصمت",
    "Cross": "متقاطع",
    "Dashed": "متقطع",
    "Dotted": "منقط",
    "Clean": "منتظم",
    "Soft": "ناعم",
    "Sketchy": "يدوي",
    "Sharp": "حاد",
    "Round": "مستدير",
    "Hand": "يدوي",
    "Sans": "بسيط",
    "Mono": "ثابت العرض",
    "Small": "صغير",
    "Large": "كبير",
    "Left": "يسار",
    "Center": "وسط",
    "Right": "يمين",
    "None": "بدون",
    "Arrow": "سهم",
    "Triangle": "مثلث",
    "Dot": "نقطة",
    "Bar": "خط",
    "Stroke": "حدود",
    "Fill": "تعبئة",
    "On": "تشغيل",
    "Off": "إيقاف",
    "Rectangle": "مستطيل",
    "Diamond": "معين",
    "Ellipse": "شكل بيضاوي",
    "Line": "خط",
    "Whiteboard renderer stopped responding. Tap retry.":
        "توقفت السبورة عن الاستجابة. اضغط إعادة المحاولة.",
    "Recording request accepted; waiting for server confirmation.":
        "تم قبول طلب التسجيل؛ في انتظار تأكيد الخادم.",
    "Recording outcome unconfirmed. Check status before retrying; a retry may duplicate the accepted request.":
        "حالة التسجيل غير مؤكدة. تحقق منها قبل المحاولة مجددًا؛ قد تكرر المحاولة الطلب المقبول.",
    "Recording is on (server status).": "التسجيل قيد التشغيل وفق حالة الخادم.",
    "The meeting disconnected before recording was confirmed.":
        "انقطع الاجتماع قبل تأكيد التسجيل.",
    "The meeting has closed.": "تم إغلاق الاجتماع.",
    "Retry": "إعادة المحاولة",
    "Undo": "تراجع",
    "Redo": "إعادة",
    "Pan canvas": "تحريك اللوحة",
    "Select": "تحديد",
    "Pen": "قلم",
    "Shape": "شكل",
    "Text": "نص",
    "Eraser": "ممحاة",
    "Exit laser": "إغلاق المؤشر",
    "More": "المزيد",
    "Clear selection": "إلغاء التحديد",
    "Style": "النمط",
    "Duplicate": "نسخ",
    "Arrange": "ترتيب",
    "More selection actions": "إجراءات التحديد",
    "Delete": "حذف",
    "No style options": "لا توجد خيارات للنمط",
    "Repeat tool": "تكرار الأداة",
    "Repeat": "تكرار",
    "Mixed": "مختلط",
    "Guest": "ضيف",
    "Participant": "مشارك",
    "Participants": "المشاركون",
    "Meeting controls": "أدوات الاجتماع",
    "Meeting video grid": "شبكة فيديو الاجتماع",
    "Camera off": "الكاميرا مغلقة",
    "Mute microphone": "كتم الميكروفون",
    "Unmute microphone": "تشغيل الميكروفون",
    "Turn camera off": "إغلاق الكاميرا",
    "Turn camera on": "تشغيل الكاميرا",
    "Close whiteboard": "إغلاق السبورة",
    "Whiteboard": "السبورة",
    "Start recording?": "بدء التسجيل؟",
    "Make sure participants have provided any required consent before recording this meeting.":
        "تأكد من الحصول على موافقة المشاركين المطلوبة قبل تسجيل هذا الاجتماع.",
    "Cancel": "إلغاء",
    "Start recording": "بدء التسجيل",
    "Stop recording": "إيقاف التسجيل",
    "Recording": "جارٍ التسجيل",
    "Recording off": "التسجيل متوقف",
    "Recording status unknown": "حالة التسجيل غير معروفة",
    "Sending recording request…": "جارٍ إرسال طلب التسجيل…",
    "Sending recording request": "جارٍ إرسال طلب التسجيل",
    "Start requested": "تم طلب بدء التسجيل",
    "Stop requested": "تم طلب إيقاف التسجيل",
    "Recording unavailable for this session": "التسجيل غير متاح لهذه الجلسة",
    "Unable to change recording. Please try again.":
        "تعذر تغيير حالة التسجيل. حاول مرة أخرى.",
    "Leave meeting?": "مغادرة الاجتماع؟",
    "Your camera and microphone will disconnect.":
        "سيتم فصل الكاميرا والميكروفون.",
    "End for everyone": "إنهاء الاجتماع للجميع",
    "Leave meeting": "مغادرة الاجتماع",
    "Back": "رجوع",
    "Dismiss": "إغلاق",
    "Connected": "متصل",
    "Connecting": "جارٍ الاتصال",
    "Offline": "غير متصل",
    "Meeting connection": "اتصال الاجتماع",
    "Unable to leave the meeting.": "تعذرت مغادرة الاجتماع.",
    "Unable to update the meeting.": "تعذر تحديث الاجتماع.",
    "Unable to render the meeting exit confirmation.":
        "تعذر عرض تأكيد مغادرة الاجتماع.",
    "Unable to render participants.": "تعذر عرض المشاركين.",
    "Unable to render meeting header": "تعذر عرض عنوان الاجتماع",
    "Unable to render meeting loading state.": "تعذر عرض حالة تحميل الاجتماع.",
    "Unable to render participant tile.": "تعذر عرض بطاقة المشارك.",
    "Unable to render no-video state.": "تعذر عرض حالة غياب الفيديو.",
    "Unable to render meeting controls.": "تعذر عرض أدوات الاجتماع.",
    "Unable to render meeting error.": "تعذر عرض خطأ الاجتماع.",
    "Recording requires a connected meeting": "يتطلب التسجيل اتصالًا بالاجتماع",
    "Recording unavailable: configure recorderBaseUrl":
        "التسجيل غير متاح: لم يتم إعداد خدمة التسجيل",
    "Recording unavailable: no valid meeting tool token":
        "التسجيل غير متاح: رمز أدوات الاجتماع غير صالح",
    "Recording unavailable: no media meeting ID":
        "التسجيل غير متاح: معرّف الاجتماع غير موجود",
    "Recording request accepted; waiting for room confirmation…":
        "تم قبول طلب التسجيل؛ في انتظار تأكيد الاجتماع…",
    "Recording change could not be confirmed. Check the room status before retrying.":
        "تعذر تأكيد تغيير التسجيل. تحقق من حالة الاجتماع قبل المحاولة مجددًا."
  };
}

/// Shares meeting language and direction with independently composed components.
class QriibMeetingLocalization extends StatelessWidget {
  const QriibMeetingLocalization(
      {required this.strings, required this.child, super.key});
  final QriibMeetingStrings strings;
  final Widget child;
  @override
  Widget build(BuildContext context) => _QriibMeetingLocalizationScope(
      strings: strings,
      child:
          Directionality(textDirection: strings.textDirection, child: child));
}

class _QriibMeetingLocalizationScope extends InheritedWidget {
  const _QriibMeetingLocalizationScope(
      {required this.strings, required super.child});
  final QriibMeetingStrings strings;
  @override
  bool updateShouldNotify(_QriibMeetingLocalizationScope oldWidget) =>
      strings.languageCode != oldWidget.strings.languageCode;
}
