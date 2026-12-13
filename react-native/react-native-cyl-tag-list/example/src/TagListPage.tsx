import { useRef, useState } from 'react';
import { Button, ScrollView, StyleSheet, Switch, Text, View } from 'react-native';
import Slider from './Slider';
import { t } from './i18n';
import { glassStyle } from './glassStyle';
import { useTheme } from './theme';
import { CylTagListView, type CylTagListHandle } from 'cyl-collection-view-classify-menu-react-native';

const item = (title: string, image?: string) => ({ title, image });
// Lottie files of CYLTabBarController's tab icons, in the app bundle: the engine plays them.
const animated = (title: string, file: string) => ({ title, animation: `asset:${file}` });

const configuration = {
  selectionMode: 'multiple',
  defaultVisibleRows: 3,
  foldControl: { position: 'tail', content: 'icon' },
  // The list's own title, icon only, as the iOS example's fold styles screen (titleImage, titlePosition, titleStyle).
  titleImage: 'system:heart',
  titlePosition: 'topLeading',
  titleStyle: { normal: { textColor: '#07C160', iconColor: '#07C160' } },
  style: {
    backgroundStyle: 'liquidGlass',
    itemHeight: 36,
    imageSize: '{18, 18}',
    normal: { borderColor: '#D1D1D6', borderWidth: 1 },
    selected: { backgroundColor: '#E6F8F5', textColor: '#2AB9A0', borderColor: '#2AB9A0' },
  },
  sections: [
    {
      title: 'Lottie · pod CYLTabBarController/Lottie',
      items: [
        animated(t('Home'), 'tab_home_animate.json'),
        animated(t('Messages'), 'tab_message_animate.json'),
        animated(t('Search'), 'tab_search_animate.json'),
        animated(t('Me'), 'tab_me_animate.json'),
      ],
    },
    {
      title: 'Rive · pod CYLTabBarController/Rive',
      items: [
        // Rive state machines and inputs, as on the other platforms: without them the player drives the default input
        // "active", which these files do not have, so nothing plays.
        {
          ...animated(t('Home'), 'house.riv'),
          // house.riv moves when its number input Rooms changes (Android since CYLTabBarController 3f262501).
          animationOptions: { stateMachine: 'State Machine 1', numberInput: 'Rooms', values: '3,4,5,6' },
        },
        {
          ...animated(t('Done'), 'check.riv'),
          animationOptions: { stateMachine: 'State Machine 1', triggerInput: 'Check' },
        },
        {
          ...animated(t('Menu'), 'menu_button.riv'),
          animationOptions: { stateMachine: 'State Machine', input: 'isOpen', duration: '0' },
        },
      ],
    },
    {
      // SVGA, as the iOS example's svga section: it plays once at its own speed (CYLTabBarController's SVGA player has
      // no speed or loop API yet).
      title: 'SVGA · pod CYLAnimatedItem/SVGA',
      items: [
        animated(t('Home'), 'tab_home.svga'),
        animated(t('Search'), 'tab_search.svga'),
        animated(t('Messages'), 'tab_chat.svga'),
        animated(t('Me'), 'tab_profile.svga'),
      ],
    },
    {
      title: 'Tags',
      items: [
        // Badges: a dot, a number, and a text badge with its own colour.
        { ...item(t('Home'), 'system:house'), badgeValue: '' },
        { ...item(t('Search'), 'system:magnifyingglass'), badgeValue: '8' },
        {
          ...item(t('Messages'), 'system:message'),
          badgeValue: 'NEW',
          badgeAttributes: { color: '#007AFF' },
        },
        item(t('Profile'), 'system:person'),
        item(t('Favorites'), 'system:star'),
        item(t('Settings'), 'system:gearshape'),
        item(t('Camera'), 'system:camera'),
        item(t('Music'), 'system:music.note'),
        item(t('Maps'), 'system:map'),
        item(t('Calendar'), 'system:calendar'),
      ],
    },
  ],
};

/** The page's sections and style, for the many-animations measuring mode of ManyTagsPage (issue #9). */
export const tagListConfiguration = configuration;

export default function TagListPage({ glass, bottomInset }: { glass: boolean; bottomInset: number }) {
  const color = { color: useTheme().text };
  const list = useRef<CylTagListHandle>(null);
  const [speed, setSpeed] = useState(1);
  const [loops, setLoops] = useState(false);
  const [height, setHeight] = useState(1);
  const [status, setStatus] = useState('');
  return (
    <View style={styles.container}>
      {/* Above the list and outside its scroll view: Play all is on the first screen. */}
      <View style={styles.controls}>
        <Text testID="speedLabel" style={color}>
          {t('Speed')} {speed.toFixed(2)}x
        </Text>
        <Slider value={speed} onChange={setSpeed} />
        <View style={styles.row}>
          <Text style={color}>{t('Loop')}</Text>
          <Switch
            testID="loopSwitch"
            value={loops}
            onValueChange={(value) => {
              setLoops(value);
              // As the other examples: turning the loop on plays every icon again (after the prop reached the list).
              if (value) setTimeout(() => list.current?.playAll(), 0);
            }}
          />
          <View style={styles.spacer} />
          <Button testID="playAll" title={t('Play all')} onPress={() => list.current?.playAll()} />
        </View>
        <Text testID="status" style={color}>
          {status}
        </Text>
      </View>
      <ScrollView contentContainerStyle={{ paddingBottom: bottomInset }}>
        <CylTagListView
          ref={list}
          testID="tagList"
          style={{ height }}
          configuration={{ ...configuration, style: { ...configuration.style, ...glassStyle(glass) } }}
          animationSpeed={speed}
          animationLoops={loops}
          onContentHeightChange={setHeight}
          onTagTap={(tag) => setStatus(`${t('Tapped')} ${tag.title}`)}
          onSelectionChange={(items) => setStatus(`${t('Selected')}: ${items.map((i) => i.title).join(', ')}`)}
        />
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1 },
  // Room for the tab bar and its raised plus button below the page.
  controls: { padding: 16, gap: 8 },
  row: { flexDirection: 'row', alignItems: 'center', gap: 8 },
  spacer: { flex: 1 },
});
