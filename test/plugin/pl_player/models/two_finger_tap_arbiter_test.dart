import 'package:PiliPlus/plugin/pl_player/models/two_finger_tap_arbiter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const window = Duration(milliseconds: 40);

  group('TwoFingerTapArbiter', () {
    test('双指双击未启用时两指轻点立即暂停', () {
      var pauses = 0;
      final arbiter = TwoFingerTapArbiter(
        doubleTapWindow: window,
        onSingleTapPause: () => pauses++,
      );
      addTearDown(arbiter.dispose);

      arbiter.onTwoFingerTap(doubleTapDanmakuEnabled: false);
      expect(pauses, 1);
    });

    test('双指双击启用时单次两指轻点在窗口结束后暂停', () async {
      var pauses = 0;
      final arbiter = TwoFingerTapArbiter(
        doubleTapWindow: window,
        onSingleTapPause: () => pauses++,
      );
      addTearDown(arbiter.dispose);

      arbiter.onTwoFingerTap(doubleTapDanmakuEnabled: true);
      expect(pauses, 0);
      expect(arbiter.isAwaitingSecondTap, isTrue);

      await Future<void>.delayed(window + const Duration(milliseconds: 30));
      expect(pauses, 1);
      expect(arbiter.isAwaitingSecondTap, isFalse);
    });

    test('双指双击不触发暂停', () async {
      var pauses = 0;
      final arbiter = TwoFingerTapArbiter(
        doubleTapWindow: window,
        onSingleTapPause: () => pauses++,
      );
      addTearDown(arbiter.dispose);

      arbiter.onTwoFingerTap(doubleTapDanmakuEnabled: true);
      arbiter.onTouchDown();
      arbiter.onTouchDown();
      arbiter.onTwoFingerTap(doubleTapDanmakuEnabled: true);
      arbiter.onTouchesReleased();
      expect(pauses, 0);

      await Future<void>.delayed(window + const Duration(milliseconds: 30));
      expect(pauses, 0);
    });

    test('第二次轻点跨越判定窗口仍不算暂停', () async {
      var pauses = 0;
      final arbiter = TwoFingerTapArbiter(
        doubleTapWindow: window,
        onSingleTapPause: () => pauses++,
      );
      addTearDown(arbiter.dispose);

      arbiter.onTwoFingerTap(doubleTapDanmakuEnabled: true);
      arbiter.onTouchDown();
      await Future<void>.delayed(window + const Duration(milliseconds: 20));
      // 窗口已过，但触点尚未抬起，不能提前暂停
      expect(pauses, 0);

      arbiter.onTwoFingerTap(doubleTapDanmakuEnabled: true);
      arbiter.onTouchesReleased();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(pauses, 0);
    });

    test('窗口内的其他触摸结束后仍按窗口剩余时间触发暂停', () async {
      var pauses = 0;
      final arbiter = TwoFingerTapArbiter(
        doubleTapWindow: window,
        onSingleTapPause: () => pauses++,
      );
      addTearDown(arbiter.dispose);

      arbiter.onTwoFingerTap(doubleTapDanmakuEnabled: true);
      arbiter.onTouchDown();
      arbiter.onTouchesReleased();
      expect(pauses, 0);

      await Future<void>.delayed(window + const Duration(milliseconds: 30));
      expect(pauses, 1);
    });

    test('上游判定双指双击后取消待触发暂停', () async {
      var pauses = 0;
      final arbiter = TwoFingerTapArbiter(
        doubleTapWindow: window,
        onSingleTapPause: () => pauses++,
      );
      addTearDown(arbiter.dispose);

      arbiter.onTwoFingerTap(doubleTapDanmakuEnabled: true);
      arbiter.cancelPendingPause();
      await Future<void>.delayed(window + const Duration(milliseconds: 30));
      expect(pauses, 0);
    });
  });
}
