/**
 * Issue #9: the many-tags page's data (sections of 1,000 tags, five title shapes, a badge on every seventh), the same as the
 * other platforms' measuring pages; a module of its own so tests can use it without the Page runtime.
 */
const PER_SECTION = 1000;

// NOLOCALIZE-BEGIN: sample data, the same as the native examples.
function title(n) {
  switch (n % 5) {
    case 0: return `标签${n}`;
    case 1: return `Tag ${n}`;
    case 2: return `🍜 美食 ${n}`;
    case 3: return `一个相当长的标签标题，用来测试宽度上限 ${n}`;
    default: return `上海 Shanghai ${n}`;
  }
}

/** `tags` tags in sections of 1,000 (the configuration of cyl-tag-list). */
function configuration(tags) {
  const sections = [];
  for (let section = 0; section * PER_SECTION < tags; section += 1) {
    const items = [];
    for (let item = 0; item < PER_SECTION && section * PER_SECTION + item < tags; item += 1) {
      const n = section * PER_SECTION + item;
      items.push(n % 7 === 0 ? { title: title(n), badgeValue: `${item % 100}` } : { title: title(n) });
    }
    sections.push({ title: `分组 ${section}`, items });
  }
  return { sections };
}
// NOLOCALIZE-END

module.exports = { configuration, PER_SECTION };
