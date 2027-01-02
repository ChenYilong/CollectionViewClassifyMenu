import { forwardRef, useImperativeHandle, useRef, type ElementRef } from 'react';
import type { HostComponent, ViewProps } from 'react-native';
import type { CylTagAnimationContentMode, CylTagListConfiguration } from './CylTagListConfiguration';
import NativeCylTagListView, {
  Commands,
  type ExpansionEvent,
  type NativeProps,
  type PositionEvent,
  type TagEvent,
} from './CylTagListViewNativeComponent';

export type CylTagListProps = ViewProps & {
  /** The configuration of the native list (see `CylTagListConfiguration`; unknown keys are passed through). */
  configuration: CylTagListConfiguration;
  animationSpeed?: number;
  animationLoops?: boolean;
  /**
   * What a bar drawn over the list covers at the screen's bottom (a floating tab bar), in points: a scrolling list
   * ends under it and scrolls clear of it. 0 by default.
   */
  bottomOverlayInset?: number;
  /**
   * The display mode of the animated icons for this list, in the order the native list asks (CYLTabBarController's open
   * `tabBarItemAnimationViewContentMode()` with a default): a tag's `style.animationContentMode` (also the list's, a
   * section's or an item's style) first; else this prop, the counterpart of overriding the native host's open
   * `tagItemAnimationViewContentMode()`; else the tab bar controller's `tabBarItemAnimationViewContentMode()`, else `aspectFit`.
   * Changing it rebuilds the animated icons.
   */
  animationContentMode?: CylTagAnimationContentMode;
  onTagTap?: (tag: TagEvent) => void;
  /** A long press the list reports: the `report` action (part of the default) or a `handler` action. */
  onTagLongPress?: (tag: TagEvent) => void;
  onSelectionChange?: (items: ReadonlyArray<TagEvent>) => void;
  /** A deletable item (`deletable`) was removed by its delete indicator; where it was (`menu(_:didDeleteItemAt:)`). */
  onTagDelete?: (position: PositionEvent) => void;
  /** A section was expanded or collapsed (`menu(_:didChangeExpanded:inSection:)`). */
  onExpandedChange?: (expansion: ExpansionEvent) => void;
  /**
   * The native list's content height, in points, whenever it changes. Sizing the view to it (inside a `ScrollView`) makes
   * every tag a live view: fine for a short list, but a long one (issue #9: thousands of tags) should fill a fixed height
   * and scroll inside, where only the tags near the screen get views.
   */
  onContentHeightChange?: (height: number) => void;
};

export type CylTagListHandle = { playAll: () => void };

export const CylTagListView = forwardRef<CylTagListHandle, CylTagListProps>(function CylTagListView(
  {
    configuration,
    onTagTap,
    onTagLongPress,
    onTagDelete,
    onExpandedChange,
    onSelectionChange,
    onContentHeightChange,
    ...rest
  },
  ref
) {
  const native = useRef<ElementRef<HostComponent<NativeProps>>>(null);
  useImperativeHandle(ref, () => ({
    playAll: () => native.current && Commands.playAll(native.current),
  }));
  return (
    <NativeCylTagListView
      {...rest}
      ref={native}
      configuration={JSON.stringify(configuration)}
      onTagTap={onTagTap && ((e) => onTagTap(e.nativeEvent))}
      onTagLongPress={onTagLongPress && ((e) => onTagLongPress(e.nativeEvent))}
      onTagDelete={onTagDelete && ((e) => onTagDelete(e.nativeEvent))}
      onExpandedChange={onExpandedChange && ((e) => onExpandedChange(e.nativeEvent))}
      onSelectionChange={onSelectionChange && ((e) => onSelectionChange(JSON.parse(e.nativeEvent.itemsJSON)))}
      onContentHeightChange={onContentHeightChange && ((e) => onContentHeightChange(e.nativeEvent.height))}
    />
  );
});
