/**
 * The style keys the example's one switch changes, for every tag list: the tags and the section cards in Liquid Glass or
 * flat, and a clear list so that the backdrop shows behind it.
 */
export const glassStyle = (glass: boolean) => ({
  backgroundStyle: glass ? 'liquidGlass' : 'flat',
  sectionBackgroundStyle: glass ? 'liquidGlass' : 'flat',
  backgroundColor: '#00000000',
});
