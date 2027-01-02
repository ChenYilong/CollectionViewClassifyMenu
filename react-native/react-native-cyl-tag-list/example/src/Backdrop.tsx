import { useEffect, useRef, useState } from 'react';
import {
  AccessibilityInfo,
  Animated,
  AppState,
  Easing,
  StyleSheet,
  View,
  useWindowDimensions,
  type ImageSourcePropType,
} from 'react-native';
import { stillBackdrop } from './launchOptions';
import { useTheme } from './theme';

/** The waves' colour, the same in light and dark; their opacity is the theme's. */
const WAVE_COLOR = '#00FFBC';

const WAVE_HEIGHT = 240;

type WaveProps = { source: ImageSourcePropType; opacity: number; seconds: number; reverse?: boolean; still: boolean };

/** One wave layer: two copies side by side, moved by one width in a loop, so there is no seam. */
function Wave({ source, opacity, seconds, reverse, still }: WaveProps) {
  const { width } = useWindowDimensions();
  const progress = useRef(new Animated.Value(0)).current;
  useEffect(() => {
    progress.setValue(0);
    if (still) return undefined;
    const loop = Animated.loop(
      Animated.timing(progress, { toValue: 1, duration: seconds * 1000, easing: Easing.linear, useNativeDriver: true })
    );
    loop.start();
    return () => loop.stop();
  }, [progress, seconds, still, width]);
  const translateX = progress.interpolate({ inputRange: [0, 1], outputRange: reverse ? [-width, 0] : [0, -width] });
  return (
    <Animated.View style={[styles.wave, { width: width * 2, opacity, transform: [{ translateX }] }]}>
      {[0, 1].map((copy) => (
        <Animated.Image
          key={copy}
          source={source}
          resizeMode="stretch"
          tintColor={WAVE_COLOR}
          style={{ width, height: WAVE_HEIGHT }}
        />
      ))}
    </Animated.View>
  );
}

/**
 * The page behind CYLTabBar: a diagonal gradient, light or dark with the system, with two waves travelling in opposite directions. It is still when the
 * system reduces motion, in screenshot and UI test runs, and while the app is not active.
 */
export default function Backdrop() {
  const theme = useTheme();
  const [reduceMotion, setReduceMotion] = useState(false);
  const [active, setActive] = useState(true);
  useEffect(() => {
    AccessibilityInfo.isReduceMotionEnabled().then(setReduceMotion);
    const motion = AccessibilityInfo.addEventListener('reduceMotionChanged', setReduceMotion);
    const state = AppState.addEventListener('change', (next) => setActive(next === 'active'));
    return () => {
      motion.remove();
      state.remove();
    };
  }, []);
  const still = stillBackdrop || reduceMotion || !active;
  return (
    <View
      style={[
        styles.backdrop,
        {
          experimental_backgroundImage: `linear-gradient(to bottom right, ${theme.backdropStart}, ${theme.backdropEnd})`,
        },
      ]}
      pointerEvents="none"
      accessibilityElementsHidden
      importantForAccessibility="no-hide-descendants"
    >
      <Wave source={require('./assets/wave_a.png')} opacity={theme.waveOpacities[0]} seconds={8} still={still} />
      <Wave
        source={require('./assets/wave_b.png')}
        opacity={theme.waveOpacities[1]}
        seconds={12}
        reverse
        still={still}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  backdrop: {
    position: 'absolute',
    top: 0,
    right: 0,
    bottom: 0,
    left: 0,
    overflow: 'hidden',
  },
  wave: { position: 'absolute', left: 0, bottom: 0, height: WAVE_HEIGHT, flexDirection: 'row' },
});
