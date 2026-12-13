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

/**
 * The many-animations screen of issue #9: the 动效 tab's sections (Lottie, PAG, Rive, GIF and static tab images) repeated
 * `repeat` times, as Android's CYLManyAnimationsActivity (`repeat` 100). `demoSections` is the 动效 tab's sections.
 */
function animationsConfiguration(demoSections, repeat) {
  const sections = [];
  for (let pass = 0; pass < repeat; pass += 1) {
    demoSections.forEach((section) => sections.push({ ...section, title: `${section.title} · ${pass + 1}` }));
  }
  return { sections };
}

/**
 * Frames from `requestAnimationFrame` times (ms): the frame count, the frames per second and the longest gap over
 * `[start, end]`. The measuring page's meter reports it every 2 s, as the HarmonyOS page's meter does.
 */
function frameStats(times, start, end) {
  let longest = 0;
  for (let i = 1; i < times.length; i += 1) longest = Math.max(longest, times[i] - times[i - 1]);
  const span = Math.max(1, end - start);
  return { frames: times.length, fps: Math.round((times.length * 10000) / span) / 10, longest: Math.round(longest) };
}

module.exports = { configuration, animationsConfiguration, frameStats, PER_SECTION };
