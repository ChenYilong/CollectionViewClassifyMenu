import {
  codegenNativeComponent,
  codegenNativeCommands,
  type HostComponent,
  type ViewProps,
  type CodegenTypes,
} from 'react-native';

export type TagEvent = Readonly<{
  section: CodegenTypes.Int32;
  item: CodegenTypes.Int32;
  title: string;
}>;

export type PositionEvent = Readonly<{
  section: CodegenTypes.Int32;
  item: CodegenTypes.Int32;
}>;

export type ExpansionEvent = Readonly<{
  section: CodegenTypes.Int32;
  expanded: boolean;
}>;

export type SelectionEvent = Readonly<{
  /** JSON array of { section, item, title } (codegen has no arrays of objects in events here). */
  itemsJSON: string;
}>;

export type ContentHeightEvent = Readonly<{
  height: CodegenTypes.Double;
}>;

export interface NativeProps extends ViewProps {
  /** The configuration dictionary of the native CYLTagListView, as JSON ("asset:<name>" = a file of the app bundle). */
  configuration: string;
  /** Animation speed; 0 keeps each animation's own speed. */
  animationSpeed?: CodegenTypes.WithDefault<CodegenTypes.Float, 0>;
  animationLoops?: CodegenTypes.WithDefault<boolean, false>;
  /** What a bar the list does not know covers at the screen's bottom, in points; the list scrolls clear of it. */
  bottomOverlayInset?: CodegenTypes.WithDefault<CodegenTypes.Float, 0>;
  /** The host's display mode of the animated icons: 'aspectFit', 'aspectFill' or 'scaleToFill'; unset: the native default. */
  animationContentMode?: string;
  onTagTap?: CodegenTypes.DirectEventHandler<TagEvent>;
  /** A long press that the list reports (the built-in `report` action, or a `handler` action). */
  onTagLongPress?: CodegenTypes.DirectEventHandler<TagEvent>;
  /** A deletable item was removed by its delete indicator: where it was. */
  onTagDelete?: CodegenTypes.DirectEventHandler<PositionEvent>;
  /** A section was expanded or collapsed. */
  onExpandedChange?: CodegenTypes.DirectEventHandler<ExpansionEvent>;
  onSelectionChange?: CodegenTypes.DirectEventHandler<SelectionEvent>;
  onContentHeightChange?: CodegenTypes.DirectEventHandler<ContentHeightEvent>;
}

interface NativeCommands {
  playAll: (viewRef: React.ElementRef<HostComponent<NativeProps>>) => void;
}

export const Commands: NativeCommands = codegenNativeCommands<NativeCommands>({
  supportedCommands: ['playAll'],
});

export default codegenNativeComponent<NativeProps>('CylTagListView');
