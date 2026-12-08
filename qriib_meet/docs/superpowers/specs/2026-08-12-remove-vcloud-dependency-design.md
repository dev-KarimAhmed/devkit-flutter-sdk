# Remove `vcloud` Dependency from Qriib Meet Design

**Date:** 2026-08-12  
**Status:** Approved

## Goal

Make `qriib_meet` independently own the V4 room-management code it needs and
remove `vcloud` from its public API, imports, and `pubspec.yaml`.

## Current Finding

`qriib_meet` currently imports and re-exports `package:vcloud/vcloud.dart`.
Its code expects a V4 surface (`VCloudClient`, `RoomsResource`,
`VCloudProjectCredentials`, `V4RoomMetadata`, and related response types).
The currently resolved hosted `vcloud: 0.1.0` and the sibling
`vcloud_flutter_sdk` checkout expose a different, older V3-oriented surface,
so the existing dependency is not a valid implementation source for the
types consumed by `qriib_meet`.

## Chosen Architecture

`qriib_meet` becomes the owner of a small, Qriib-named V4 integration layer:

```text
Consumer Flutter application
  └─ package:qriib_meet/qriib_meet.dart
       ├─ QriibMeetClient              public facade
       ├─ QriibRooms + Qriib* models   public room contract
       └─ internal HTTP transport       credentials, signing, Dio, errors
            └─ Qriib V4 REST API
```

The embedded meeting layer remains unchanged. It continues to receive the
server-issued `finalLink` and does not own REST client concerns.

## Components to Bring In

Only the code required by current `qriib_meet` room operations will be owned
inside this package:

- `QriibProjectCredentials` and `QriibOrganizationCredentials`.
- Qriib-neutral API exception hierarchy, retaining service message, status,
  and response data.
- Internal V4 HTTP transport using Dio, with `key` and `hash-signature`
  headers generated internally.
- HMAC request signer for the exact V4 request target/body contract.
- Public Qriib room models:
  `QriibRoomMetadata`, `QriibUserInfo`, `QriibInvitationRole`, and
  `QriibPastRoomsOrder`.
- `QriibRooms` operations already exposed by the package: immediate and
  scheduled audio/video creation, invitations, start, join, end, active-room
  lookups, room status, and past-room retrieval.

No V3 client, unrelated recording/analytics/project API, or legacy VCloud
model is copied merely because it exists in the sibling SDK.

## Public API Migration

The public package will export Qriib types only. The following legacy types
are deliberately removed from the public contract:

| Remove | Replace |
| --- | --- |
| `VCloudClient` | `QriibMeetClient.withProjectCredentials(...)` or `QriibMeetClient.withCredentials(...)` |
| `VCloudProjectCredentials` | `QriibProjectCredentials` |
| `VCloudOrganizationCredentials` | `QriibOrganizationCredentials` |
| `VCloudError` | `QriibApiException` and status-specific subclasses |
| `V4RoomMetadata` | `QriibRoomMetadata` |
| `V4UserInfo` | `QriibUserInfo` |
| `V4InvitationRole` | `QriibInvitationRole` |
| `V4PastRoomsOrder` | `QriibPastRoomsOrder` |

This is a deliberate breaking API cleanup for the pre-1.0.0 external package
state. Consumers import only `package:qriib_meet/qriib_meet.dart` and do not
need a second Qriib/VCloud package.

## Data and Error Flow

1. The app creates `QriibMeetClient` with project or organization credentials.
2. A Qriib resource method supplies a method, V4 path, optional query, and
   request body to the internal transport.
3. The transport selects the appropriate credentials, serializes the exact
   JSON body when needed, signs the request target/body, and applies headers.
4. The transport returns the service payload as `Map<String, dynamic>`.
5. HTTP/Dio failures become `QriibApiException` subclasses for validation,
   authentication, not found, and rate limit errors, or the base API error.

## Compatibility and Constraints

- `vcloud` is removed from all `lib/` imports, exports, tests, and the final
  `pubspec.yaml`.
- Existing externally supplied `VCloudClient` construction is removed; the
  Qriib client owns its transport to prevent parallel configuration paths.
- `dio` and `pretty_dio_logger` remain direct dependencies because the package
  owns transport and optional coloured network logging.
- `livekit_client` and meeting-engine work are out of scope for this change.
- Public room methods retain their current method names and raw
  `Future<Map<String, dynamic>>` response behavior wherever practical.

## Verification

- Unit tests prove request path, query/body forwarding, credential scope,
  request signing, and status-specific error mapping.
- Public-API tests use only Qriib-named types.
- Text search confirms zero `package:vcloud`, `VCloud`, and `V4` references in
  `lib/`, `test/`, and `pubspec.yaml`.
- `flutter analyze`, `flutter test`, and `dart pub publish --dry-run` pass.
