import { readFileSync } from 'fs';
import { join } from 'path';
import { describe, expect, it } from '@jest/globals';

// A source contract, not a behaviour test (nothing runs the ArkTS code here): every event the spec declares must be emitted by
// the HarmonyOS component under the name codegen-harmony generates (`onTagLongPress` -> `tagLongPress`). A new event added to
// the spec without the ArkTS side fails here, which is how the long press, delete and expand events were missed.
const root = join(__dirname, '..', '..');
const spec = readFileSync(join(root, 'src', 'CylTagListViewNativeComponent.ts'), 'utf8');
const ets = readFileSync(join(root, 'harmony', 'CylTagListRNView.ets'), 'utf8');

describe('the HarmonyOS component', () => {
  const events = [...spec.matchAll(/^\s+on([A-Z]\w*)\?: CodegenTypes\.DirectEventHandler/gm)].map(
    (m) => m[1]!.charAt(0).toLowerCase() + m[1]!.slice(1)
  );

  it('reads the events from the spec', () => {
    expect(events).toEqual(
      expect.arrayContaining([
        'tagTap',
        'tagLongPress',
        'tagDelete',
        'expandedChange',
        'selectionChange',
        'contentHeightChange',
      ])
    );
  });

  it('emits every event of the spec', () => {
    for (const event of events) {
      expect(ets).toContain(`emit('${event}'`);
    }
  });

  // A source contract (the ArkTS is not run here): the two props the spec declares besides the configuration must reach the core.
  it('passes bottomOverlayInset and animationContentMode to the core', () => {
    expect(spec).toContain('bottomOverlayInset?');
    expect(spec).toContain('animationContentMode?');
    expect(ets).toContain('this.tagList.bottomOverlayInset = raw.bottomOverlayInset');
    expect(ets).toContain('this.tagList.hostContentMode');
  });

  it('declares the HarmonyOS codegen config', () => {
    const pkg = JSON.parse(readFileSync(join(root, 'package.json'), 'utf8'));
    expect(pkg.harmony.codegenConfig.specPaths).toEqual(['./src/CylTagListViewNativeComponent.ts']);
  });
});
