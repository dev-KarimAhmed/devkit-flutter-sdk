# Qriib API test app

This Flutter app provides a separate premium-style form for every supported
Rooms, Analytics, Projects, and Recordings endpoint.

1. Copy `lib/config.example.dart` to `lib/config.dart`.
2. Fill in the organization and project credentials and IDs.
3. Run `flutter pub get`, then `flutter run`.

The app imports only `qriib_meet`. It owns neither Dio configuration nor API
signing; those details stay inside the SDK. API responses are displayed as
selectable text so a developer can copy only the part they need.
