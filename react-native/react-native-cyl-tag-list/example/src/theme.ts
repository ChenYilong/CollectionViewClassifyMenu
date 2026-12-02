import { useColorScheme } from 'react-native';

/**
 * The colours the example draws itself, for the system's light and dark appearance (docs/instructions/examples.md, "The
 * backdrop behind CYLTabBar"). The tag lists and the tab bar keep their own appearance.
 */
const LIGHT = {
  backdropStart: '#A6FFE7',
  backdropEnd: '#B8B9CA',
  // The two waves' opacities. The dark page uses lower ones, so that the waves do not make it read as bright.
  waveOpacities: [0.25, 0.4] as [number, number],
  text: '#000000',
  secondaryText: '#3C3C43',
  link: '#0050A8',
  panel: 'rgba(255,255,255,0.85)',
  sheet: '#FFFFFF',
};

const DARK: typeof LIGHT = {
  backdropStart: '#00033F',
  backdropEnd: '#005B6B',
  waveOpacities: [0.12, 0.2],
  text: '#FFFFFF',
  secondaryText: '#C7C7CC',
  link: '#FFFFFF',
  panel: 'rgba(0,3,63,0.82)',
  sheet: '#1C1C1E',
};

export const useTheme = () => (useColorScheme() === 'dark' ? DARK : LIGHT);
