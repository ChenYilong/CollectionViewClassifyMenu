/**
 * [EN] Decides when CYLTagListView reports its content height (`onContentHeightChange`): once the width is known, and then
 * again only when the height changes. It is plain TypeScript, with no ArkUI import, so the host tests
 * (`harmony/classifymenu/test/`) can load it.
 * [CN] 决定 CYLTagListView 何时上报内容高度（`onContentHeightChange`）：宽度已知后上报一次，之后仅在高度变化时再次上报。
 * 它是纯 TypeScript，不导入 ArkUI，因此主机测试（`harmony/classifymenu/test/`）可以加载它。
 */
export class CYLContentHeightReporter {
  private reported: number = -1;

  /**
   * [EN] The height to report now, or undefined: nothing while the width is not known, and nothing when the height is the one
   * reported last. [CN] 现在要上报的高度；宽度未知，或高度与上次上报的相同时，返回 undefined。
   */
  next(height: number, widthKnown: boolean): number | undefined {
    if (!widthKnown || height === this.reported) {
      return undefined;
    }
    this.reported = height;
    return height;
  }
}
