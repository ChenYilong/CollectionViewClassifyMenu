//
//  CYLTagButton+ScrollPause.swift
//  CollectionViewClassifyMenu
//
//  A tag's animated icon pauses while the user scrolls the list it is in and resumes from the same frame when the
//  scroll ends (issue #9: many looping icons in a long list). The scroll moments are CYLDeallocBlockExecutor's
//  (`scrollWillBeginDragging`, `scrollDidEndScrolling`): it watches the scroll view's pan gesture and deceleration
//  without touching its delegate, so the hosts (CYLTagListView, the classify menu, the multiple filter, an app's own
//  list) need no code. The pause itself is CYLAnimatedItemView's (`pauseAnimation()` / `resumeAnimation()`): it pauses
//  only an animation that plays, so an icon that was stopped before the scroll stays stopped after it.
//

import UIKit
import CYLDeallocBlockExecutor

extension CYLTagButton {

    private static let scrollPauseKey = "cyl.tagButton.scrollPause"

    /**
     * The nearest ancestor the user can scroll. The classify menu's collection view does not scroll (it is as tall as
     * its tags, inside a scroll view), so a scroll view with scrolling turned off is skipped.
     */
    func cylScrollingAncestor() -> UIScrollView? {
        var ancestor = superview
        while let view = ancestor {
            if let scrollView = view as? UIScrollView, scrollView.isScrollEnabled {
                return scrollView
            }
            ancestor = view.superview
        }
        return nil
    }

    /**
     * Whether the scroll view this tag listens to (`cylScrollingAncestor()`) is being dragged or decelerates now. Only
     * that one: its end of scroll is the moment that resumes the icon, so a pause for another ancestor (a pager, an
     * outer scroll view) would never be undone.
     */
    func cylIsInUserScroll() -> Bool {
        guard let scrollView = cylScrollingAncestor() else { return false }
        return scrollView.isDragging || scrollView.isDecelerating
    }

    /**
     * Listens to the scroll moments of the list while this tag is on screen with an animated icon and
     * `pausesAnimationWhileScrolling` is true; a tag without an animation never listens.
     */
    func cylUpdateScrollPause() {
        let key = Self.scrollPauseKey
        guard pausesAnimationWhileScrolling, window != nil, animationURL != nil,
              let scrollView = cylScrollingAncestor() else {
            if cylListensToScrolling {
                cylCancelLifecycleCallback(key: key + ".pause")
                cylCancelLifecycleCallback(key: key + ".resume")
                cylListensToScrolling = false
            }
            return
        }
        if !cylListensToScrolling {
            cylAddLifecycleCallback(for: .scrollWillBeginDragging, key: key + ".pause") { button, _, _ in
                guard button.pausesAnimationWhileScrolling else { return }
                button.cylPauseForScroll()
            }
            cylAddLifecycleCallback(for: .scrollDidEndScrolling, key: key + ".resume") { button, _, _ in
                button.cylResumeAfterScroll()
            }
            cylListensToScrolling = true
        }
        // The same scroll view twice is one subscription (CYLDeallocBlockExecutor keeps a weak set).
        cylObserveScrolling(of: scrollView)
    }

    /// An icon that starts while the list scrolls (a cell that appears, a reused cell) waits for the scroll to end.
    func cylPauseIfScrolling() {
        if pausesAnimationWhileScrolling, cylIsInUserScroll() {
            cylPauseForScroll()
        }
    }
}

extension UIScrollView {
    /**
     * Starts the scroll moments of this scroll view for `owner` (the list or menu that owns it) as soon as it exists.
     * CYLDeallocBlockExecutor makes a scroll view's observer at its first subscription, and an observer made in the
     * middle of a scroll does not report that scroll's end: a tag that first appeared mid-scroll in a list without
     * animated tags on its first screen paused and was never resumed (review of PR #74).
     */
    func cylStartScrollMoments(for owner: NSObject) {
        owner.cylObserveScrolling(of: self)
    }
}
