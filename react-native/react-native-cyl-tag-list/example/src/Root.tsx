import App from './App';
import ManyTagsPage from './ManyTagsPage';

/** Launch props (Android intent extras, MainActivity.getLaunchOptions): `cylPerfTags` opens the many-tags page (issue #9). */
export type RootProps = { cylPerfTags?: number; cylPerfMode?: string };

export default function Root({ cylPerfTags, cylPerfMode }: Readonly<RootProps>) {
  if (cylPerfTags && cylPerfTags > 0)
    return <ManyTagsPage tags={cylPerfTags} sizesToContent={cylPerfMode === 'content'} />;
  return <App />;
}
