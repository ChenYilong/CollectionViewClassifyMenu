import { describe, it, expect } from '@ohos/hypium';
import { cylAnimatorScaleIsOff } from '../main/ets/demos/CYLReduceMotion';

/** The backdrop's Reduce Motion signal, the animator duration scale. */
export default function reduceMotionTest() {
  describe('CYLReduceMotion', () => {
    // UNVERIFIED (2026-12-06, written statically on Linux, not built): the backdrop's Reduce Motion reads the animator scale.
    it('readsTheAnimatorScaleAsReduceMotion', 0, () => {
      expect(cylAnimatorScaleIsOff('0')).assertTrue();
      expect(cylAnimatorScaleIsOff('0.0')).assertTrue();
      expect(cylAnimatorScaleIsOff('1')).assertFalse();
      expect(cylAnimatorScaleIsOff('0.5')).assertFalse();
      expect(cylAnimatorScaleIsOff('')).assertFalse();
      expect(cylAnimatorScaleIsOff('off')).assertFalse();
    });
  });
}
