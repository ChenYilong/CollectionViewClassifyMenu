import App from './App';
import ManyTagsPage from './ManyTagsPage';

/**
 * Launch props (Android intent extras, MainActivity.getLaunchOptions): `cylPerfTags` opens the many-tags page (issue #9),
 * `cylPerfAnimations` its many-animations mode.
 */
export type RootProps = { cylPerfTags?: number; cylPerfMode?: string; cylPerfAnimations?: number };

export default function Root({ cylPerfTags, cylPerfMode, cylPerfAnimations }: Readonly<RootProps>) {
  if ((cylPerfTags && cylPerfTags > 0) || (cylPerfAnimations && cylPerfAnimations > 0))
    return (
      <ManyTagsPage
        tags={cylPerfTags ?? 0}
        sizesToContent={cylPerfMode === 'content'}
        animationRepeat={cylPerfAnimations ?? 0}
      />
    );
  return <App />;
}
