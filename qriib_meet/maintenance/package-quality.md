# Package quality and release checks

This checklist applies to **0.3.0 on `without-whiteboard`**, not to a different
branch or the published 0.2.1 archive. Local scores use the local Flutter/Dart
and pana versions and can differ from pub.dev's assessment.

## Repeatable checks

```sh
flutter analyze
flutter test
cd example
flutter test
```

From the package root, also run `flutter pub publish --dry-run`. Inspect the file
list: user guides under `doc/`, native plugin sources, example files, LICENSE
and NOTICE must remain included; private defines and build output must not.
A clean working copy avoids unrelated Git-state warnings. Never publish merely
to measure points.

Run `dart pub global run pana --json /path/to/sanitized-copy` on a **disposable
copy**, since pana resolves dependencies and can modify files. Record the tool
versions, section scores, API documentation numerator/denominator, and any
network failures. Do not compare scores from different source/toolchain versions
as if they were the same assessment.

## Compatibility gates for additional points

- Keep the actual declared Android/iOS platforms; conditional desktop/web code
  in the engine does not prove plugin support.
- The native SDK and `flutter_webrtc` 1.2.1 both pin WebRTC `137.7151.04`.
  Relaxing the wrapper constraint without coordinated Android/iOS validation
  can break native linkage or media behavior.
- This wrapper version lacks an iOS Swift Package Manager manifest. Genuine SPM
  support requires a working dependency chain, plugin registration and clean
  iOS builds; an empty manifest is not a solution.
- At this assessment, device_info_plus 13.3.0 requires Flutter >=3.38.1 and
  Dart >=3.10; protobuf 6.1.0 requires Dart >=3.7; permission_handler 13 changes
  Android compileSdk to 37. connectivity_plus 7 changes native build requirements.
  These are migrations with compatibility costs, not harmless score changes.
- SDP parser updates also require media interoperability checks. Preserve
  generated-code compatibility and third-party notices.
- Verify both the supported minimum Flutter 3.29 and newer SDKs before release.
  An Android build on Flutter 3.35.7 alone does not prove the minimum or iOS.

The configured GitLab repository redirects unauthenticated visitors to sign-in.
The owner must provide a publicly accessible canonical repository if public
repository verification is required. Do not substitute an unrelated URL or
publish private source without approval. Verified-publisher status, likes and
downloads are separate from code-quality points.
