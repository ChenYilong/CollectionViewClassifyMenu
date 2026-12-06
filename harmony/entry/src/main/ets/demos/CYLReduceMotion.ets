/**
 * UNVERIFIED (2026-12-06, written statically on Linux, not built)
 * [EN] Whether the animator duration scale is 0 ("remove animations"), the same signal Android's `CYLAccessibility.isReduceMotionEnabled` reads.
 *      `value` is the setting's text (`'0'`, `'0.5'`, `'1'`, ...); anything that is not a number is not "off".
 * [CN] 动画时长缩放是否为 0（“关闭动画”），与 Android 的 `CYLAccessibility.isReduceMotionEnabled` 读取的信号相同。
 *      `value` 是设置项的文本（'0'、'0.5'、'1' 等）；不是数字则视为未关闭。
 */
export function cylAnimatorScaleIsOff(value: string): boolean {
  const scale = Number.parseFloat(value);
  return !Number.isNaN(scale) && scale === 0;
}
