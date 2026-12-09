import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:PiliPlus/services/thread_ripper/contracts.dart';
import 'package:PiliPlus/services/thread_ripper/media_transport.dart';
import 'package:PiliPlus/services/thread_ripper/outcome.dart';
import 'package:PiliPlus/services/thread_ripper/scheduler.dart';
// flutter_test pins this virtual clock for the two-revision benchmark.
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

const primary = 'upos-sz-mirrorali.bilivideo.com';
const backup = 'upos-sz-mirrorcos.bilivideo.com';
const total = 96 * 1024 * 1024;
const step = 100;
const demand = 100 * 1024; // Bytes played per 100 ms.
const path = String.fromEnvironment('A4_PATH', defaultValue: 'rewrite');
String url(String host) => 'https://$host/upgcxcode/v.m4s?upsig=s';

void main() {
  test('bounded host bandwidth, a slow origin and a seek during playback', () {
    for (var seed = 1; seed <= 3; seed++) {
      fakeAsync((time) => runTrace(time, seed));
    }
  });
}

void runTrace(FakeAsync time, int seed) {
  final transport = MockMediaTransport();
  var clock = 0;
  final session = ThreadRipperSession(
    transport: transport,
    nowMs: () => clock,
    wallMs: () => 1000000000000 + clock,
    requiredRateOf: (d) => d.bandWidth!.toDouble(),
    onTickRegistered: (_) {},
    random: math.Random(seed),
  );
  final media = MediaDescriptor(
    originalUrl: url(primary),
    candidates: [
      for (final h in [primary, backup]) MediaCandidate(url: url(h), host: h),
    ],
    isAudio: false,
    totalSize: total,
    bandWidth: demand * 80,
  );
  var received = 0, consumed = 0, generation = 0;
  var playing = false, stalled = false;
  var stalls = 0, missing = 0;
  int? startup, seek;
  StreamSubscription<List<int>>? subscription;
  MediaAbortHandle? directAbort;

  void begin(int offset) {
    final epoch = ++generation;
    subscription?.cancel();
    directAbort?.abort(MediaOutcome.canceled);
    received = consumed = offset;
    playing = stalled = false;
    void listen(Stream<List<int>> body, void Function(int)? report) {
      if (epoch != generation) return;
      subscription = body.listen((bytes) {
        if (epoch != generation) return;
        received += bytes.length;
        report?.call(received); // Proxy flushed to player.
      });
    }

    if (path == 'direct') {
      final abort = directAbort = MediaAbortHandle();
      transport
          .open(
            MediaFetchRequest(url: url(primary), start: offset, end: total - 1),
            abort,
          )
          .then((r) => listen(r.body, null));
    } else {
      final response = session.serve(media, RangeRequest(first: offset))!;
      listen(response.stream, response.onConsumed);
    }
    time.flushMicrotasks();
  }

  final next = <MockMediaRequest, int>{};
  final zeros = Uint8List(160 * 1024);
  void deliver(int from) {
    final active = <String, List<MockMediaRequest>>{};
    for (final r in transport.requests.toList()) {
      final req = r.request;
      if (r.abort.abortReason != null || (next[r] ?? req.start) > req.end) {
        continue;
      }
      if (!r.headersResponded) {
        r.respond(contentRange: 'bytes ${req.start}-${req.end}/$total');
      }
      active.putIfAbsent(Uri.parse(req.url).host, () => []).add(r);
    }
    time.flushMicrotasks();
    for (final entry in active.entries) {
      final degraded =
          (from >= 2500 && from < 5500) || (from >= 14500 && from < 19000);
      final offline = from >= 5500 && from < 10500;
      var budget = entry.key == primary
          ? (offline
                    ? 0
                    : degraded
                    ? 8
                    : 128) *
                1024
          : zeros.length;
      final live = entry.value
          .where((r) => r.abort.abortReason == null)
          .toList();
      for (var i = 0; i < live.length; i++) {
        final r = live[i];
        final pos = next[r] ?? r.request.start;
        final count = math.min(
          r.request.end + 1 - pos,
          budget ~/ (live.length - i),
        );
        if (count <= 0) continue;
        next[r] = pos + count;
        budget -= count;
        r.emit(Uint8List.sublistView(zeros, 0, count));
        if (pos + count > r.request.end) r.close();
      }
    }
    time.flushMicrotasks();
  }

  begin(0);
  while (clock < 26000) {
    if (clock == 15000) begin(64 * 1024 * 1024);
    final from = clock;
    clock += step;
    time.elapse(const Duration(milliseconds: step));
    if (playing) {
      final advance = math.min(demand, received - consumed);
      consumed += advance;
      if (advance < demand && !stalled) stalls++;
      missing += demand - advance;
      stalled = advance < demand;
    }
    if (path != 'direct') session.tickForTest();
    time.flushMicrotasks();
    deliver(from);
    if (!playing && received - consumed >= 5 * demand) {
      playing = true;
      if (generation == 1) {
        startup = clock;
      } else {
        seek = clock - 15000;
      }
    }
  }
  // Emit machine-readable metrics for the comparison between checkouts.
  // ignore: avoid_print
  print(
    'A4 ${jsonEncode({'path': path, 'seed': seed, 'startup_ms': startup, 'seek_ms': seek, 'stall_count': stalls, 'stall_ms': (missing * step / demand).round()})}',
  );
  generation++;
  subscription?.cancel();
  directAbort?.abort(MediaOutcome.canceled);
  session.dispose();
  time.flushMicrotasks();
  expect(startup, isNotNull);
  expect(seek, isNotNull);
}
