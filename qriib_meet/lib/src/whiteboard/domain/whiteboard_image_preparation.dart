import 'dart:async';
import 'dart:math' as math;

const int whiteboardImagePreparationConcurrency = 2;

class WhiteboardImageSize {
  final int width;
  final int height;

  const WhiteboardImageSize({required this.width, required this.height});

  @override
  bool operator ==(Object other) {
    return other is WhiteboardImageSize &&
        other.width == width &&
        other.height == height;
  }

  @override
  int get hashCode => Object.hash(width, height);
}

WhiteboardImageSize fitWhiteboardImageSize({
  required int width,
  required int height,
  int maxDimension = 2048,
}) {
  if (width < 1 || height < 1 || maxDimension < 1) {
    throw ArgumentError('Image dimensions must be positive.');
  }
  final scale = math.min(
    1.0,
    maxDimension / math.max(width, height),
  );
  return WhiteboardImageSize(
    width: math.max(1, (width * scale).round()),
    height: math.max(1, (height * scale).round()),
  );
}

Future<List<T>> prepareWhiteboardImagesBounded<T>(
  List<Future<T> Function()> jobs, {
  int concurrency = whiteboardImagePreparationConcurrency,
}) async {
  if (jobs.isEmpty) return <T>[];
  if (concurrency < 1) {
    throw ArgumentError.value(concurrency, 'concurrency');
  }

  final results = List<T?>.filled(jobs.length, null);
  var nextIndex = 0;
  Object? firstError;
  StackTrace? firstStackTrace;

  Future<void> worker() async {
    while (firstError == null) {
      final index = nextIndex;
      if (index >= jobs.length) return;
      nextIndex += 1;
      try {
        results[index] = await jobs[index]();
      } catch (error, stackTrace) {
        firstError ??= error;
        firstStackTrace ??= stackTrace;
      }
    }
  }

  await Future.wait(
    List<Future<void>>.generate(
      math.min(concurrency, jobs.length),
      (_) => worker(),
    ),
  );
  if (firstError case final error?) {
    Error.throwWithStackTrace(error, firstStackTrace ?? StackTrace.current);
  }
  return results.cast<T>();
}
