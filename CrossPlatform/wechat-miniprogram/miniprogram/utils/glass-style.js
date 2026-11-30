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

/** CYLTabBarControllerStyleType in the current look. */
function tabBarStyleType() {
  return state.glass ? 'liquidGlass' : 'flatDesign';
}

module.exports = { isGlass, setGlass, isStill, launch, tagStyle, styled, tabBarStyleType };
