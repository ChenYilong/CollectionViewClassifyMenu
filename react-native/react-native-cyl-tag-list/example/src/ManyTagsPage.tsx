import { useMemo, useRef, useState } from 'react';
import { Platform, ScrollView, StyleSheet, View } from 'react-native';
import { CylTagListView, type CylTagListConfiguration } from 'cyl-collection-view-classify-menu-react-native';
import { tagListConfiguration } from './TagListPage';

/**
 * Issue #9 (标签太多的时候卡顿): the native tag list with many tags, for measuring from adb, the same data as the native examples'
 * many-tags screens (iOS CYLManyTagsPerformanceViewController, Android CYLManyTagsScreen, Flutter many_tags_page.dart):
 * sections of 1,000 tags, titles in five shapes, a badge on every seventh.
 *
 * Android: `adb shell am start -n cyltaglist.example/.MainActivity --ei cylPerfTags 10000` (add `--es cylPerfMode content`
 * to put the list in a ScrollView at its content height, sized by `onContentHeightChange`; otherwise it fills the screen and
 * scrolls itself). When the list first reports its content height, a `CYLPerf` line is logged (logcat tag `ReactNativeJS`).
 * `--ei cylPerfAnimations 100` shows the tag page's sections (Lottie, Rive, SVGA and plain tags) repeated 100 times instead,
 * as the native examples' many-animations screens (×1 … ×100).
 */
export function manyAnimationsConfiguration(repeat: number): CylTagListConfiguration {
  const { sections, style } = tagListConfiguration;
  return {
    selectionMode: 'multiple',
    style,
    sections: Array.from({ length: repeat }, (_, round) =>
      sections.map((section) => ({ ...section, title: `${section.title} · ${round + 1}` }))
    ).flat(),
  } as CylTagListConfiguration;
}

export function manyTagsConfiguration(tags: number): CylTagListConfiguration {
  const perSection = 1000;
  const sections = Math.max(1, Math.ceil(tags / perSection));
  const title = (n: number) =>
    [`标签${n}`, `Tag ${n}`, `🍜 美食 ${n}`, `一个相当长的标签标题，用来测试宽度上限 ${n}`, `上海 Shanghai ${n}`][
      n % 5
    ]!; // NOLOCALIZE: sample data
  return {
    sections: Array.from({ length: sections }, (_, section) => ({
      title: `分组 ${section}`, // NOLOCALIZE: sample data
      items: Array.from({ length: Math.min(perSection, tags - section * perSection) }, (__, item) => {
        const n = section * perSection + item;
        return n % 7 === 0 ? { title: title(n), badgeValue: `${item % 100}` } : { title: title(n) };
      }),
    })),
  } as CylTagListConfiguration;
}

type ManyTagsPageProps = { tags: number; sizesToContent: boolean; animationRepeat?: number };

export default function ManyTagsPage({ tags, sizesToContent, animationRepeat = 0 }: Readonly<ManyTagsPageProps>) {
  const configuration = useMemo(
    () => (animationRepeat > 0 ? manyAnimationsConfiguration(animationRepeat) : manyTagsConfiguration(tags)),
    [tags, animationRepeat]
  );
  const start = useRef(Date.now());
  const reported = useRef(false);
  const [height, setHeight] = useState(1);
  const onContentHeightChange = (value: number) => {
    if (sizesToContent) setHeight(value);
    if (reported.current) return;
    reported.current = true;
    const tagsLabel = animationRepeat > 0 ? `animations×${animationRepeat}` : String(tags);
    console.log(
      `CYLPerf platform=react-native-${Platform.OS} tags=${tagsLabel} ` +
        `mode=${sizesToContent ? 'content' : 'fill'} ` +
        `load=${Date.now() - start.current}ms contentHeight=${Math.round(value)}`
    );
  };
  const list = (
    <CylTagListView
      testID="manyTagsList"
      configuration={configuration}
      style={sizesToContent ? { height } : styles.fill}
      onContentHeightChange={onContentHeightChange}
    />
  );
  return <View style={styles.fill}>{sizesToContent ? <ScrollView>{list}</ScrollView> : list}</View>;
}

const styles = StyleSheet.create({ fill: { flex: 1 } });
