import 'dart:async';

/// 双指手势仲裁：协调 fork 的「两指轻点暂停/播放」与上游的「双指双击开关弹幕」。
///
/// - 未启用双指双击弹幕时，两指轻点立即触发暂停；
/// - 启用时，两指轻点延迟到双击判定窗口结束才触发暂停；
/// - 窗口内出现第二次有效两指轻点（或上游识别器判定双击）时取消暂停。
class TwoFingerTapArbiter {
  TwoFingerTapArbiter({
    required this.doubleTapWindow,
    required this.onSingleTapPause,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Duration doubleTapWindow;
  final void Function() onSingleTapPause;
  final DateTime Function() _now;

  Timer? _timer;
  DateTime? _deadline;
  bool _awaitingSecondTap = false;
  bool _deferForTouch = false;

  bool get isAwaitingSecondTap => _awaitingSecondTap;

  /// 记录一次有效的两指轻点；[doubleTapDanmakuEnabled] 表示上游双指双击是否启用。
  void onTwoFingerTap({required bool doubleTapDanmakuEnabled}) {
    if (!doubleTapDanmakuEnabled) {
      cancelPendingPause();
      onSingleTapPause();
      return;
    }
    if (_awaitingSecondTap) {
      // 第二次两指轻点：视为双指双击，由双击识别器切换弹幕，不触发暂停
      cancelPendingPause();
      return;
    }
    _awaitingSecondTap = true;
    _deferForTouch = false;
    _deadline = _now().add(doubleTapWindow);
    _timer?.cancel();
    _timer = Timer(doubleTapWindow, _onWindowElapsed);
  }

  /// 双击判定窗口内出现新的触摸（可能是第二次双指轻点的起点）时暂停计时，
  /// 等全部触点抬起或第二次两指轻点完成后再裁决。
  void onTouchDown() {
    if (!_awaitingSecondTap) return;
    _deferForTouch = true;
    _timer?.cancel();
    _timer = null;
  }

  /// 全部触点抬起后：若仍等待第二次轻点且未形成双击，按窗口剩余时间补触发暂停。
  void onTouchesReleased() {
    if (!_awaitingSecondTap || !_deferForTouch) return;
    _deferForTouch = false;
    final deadline = _deadline;
    if (deadline == null) {
      _firePause();
      return;
    }
    final remaining = deadline.difference(_now());
    if (remaining <= Duration.zero) {
      _firePause();
      return;
    }
    _timer?.cancel();
    _timer = Timer(remaining, _onWindowElapsed);
  }

  /// 上游已判定为双指双击时，取消尚未触发的暂停。
  void cancelPendingPause() {
    _timer?.cancel();
    _timer = null;
    _deadline = null;
    _awaitingSecondTap = false;
    _deferForTouch = false;
  }

  void _onWindowElapsed() {
    _timer = null;
    if (!_awaitingSecondTap || _deferForTouch) return;
    _firePause();
  }

  void _firePause() {
    cancelPendingPause();
    onSingleTapPause();
  }

  void dispose() => cancelPendingPause();
}
