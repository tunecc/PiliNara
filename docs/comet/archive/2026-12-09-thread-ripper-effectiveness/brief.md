# 目标

重写 PiliNara 点播 Thread Ripper 的 CDN 候选选择、Range 分片调度与慢节点恢复，减少播放过程中因缓冲耗尽造成的停顿。

# 范围

沿用现有开关、mpv 和本地 HTTP 接口。参考 Make-Bilibili-Great-Than-Ever-Before 的候选规则、节点实测与慢片接替，以及 Bilibili-thread-ripper 按缓冲余量安排下载的思路。优先保障即将播放的连续字节，限制投机流量。直播、解码器和播放器 UI 在本次范围之外。

预计调整 lib/services/thread_ripper/ 的会话、代理与调度，lib/utils/video_utils.dart 的候选生成，以及 lib/pages/video/controller.dart 的点播接入。在 test/thread_ripper/ 和 test/utils/ 验证。

# 验收示例

- 开启后冷启动的首路音视频均有明确的加速或降级结果；关闭后走直连。
- 慢首包、传输中停滞或候选返回错误 Range 时，有效备用源可接替，交付字节连续正确。包装地址与普通地址分别验证。
- 拖动、切画质和退出会取消过期工作，音视频当前请求优先于预取；网络失败时保留恢复播放路径。
- 在同一视频、码率和可复现的慢节点网络条件下，对旧版、新版和直连重复对照，记录播放中缓冲次数、累计卡顿秒数、首帧和拖动恢复时间。在旧版可复现卡顿时，新版累计卡顿时间的中位数应低于旧版。单列真机与模拟结果，无法复现时报告效果未证实。
