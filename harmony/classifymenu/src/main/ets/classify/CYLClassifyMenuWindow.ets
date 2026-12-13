/**
 * Issue #9 (view reuse): the part of the classify menu's content that has views, as iOS `updateCollectionWindow()`:
 * what is on screen plus half a screen above and below it. The tags keep their places; only the headers and cells near
 * the screen are built. Pure functions, so the window is tested without a UI.
 */
import { CYLRect } from '../core/CYLTypes';

/** The window reaches this share of the viewport's height past the screen, above and below (iOS: half a screen). */
export const CYLClassifyMenuWindowMarginFraction: number = 0.5;

/** The window in the coordinates of the menu's content (its Stack): `top` to `bottom`, within `0...contentHeight`. */
export class CYLClassifyMenuWindowRange {
  readonly top: number;
  readonly bottom: number;

  constructor(top: number, bottom: number) {
    this.top = top;
    this.bottom = bottom;
  }

  equals(other: CYLClassifyMenuWindowRange): boolean {
    return this.top === other.top && this.bottom === other.bottom;
  }
}

/**
 * The window for a scroll view scrolled to `scrollOffset` (negative while it springs back past the top), `viewportHeight`
 * tall, whose content area starts `contentTop` below the top of its content and is `contentHeight` tall. Without a
 * viewport height (before the first layout) the window is the whole content, so nothing is left out unmeasured.
 */
export function cylClassifyMenuWindowRange(scrollOffset: number, viewportHeight: number, contentTop: number,
  contentHeight: number): CYLClassifyMenuWindowRange {
  const height = Math.max(0, contentHeight);
  if (viewportHeight <= 0) {
    return new CYLClassifyMenuWindowRange(0, height);
  }
  const margin = viewportHeight * CYLClassifyMenuWindowMarginFraction;
  const top = Math.min(height, Math.max(0, scrollOffset - contentTop - margin));
  const bottom = Math.max(top, Math.min(height, scrollOffset + viewportHeight - contentTop + margin));
  return new CYLClassifyMenuWindowRange(top, bottom);
}

/** Whether a frame (`y`, `height` in content coordinates) touches the window. */
export function cylFrameIsInWindow(y: number, height: number, range: CYLClassifyMenuWindowRange): boolean {
  return y + height >= range.top && y <= range.bottom;
}

/** The indices of `frames` that touch the window; each frame is shifted down by `offsetY` (the collection's inset). */
export function cylFramesInWindow(frames: CYLRect[], offsetY: number, range: CYLClassifyMenuWindowRange): number[] {
  const indices: number[] = [];
  for (let i = 0; i < frames.length; i++) {
    if (cylFrameIsInWindow(frames[i].y + offsetY, frames[i].height, range)) {
      indices.push(i);
    }
  }
  return indices;
}
