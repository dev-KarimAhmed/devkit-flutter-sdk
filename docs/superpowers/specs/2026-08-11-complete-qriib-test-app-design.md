# Complete Qriib Test App Design

## Goal

Make `v4_simple_testapp` a clean, runnable reference application that demonstrates every public REST operation and meeting feature currently exposed by `qriib_meet`.

## Scope

- Restore the dashboard as the test app's home screen.
- Keep a single `QriibMeetClient` in `main.dart`, created from the local `config.dart` credentials and passed to every feature page.
- Provide one screen per public room, analytics, project, and recording operation.
- Provide two separate meeting examples: a basic `final_link` join flow and a fully customized meeting UI flow using `QriibMeetingUiConfig`.
- Keep pages in `lib/features/<domain>/` and common controls in `lib/ui/`.

## Architecture

`main.dart` owns the SDK client's lifecycle. `DashboardPage` is only an index of feature pages. Each feature page owns its input controllers and calls exactly one public SDK operation; it must not construct another client or make raw Dio calls.

The room pages cover invitation creation, quick and scheduled audio/video creation, joining, starting and ending rooms, active-room inspection, status inspection, and past-room history. The remaining groups cover analytics, projects, and recordings. The meeting pages use a server-provided `final_link`; they do not generate or decode meeting credentials themselves.

## User Flow

1. The developer supplies non-source-controlled credentials and IDs in `lib/config.dart`, based on `config.example.dart`.
2. They select a clearly named endpoint or feature card from the dashboard.
3. They adjust prefilled inputs, submit the request, then inspect a selectable formatted result or actionable error.
4. A room response containing a valid `final_link` can open the meeting view. The basic example demonstrates default UI; the customization example demonstrates neutral Qriib UI configuration and builders.

## Errors and Responses

All endpoint pages use the existing shared endpoint/form widgets. They render progress while a request is active and display messages from `QriibApiException` and `QriibMeetException` rather than a generic failure. Responses remain selectable so a developer can copy individual fields or payload portions.

## Verification

- Widget tests assert that the dashboard exposes each resource group and the customized-meeting example.
- `flutter analyze` and `flutter test` run in `v4_simple_testapp`.
- An Android debug build is run when the installed Android toolchain is available.

## Non-goals

- No new SDK endpoints or networking behavior.
- No real credentials in tracked files.
- No duplication of SDK request-signing or Dio logic in the test app.
