/**
 * The subtitle and the trailing accessory image of a tag (`CYLMenuStyle.showsSubtitle`, `trailingAccessoryImage`), shared by
 * the section model (model.js) and the flat tags (tag-model.js). No `wx` calls: the tests run it under Node.
 */
const symbols = require('./symbols.js');

/** UIColor.secondaryLabel and UIColor.tertiaryLabel, light and dark. */
const SECONDARY_LABEL = { light: 'rgba(60, 60, 67, 0.6)', dark: 'rgba(235, 235, 245, 0.6)' };
const TERTIARY_LABEL = { light: 'rgba(60, 60, 67, 0.3)', dark: 'rgba(235, 235, 245, 0.3)' };
/** The default size of the subtitle font, px (iOS: the system font of 13 points). */
const SUBTITLE_FONT_SIZE = 13;
/** The space between the title and the subtitle, px. */
const SUBTITLE_SPACING = 2;
/** Symbol names that point the other way in a right-to-left list, as SF Symbols' direction-aware names do. */
const DIRECTION_AWARE = /\.(forward|backward)(\.|$)/;

/** Whether a background color is drawn: set, and not transparent. */
function isFilled(color) {
  if (!color || color === 'transparent') return false;
  const alpha = /^rgba\([^)]*,\s*([\d.]+)\s*\)$/i.exec(color);
  return !(alpha && Number(alpha[1]) === 0);
}

/**
 * The color of the subtitle or the accessory: a disabled tag dims both with its title; else the color set; else the
 * title's color on a selected tag with a filled background, and the label color `defaults` of the color mode elsewhere.
 */
function decorationColor({ color, defaults, state, titleColor, background, dark }) {
  if (state === 'disabled') return titleColor;
  if (color) return color;
  if (state === 'selected' && isFilled(background)) return titleColor;
  return dark ? defaults.dark : defaults.light;
}

/**
 * What draws the accessory `image` in a box of `width` x `height`: {accessoryImage} or, for a symbol without a drawing,
 * {accessoryGlyph}, with {accessoryStyle} at the trailing edge, `offset` px from it, centered vertically. A
 * "system:<name>" symbol is tinted with `color`; an image file is drawn as it is (an `<image>` cannot tint a file).
 */
function accessoryView({ image, color, width, height, offset, rtl }) {
  const system = /^system:(.+)$/.exec(image);
  const uri = system ? symbols.symbolURI(system[1], color) : image;
  const mirrored = rtl && !!system && DIRECTION_AWARE.test(system[1]);
  const style = `position: absolute; top: 50%; ${rtl ? 'left' : 'right'}: ${offset}px; width: ${width}px; height: ${height}px; `
    + `transform: translateY(-50%)${mirrored ? ' scaleX(-1)' : ''}`;
  if (uri) return { accessoryImage: uri, accessoryStyle: style };
  return { accessoryGlyph: symbols.glyph(system[1]), accessoryStyle: `${style}; color: ${color}; line-height: ${height}px; text-align: center` };
}

module.exports = { SECONDARY_LABEL, TERTIARY_LABEL, SUBTITLE_FONT_SIZE, SUBTITLE_SPACING, isFilled, decorationColor, accessoryView };
