import { describe, it, expect } from '@ohos/hypium';
import {
  CYLFont, CYLIndexPath, CYLMenuDataSource, CYLMenuDelegate, CYLMenuFoldControl, CYLMenuFoldControlContent,
  CYLMenuFoldControlPosition, CYLMenuStyle, CYLSectionStyle, CYLTagListState, CYLTextMeasurer
} from 'cyl-collection-view-classify-menu';

const FIXED: CYLTextMeasurer = (text: string, font: CYLFont): number => Array.from(text).length * 10;

class CYLEventSource implements CYLMenuDataSource {
  numberOfSectionsInMenu = (): number => 1;
  menuNumberOfItemsInSection = (section: number): number => 30;
  menuTitleForSection = (section: number): string => 'Section';
  menuTitleForItem = (indexPath: CYLIndexPath): string => `Tag ${indexPath.item < 10 ? '0' : ''}${indexPath.item}`;
  /** Every tag can be deleted except the fifth. */
  menuItemIsDeletable = (indexPath: CYLIndexPath): boolean => indexPath.item !== 4;
}

/** What the Flutter and React Native HarmonyOS bridges listen to: the delegate of the list's state. */
class CYLEventRecorder implements CYLMenuDelegate {
  events: string[] = [];
  menuDidLongPressItem = (menu: Object, indexPath: CYLIndexPath): void => {
    this.events.push(`longPress ${indexPath.section}-${indexPath.item}`);
  };
  menuDidDeleteItem = (menu: Object, indexPath: CYLIndexPath): void => {
    this.events.push(`delete ${indexPath.section}-${indexPath.item}`);
  };
  menuDidChangeExpanded = (menu: Object, expanded: boolean, section: number): void => {
    this.events.push(`expanded ${section} ${expanded}`);
  };
}

function makeList(recorder: CYLEventRecorder): CYLTagListState {
  const list = new CYLTagListState();
  const style = new CYLMenuStyle();
  style.sectionStyle = CYLSectionStyle.plain;
  list.style = style;
  list.menuDataSource = new CYLEventSource();
  list.menuDelegate = recorder;
  list.setLayoutWidth(320);
  list.showsSectionHeaders = false;
  list.defaultVisibleRows = 2;
  list.foldControl = new CYLMenuFoldControl(CYLMenuFoldControlPosition.tail, CYLMenuFoldControlContent.icon);
  list.reloadMenuData();
  return list;
}

/** The hooks the bridges of Flutter (`onLongPress`, `onDelete`, `onExpandedChanged`) and React Native (`tagLongPress`, `tagDelete`, `expandedChange`) use. */
export default function tagListDelegateEventsTest() {
  describe('TagListDelegateEvents', () => {
    it('reportsALongPressWithItsPath', 0, () => {
      const recorder = new CYLEventRecorder();
      const list = makeList(recorder);
      list.reportLongPress({ section: 0, item: 3 });
      expect(recorder.events.join(',')).assertEqual('longPress 0-3');
    });

    it('reportsADeleteWithItsPath', 0, () => {
      const recorder = new CYLEventRecorder();
      const list = makeList(recorder);
      list.deleteItem({ section: 0, item: 2 });
      expect(recorder.events.join(',')).assertEqual('delete 0-2');
    });

    it('aNonDeletableItemReportsNothing', 0, () => {
      const recorder = new CYLEventRecorder();
      const list = makeList(recorder);
      list.deleteItem({ section: 0, item: 4 });
      expect(recorder.events.length).assertEqual(0);
    });

    it('reportsAFoldChangeOncePerChange', 0, () => {
      const recorder = new CYLEventRecorder();
      const list = makeList(recorder);
      list.setExpanded(true, 0);
      list.setExpanded(true, 0);
      list.setExpanded(false, 0);
      expect(recorder.events.join(',')).assertEqual('expanded 0 true,expanded 0 false');
    });

    it('anUnknownSectionReportsNothing', 0, () => {
      const recorder = new CYLEventRecorder();
      const list = makeList(recorder);
      list.setExpanded(true, 5);
      expect(recorder.events.length).assertEqual(0);
    });
  });
}
