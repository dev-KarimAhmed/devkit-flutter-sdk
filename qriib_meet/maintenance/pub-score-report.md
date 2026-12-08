# Qriib Wesal 1.0.0 package assessment

Assessment date: 2026-11-08. Branch: `qriib-wessal`; starting commit: `46d6088`.
This records local checks, not a published pub.dev score. No package was
published, repository visibility changed, or changes pushed.

**Final result: 140/160 using pana 0.23.19, Flutter 3.47.9 and Dart 3.13.7.**
Documentation earned 20/20 and static analysis earned 50/50.

## Documentation and metadata

- Reorganized README around installation, joining, chat/renewal, recording,
  customization, room APIs, events, cleanup and troubleshooting.
- Rewrote the 1.0.0 changelog around implemented behavior and integration limits.
- Corrected stale audio-only, pre-join device-selection, identity and recording
  statements in the supporting guides and API comments.
- Added the default meeting screenshot to README and pubspec screenshots, and
  expanded the package description.
- Retained the owner's supplied GitLab repository URL. Anonymous access redirects
  to sign-in; the baseline analyzer reported no URL problems or points deduction.

## Compatibility fixes found by current tools

Dart 3.13.7 reported five nullable-access errors in the video negotiation closure
and two unawaited-return warnings in the token cache. Each video negotiation now
captures its own non-null options before awaiting; codec retries still obtain
the current options on their next invocation. Token results are awaited inside
the existing error-handling scope.

No dependency constraints, minimum SDK requirements or declared platforms were
changed to inflate the score. Android/iOS native dependencies were not upgraded.

## Verification

- Flutter 3.35.7 / Dart 3.9.2: `flutter analyze` passed without issues.
- README Dart examples: analyzed together using the public import, without issues.
- Full test suite: 183 passed; one packaging assertion required the literal
  Flutter minimum in README. After restoring that wording, all 14 packaging and
  release-readiness checks passed. Only documentation changed after the full run.
- Markdown fences, local file links and heading anchors passed validation.
- Candidate archive: `flutter pub publish --dry-run` passed with zero warnings;
  compressed size was approximately 1 MB, including the screenshot.
- The source checkout dry-run also reported the expected uncommitted-changes
  warning. Candidate checks used disposable copies, without committing changes
  to the user's branch.
- No new native/device/backend acceptance tests were performed in this task.
  Media, chat, recording permissions and actual service delivery still require
  deployment-specific device verification.

## Final score

Pana 0.23.19, Flutter 3.47.9 and Dart 3.13.7: **140/160**.

| Category | Points |
| --- | --- |
| File conventions and license | 30/30 |
| Documentation and example | 20/20 |
| Platform/toolchain support | 10/20 |
| Static analysis | 50/50 |
| Dependencies and SDK compatibility | 30/40 |

API coverage: 339 of 485 public elements documented (69.9%); dartdoc completed
in 862.7 seconds with zero warnings/errors. Static analysis and dependency
lower-bound analysis both passed. The example and screenshots also passed.

The initial five-minute documentation timeout produced a provisional 130/160;
the successful longer run supersedes that result. The score above includes the
completed documentation check, not an estimated allowance for it.

The baseline using pana 0.23.12 / Flutter 3.35.7 / Dart 3.9.2 was also 140/160,
with the same documentation coverage. Those older tools did not expose the
newer Dart errors fixed here. Documentation already earned all available points;
the rewrite improves usability and correctness rather than adding points above
that category's maximum.

## Remaining compatibility work

The remaining deductions are 10 points for missing Swift Package Manager support
and 10 points for dependency constraints that exclude current stable versions:
`connectivity_plus`, `device_info_plus`, `flutter_webrtc`, `permission_handler`,
`protobuf` and `sdp_transform`.

SPM requires a working plugin manifest and compatible native dependency chain.
The pinned WebRTC wrapper matches native WebRTC `137.7151.04`; upgrading it needs
coordinated Android/iOS changes and media verification. Other upgrades may raise
SDK/native minimums or require generated-code and protocol changes. Empty
manifests, unsupported platform declarations and untested dependency overrides
are not substitutes for that work.

## Reproduce the assessment

Use a disposable copy of the intended archive contents, including the example
workspace. Resolve tools using the same Dart/Flutter installation; prepare its
Flutter artifacts before running pana. For an isolated tool project depending
on `pana: 0.23.19`:

```sh
dart run pana \
  --dartdoc-timeout 900 \
  --dart-sdk /path/to/flutter/bin/cache/dart-sdk \
  --flutter-sdk /path/to/flutter \
  --json /path/to/disposable-package
```

The current-toolchain run uses a longer documentation timeout because the
default five-minute limit expired while building API docs on this machine.
This changes the time allowance, not coverage requirements or scoring rules.

Run the package's analysis/tests with its supported SDK as well. See
[the publishing checklist](../doc/publishing.md) for archive and release checks.
The assessment of an uploaded archive can differ as pub.dev's toolchain and
dependency releases change. Likes and downloads are separate from pub points.
