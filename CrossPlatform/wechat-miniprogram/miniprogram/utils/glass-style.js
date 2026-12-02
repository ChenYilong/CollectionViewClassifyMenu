/**
 * The example's one switch between Liquid Glass and flat, for its tag lists and CYLTabBar (docs/instructions/
 * examples.md, "Liquid Glass first, and an animated gradient behind the tab bar"; the iOS example's
 * CYLExampleAppearance). It is on, Liquid Glass, at launch. The backdrop is components/cyl-backdrop.
 */
const state = { glass: true, still: false };

function isGlass() {
  return state.glass;
}

function setGlass(glass) {
  state.glass = !!glass;
}

/** True in screenshot and automated runs (launched with ?still=1): the waves stay on their first frame. */
function isStill() {
  return state.still;
}

/** App.onLaunch's options. */
function launch(options) {
  state.still = !!(options && options.query && String(options.query.still) === '1');
}

/** What the switch changes on a tag list: the tags and section cards, and a clear list so that the backdrop shows. */
function tagStyle() {
  const look = state.glass ? 'liquidGlass' : 'flat';
  return { backgroundStyle: look, sectionBackgroundStyle: look, backgroundColor: '#00000000' };
}

/** A copy of a tag list configuration in the current look; no colour of a tag or a title is set. */
function styled(configuration) {
  return Object.assign({}, configuration, { style: Object.assign({}, configuration.style, tagStyle()) });
}

/**
 * A copy of a pushed page's tag list style in the current look. Its own colours stay, as in the iOS example, which
 * restyles every pushed page (CYLExampleAppearance); there is no backdrop there, so its background stays too.
 */
function look(style) {
  const name = state.glass ? 'liquidGlass' : 'flat';
  return Object.assign({}, style, { backgroundStyle: name, sectionBackgroundStyle: name });
}

/** A copy of a pushed page's tag list configuration in the current look; null stays null. */
function restyled(configuration) {
  return configuration && Object.assign({}, configuration, { style: look(configuration.style) });
}

/** CYLTabBarControllerStyleType in the current look. */
function tabBarStyleType() {
  return state.glass ? 'liquidGlass' : 'flatDesign';
}

module.exports = { isGlass, setGlass, isStill, launch, tagStyle, styled, look, restyled, tabBarStyleType };
