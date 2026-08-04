# Premium Room Tester Design

## Goal

Turn `v4_simple_testapp` into a polished, self-explanatory room API playground.
Each room endpoint has a dedicated Dart page so developers can see its inputs,
the single SDK call it makes, and its response without navigating a large
conditional form.

## Experience

The landing screen is a dark developer-console dashboard. It groups endpoint
cards by purpose: create rooms, manage a room, and inspect rooms. Each card
names the endpoint and gives a one-line description. Selecting a card opens a
focused form with a consistent header, labelled fields, a primary run button,
and an expandable JSON result/error panel.

Creating a quick video room retains the existing behaviour: after a successful
response with `final_link`, the app opens `QriibMeetings.join` using that link.

## Structure

- `lib/main.dart` owns app theme, client lifecycle, and the dashboard route.
- `lib/features/rooms/` contains one page per endpoint; each page owns only
  its form values and its direct `QriibMeetClient.rooms` invocation.
- `lib/ui/` provides the shared screen scaffold, labelled field styles,
  operation run lifecycle, and formatted response/error panel.
- Existing `meeting_error_message.dart` remains the response-message parser.

Each endpoint page receives the already configured `QriibMeetClient`; the
test app does not construct Dio clients or make raw HTTP calls.

## Endpoint Coverage

Dedicated pages cover: create invitation link, quick audio room, quick video
room, scheduled audio room, scheduled video room, end room, fetch past rooms,
active room details, active rooms details, join room, room status, and start
scheduled room.

## Errors and Results

Pages surface the most specific available message from `QriibMeetException`,
`VCloudError`, or structured API response data. Successful responses are shown
as formatted JSON. A generic message remains only for unexpected failures.

## Verification

Widget tests establish that the dashboard shows endpoint cards and that
representative endpoint pages expose their expected input/action UI. The app
must pass `flutter test`, `flutter analyze`, and `flutter build apk --debug`.
