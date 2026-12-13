import { describe, it, expect } from '@ohos/hypium';
import {
  CYLClassifyMenuViewController, CYLMenuStyle, CYLMultipleFilterController, CYLTagAnimationContentMode, CYLTagButton,
  CYLTagListState
} from 'cyl-collection-view-classify-menu';

class FillList extends CYLTagListState {
  tagItemAnimationViewContentMode(): ImageFit {
    return ImageFit.Fill;
  }
}

/**
 * The display mode of a tag's animated icon, as iOS and Android (CYLTabBarController's `tabBarItemAnimationViewContentMode()`
 * for tags): the tag's style value, else its host's open `tagItemAnimationViewContentMode()`, else `ImageFit.Contain`; the
 * configuration key `animationContentMode` takes the three names in any case and ignores anything else.
 */
export default function tagAnimationContentModeTest() {
  describe('CYLTagAnimationContentMode', () => {
    it('theDefaultIsAspectFitEverywhere', 0, () => {
      expect(new CYLTagButton().tagItemAnimationViewContentMode()).assertEqual(ImageFit.Contain);
      expect(new CYLTagListState().tagItemAnimationViewContentMode()).assertEqual(ImageFit.Contain);
      expect(new CYLClassifyMenuViewController().tagItemAnimationViewContentMode()).assertEqual(ImageFit.Contain);
      expect(new CYLMultipleFilterController().tagItemAnimationViewContentMode()).assertEqual(ImageFit.Contain);
    });

    it('theTagsStyleComesBeforeItsHost', 0, () => {
      const button = new CYLTagButton();
      button.contentModeHost = new FillList();
      expect(button.tagItemAnimationViewContentMode()).assertEqual(ImageFit.Fill);
      const style = new CYLMenuStyle();
      style.animationContentMode = ImageFit.Cover;
      button.style = style;
      expect(button.tagItemAnimationViewContentMode()).assertEqual(ImageFit.Cover);
      expect(button.style.copy().animationContentMode).assertEqual(ImageFit.Cover);
    });

    // PR #74 review: a wrapper (Flutter's `tagItemAnimationViewContentMode()`) gives the list its mode; the style comes first.
    it('aWrappersModeComesAfterTheListsStyle', 0, () => {
      const list = new CYLTagListState();
      list.hostContentMode = ImageFit.Fill;
      expect(list.tagItemAnimationViewContentMode()).assertEqual(ImageFit.Fill);
      const style = new CYLMenuStyle();
      style.animationContentMode = ImageFit.Cover;
      list.style = style;
      expect(list.tagItemAnimationViewContentMode()).assertEqual(ImageFit.Cover);
      list.hostContentMode = undefined;
      list.style = new CYLMenuStyle();
      expect(list.tagItemAnimationViewContentMode()).assertEqual(ImageFit.Contain);
    });

    it('theConfigurationKeyTakesTheThreeNamesOnly', 0, () => {
      const names: string[] = ['aspectFit', 'AspectFill', 'scaletofill'];
      const fits: ImageFit[] = [ImageFit.Contain, ImageFit.Cover, ImageFit.Fill];
      for (let i = 0; i < names.length; i++) {
        const list = CYLTagListState.withConfiguration(
          JSON.parse(`{"style":{"animationContentMode":"${names[i]}"},"sections":[{"items":["a"]}]}`) as Record<string, Object>);
        expect(list.style.animationContentMode).assertEqual(fits[i]);
        expect(list.tagItemAnimationViewContentMode()).assertEqual(fits[i]);
      }
      for (const value of ['"center"', '1']) {
        const list = CYLTagListState.withConfiguration(
          JSON.parse(`{"style":{"animationContentMode":${value}},"sections":[{"items":["a"]}]}`) as Record<string, Object>);
        expect(list.style.animationContentMode === undefined).assertTrue();
      }
      expect(CYLTagAnimationContentMode.named('fill') === undefined).assertTrue();
    });
  });
}
