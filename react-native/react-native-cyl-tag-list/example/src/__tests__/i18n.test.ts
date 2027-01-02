import { describe, expect, it, jest } from '@jest/globals';

jest.mock('react-native', () => ({
  I18nManager: { getConstants: () => ({ localeIdentifier: 'en_US' }) },
  NativeModules: {},
  Platform: { OS: 'android' },
  Settings: { get: () => undefined },
}));

import { demoTagNames, dataTitle, language, shortTitle, t } from '../i18n';

describe('the example language and the shared data titles', () => {
  it('picks the iOS bundle language for a locale', () => {
    expect(language('en_US')).toBe('en');
    expect(language('zh-Hans-CN')).toBe('zh-Hans');
    expect(language('zh_CN')).toBe('zh-Hans');
    expect(language('zh-Hant-TW')).toBe('zh-Hant');
    expect(language('zh_HK')).toBe('zh-Hant');
  });

  it('shows the source titles of data.json and the places database in each language', () => {
    expect(dataTitle('川菜 扩展文字😀✨', 'en')).toBe('Sichuan extended text😀✨');
    expect(dataTitle('川菜 扩展文字😀✨', 'zh-Hant')).toBe('川菜 擴展文字😀✨');
    expect(dataTitle('川菜 扩展文字😀✨', 'zh-Hans')).toBe('川菜 扩展文字😀✨');
    expect(shortTitle('北京 🏙️ 扩展文字', 'en')).toBe('Beijing');
    expect(shortTitle('广州', 'zh-Hant')).toBe('廣州');
  });

  it('shows the demo tag names of the Tags page in Chinese, and as the key in English', () => {
    expect(demoTagNames['zh-Hans']).toEqual(expect.objectContaining({ Home: '首页', Calendar: '日历' }));
    expect(demoTagNames['zh-Hant']).toEqual(expect.objectContaining({ Home: '首頁', Calendar: '日曆' }));
    expect(Object.keys(demoTagNames['zh-Hant'])).toEqual(Object.keys(demoTagNames['zh-Hans']));
    expect(t('Home')).toBe('Home');
  });

  it('writes no demo tag name on the Tags page that skips t()', () => {
    const page = require('fs').readFileSync(require('path').join(__dirname, '..', 'TagListPage.tsx'), 'utf8');
    const literals = [...page.matchAll(/\b(?:item|animated)\('([^']+)'/g)].map((m: RegExpMatchArray) => m[1]);
    expect(literals).toEqual([]);
    const translated = [...page.matchAll(/\b(?:item|animated)\(t\('([^']+)'\)/g)].map(
      (m: RegExpMatchArray) => m[1] as string
    );
    expect(translated.length).toBeGreaterThan(20);
    expect(translated.filter((name) => !(name in demoTagNames['zh-Hans']))).toEqual([]);
  });
});
