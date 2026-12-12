import { useState } from 'react';
import { Platform, StatusBar, StyleSheet, Switch, Text, useColorScheme, View } from 'react-native';
import Backdrop from './Backdrop';
import { CYLTabBar, type CYLTabBarItem, type CYLTabBarPlusButton } from 'cyl-tab-bar-controller-react-native';
import TagListPage from './TagListPage';
import ClassifyPage from './ClassifyPage';
import { t } from './i18n';
import { launchTab } from './launchOptions';
import { useTheme } from './theme';

/**
 * The example's shell is CYLTabBarController's React Native component, as the iOS and Flutter examples use
 * CYLTabBarController: each tab is a page of the tag list demos.
 */
// SF Symbols on iOS; on Android, vector drawables of the example (res/drawable/cyl_tab_*.xml).
const icon = (symbol: string, drawable: string) => (Platform.OS === 'ios' ? symbol : drawable);
const ITEMS: CYLTabBarItem[] = [
  {
    title: t('Tags'),
    image: icon('system:tag', 'cyl_tab_tag'),
    selectedImage: icon('system:tag.fill', 'cyl_tab_tag'),
    identifier: 'tags',
  },
  {
    title: t('Classify'),
    image: icon('system:square.grid.2x2', 'cyl_tab_classify'),
    selectedImage: icon('system:square.grid.2x2.fill', 'cyl_tab_classify'),
    identifier: 'classify',
  },
];

// The raised plus button with a page of its own (CYLTabBarController's example: CYLPlusButtonSubclass).
const PLUS_BUTTON: CYLTabBarPlusButton = {
  title: t('Post'),
  image: require('./assets/post_normal.png'),
  selectedImage: require('./assets/post_highlight.png'),
  // The tab titles' size, so the plus button's title sits on their baseline.
  titleFont: 10,
  index: 1,
  size: [55, 80],
  imageSize: [55, 55],
  centerYOffset: -14,
  alignsTitle: true,
  identifier: 'plus',
  pageIdentifier: 'plus',
};

// How far the raised plus button rises above the bar's top edge: its half height above the center of the bar's 49 pt
// content (the bar's onLayout height covers the bar only), moved up by centerYOffset. The pages pad their scroll content
// by the bar's height plus this, so the last row can scroll clear of the button (iOS UI test CylTagListExampleUITests).
const BAR_CONTENT_HEIGHT = 49;
const PLUS_BUTTON_BULGE = Math.max(
  0,
  Math.ceil((PLUS_BUTTON.size?.[1] ?? 0) / 2 - BAR_CONTENT_HEIGHT / 2 - (PLUS_BUTTON.centerYOffset ?? 0))
);

export default function App() {
  const theme = useTheme();
  const dark = useColorScheme() === 'dark';
  const [selectedIndex, setSelectedIndex] = useState(Number(launchTab ?? 0));
  const [plusSelected, setPlusSelected] = useState(false);
  // One switch for the tag lists and the tab bar; Liquid Glass is shown first.
  const [glass, setGlass] = useState(true);
  // UNVERIFIED: the bar's laid-out height (83 until the native bar reports its own); the pages scroll clear of it.
  const [barHeight, setBarHeight] = useState(83);
  let page;
  if (plusSelected) {
    page = (
      <Placeholder
        testID="plusPage"
        title={t('Post')}
        text={t('The plus button page')}
        detail={t('The raised plus button has a page of its own (pageIdentifier: plus); tap a tab to go back')}
      />
    );
  } else if (selectedIndex === 1) {
    page = <ClassifyPage glass={glass} bottomInset={barHeight + PLUS_BUTTON_BULGE} />;
  } else {
    page = <TagListPage glass={glass} bottomInset={barHeight + PLUS_BUTTON_BULGE} />;
  }
  return (
    <View style={[styles.container, { backgroundColor: theme.backdropStart }]}>
      {/* UNVERIFIED (needs a run): dark text on the light backdrop, light text on the dark one. React Native 0.88 draws
          under a transparent status bar by itself (no translucent or backgroundColor props). */}
      <StatusBar barStyle={dark ? 'light-content' : 'dark-content'} />
      <Backdrop />
      <View style={styles.page}>
        <View style={styles.glassRow}>
          <Text style={{ color: theme.text }}>{t('Liquid Glass')}</Text>
          <Switch testID="glassSwitch" accessibilityLabel={t('Liquid Glass')} value={glass} onValueChange={setGlass} />
        </View>
        {page}
      </View>
      <CYLTabBar
        // A new bar when the style changes: the style is read when the native bar is built.
        key={glass ? 'liquidGlass' : 'flatDesign'}
        styleType={glass ? 'liquidGlass' : 'flatDesign'}
        style={styles.tabBar}
        onLayout={(event) => setBarHeight(event.nativeEvent.layout.height)}
        items={ITEMS}
        plusButton={PLUS_BUTTON}
        selectedIndex={plusSelected ? -1 : selectedIndex}
        onTabSelect={(index) => {
          setPlusSelected(index < 0);
          if (index >= 0) setSelectedIndex(index);
        }}
      />
    </View>
  );
}

function Placeholder({ title, text, detail, testID }: { title: string; text: string; detail: string; testID: string }) {
  const color = { color: useTheme().text };
  return (
    <View testID={testID} style={styles.placeholder}>
      <Text accessibilityRole="header" style={[styles.placeholderTitle, color]}>
        {title}
      </Text>
      <Text style={[styles.placeholderText, color]}>{text}</Text>
      <Text style={[styles.placeholderDetail, color]}>{detail}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1 },
  glassRow: { flexDirection: 'row', justifyContent: 'flex-end', alignItems: 'center', gap: 8, paddingHorizontal: 16 },
  page: { flex: 1, paddingTop: 60 },
  tabBar: { position: 'absolute', left: 0, right: 0, bottom: 0 },
  placeholder: { flex: 1, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 32 },
  placeholderTitle: { fontSize: 22, fontWeight: '600', marginBottom: 12 },
  placeholderText: { fontSize: 16, marginBottom: 8 },
  placeholderDetail: { fontSize: 14, textAlign: 'center' },
});
