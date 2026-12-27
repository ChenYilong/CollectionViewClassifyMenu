# Skill ios-accessibility: continued

Moved word for word from [.agents/skills/ios-accessibility/SKILL.md](../../../.agents/skills/ios-accessibility/SKILL.md) on 2026-12-27, to keep that file at 200 lines or fewer. Paths written as code in this file are relative to `.agents/skills/ios-accessibility/`. Upstream license: [UPSTREAM-LICENSE](../../../.agents/skills/ios-accessibility/UPSTREAM-LICENSE).

## System Accessibility Preferences

Always respect these environment values:

```swift
@Environment(\.accessibilityReduceMotion) var reduceMotion
@Environment(\.accessibilityReduceTransparency) var reduceTransparency
@Environment(\.colorSchemeContrast) var contrast         // .standard or .increased
@Environment(\.legibilityWeight) var legibilityWeight    // .regular or .bold
```

### Reduce Motion

Replace movement-based animations with crossfades or no animation:

```swift
withAnimation(reduceMotion ? nil : .spring()) {
    showContent.toggle()
}
content.transition(reduceMotion ? .opacity : .slide)
```

Review every moving transition, including row deletion, quantity changes, sheet or checkout presentation, and modal dismissal. Under Reduce Motion, replace slide, bounce, parallax, spring, and large spatial transitions with opacity changes, instant state changes, or no animation.

### Reduce Transparency, Increase Contrast, Bold Text

```swift
// Solid backgrounds when transparency is reduced
.background(reduceTransparency ? Color(.systemBackground) : Color(.systemBackground).opacity(0.85))

// Stronger colors when contrast is increased
.foregroundStyle(contrast == .increased ? .primary : .secondary)

// Bold weight when system bold text is enabled
.fontWeight(legibilityWeight == .bold ? .bold : .regular)
```

## Decorative Content

```swift
// Decorative images: hidden from VoiceOver
Image(decorative: "background-pattern")
Image("visual-divider").accessibilityHidden(true)

// Icon next to text: Label handles this automatically
Label("Settings", systemImage: "gear")

// Icon-only buttons: MUST have an accessibility label
Button(action: { }) {
    Image(systemName: "gear")
}
.accessibilityLabel("Settings")
```

Treat an image as decorative only when it adds no information beyond adjacent accessible text. If it communicates a product variant, state, chart point, user-generated content, or another distinguishing detail, provide a meaningful description instead of hiding it.

## Voice Control

Voice Control relies on accessibility labels to generate spoken tap targets. If a label is missing or unspeakable, Voice Control cannot target the element.

- Every interactive element MUST have a speakable accessibility label (no emoji-only, no symbol-only).
- Labels must be unique within the visible screen — duplicate labels force users to disambiguate with overlay numbers.
- Treat `accessibilityInputLabels` as pre-freeze accessibility work for long, awkward, localized, acronym-heavy, or commonly shortened spoken labels; do not defer it as polish. Voice Control and Full Keyboard Access use these. List alternatives in descending order of importance.
- Apply `accessibilityInputLabels` broadly to any visible target whose primary label is hard to say, including repeated row actions, quantity controls, account/settings links, media controls, and localized labels with acronyms or product names.
- Test with Voice Control enabled: say "Show Names" and "Show Numbers" to verify all interactive elements are targetable.
- For Voice Control reviews, verify both overlays: "Show Names" confirms speakable labels, and "Show Numbers" confirms every visible interactive target can still be reached when names are missing, duplicated, or awkward.

See [references/a11y-patterns.md](../../../.agents/skills/ios-accessibility/references/a11y-patterns.md) for `accessibilityInputLabels` examples and speakable label guidelines.

## Switch Control

Switch Control scans accessibility elements sequentially in reading order. Proper grouping and custom actions are critical for usability.

- Group related content with `.accessibilityElement(children: .combine)` to reduce scan stops.
- Every scan target should be meaningful and actionable. Decorative elements hidden from VoiceOver are also hidden from Switch Control.
- Switch Control users cannot perform swipe-to-delete, long-press, or multi-finger gestures. Expose these interactions as `.accessibilityAction(named:)` custom actions instead — Switch Control presents them as a menu.
- Custom controls with non-standard hit areas should ensure `accessibilityFrame` accurately reflects the tappable region (for point scanning mode).

See [references/a11y-patterns.md](../../../.agents/skills/ios-accessibility/references/a11y-patterns.md) for custom action and grouping examples.

## Full Keyboard Access

Full Keyboard Access (iOS/iPadOS 13.4+) lets users navigate and operate an app with a hardware keyboard.

Audit whether every control is reachable, labeled, visibly focused, and operable without touch. Route Tab/directional focus, `.focusable()`, `@FocusState`, `focusSection()`, scene-focused values, tvOS focus, and `UIFocusGuide` implementation to `focus-engine`.

- Every interactive element can be reached and activated with the keyboard.
- Traversal order is logical and does not trap focus.
- Focus indicators remain visible at all contrast and text-size settings.
- Gesture-only behavior has a keyboard-operable alternative.
- App shortcuts do not override system-defined shortcuts such as Cmd+C, Cmd+V, or Cmd+Tab.

See [references/a11y-patterns.md](../../../.agents/skills/ios-accessibility/references/a11y-patterns.md) for Full Keyboard Access audit checks.

## Traversal Order

Element order and grouping must follow visual and task order across VoiceOver swipe order, Switch Control scanning, Voice Control overlays, and Full Keyboard Access review. Check missing or duplicate labels, excessive row children, hidden custom controls, focus traps, and groups whose order diverges from the task. Keep keyboard or directional routing mechanics in `focus-engine`.

## Assistive Access (iOS 18+)

Assistive Access provides a simplified interface for users with cognitive disabilities. Apps should support this mode:

```swift
// Check if Assistive Access is active (iOS 18+)
@Environment(\.accessibilityAssistiveAccessEnabled) var isAssistiveAccessEnabled

var body: some View {
    if isAssistiveAccessEnabled {
        SimplifiedContentView()
    } else {
        FullContentView()
    }
}
```

Key guidelines:
- Reduce visual complexity: fewer controls, larger tap targets, simpler navigation
- Use clear, literal language for labels and instructions
- Minimize the number of choices presented at once
- Test with Assistive Access enabled in Settings > Accessibility > Assistive Access

## UIKit Accessibility Patterns

For custom UIKit views, expose meaningful elements, labels, values, traits, and actions; mutate traits with `insert`/`remove`; make custom overlays modal; and use the appropriate announcement, layout-changed, or screen-changed notification. Load [references/a11y-patterns.md](../../../.agents/skills/ios-accessibility/references/a11y-patterns.md) for complete UIKit examples.

## AppKit Accessibility Patterns

Prefer standard AppKit controls. For custom `NSView` or virtual elements, expose the correct `NSAccessibility` role, label, value, actions, and state-change notifications. Load [references/a11y-patterns.md](../../../.agents/skills/ios-accessibility/references/a11y-patterns.md) for `NSAccessibilityElement` and custom-control examples.

## Accessibility Custom Content

Use `.accessibilityCustomContent` for useful secondary facts without adding swipe stops; reserve high importance for content that should read automatically. See [references/a11y-patterns.md](../../../.agents/skills/ios-accessibility/references/a11y-patterns.md) for SwiftUI, UIKit, and AppKit examples.

## App Store Accessibility Nutrition Labels

For App Store accessibility nutrition labels, product-page claims, or App Store Connect accessibility answers, read [references/nutrition-labels.md](../../../.agents/skills/ios-accessibility/references/nutrition-labels.md).

Before recommending a claim, require evidence that users can complete all common tasks with that feature on the relevant device type. Use a structured common-task by accessibility-feature matrix, include media transcripts when captions for audio-only content are relevant, and explicitly warn that App Store accessibility answers must stay accurate and must not be treated as marketing claims.

## Testing Accessibility

### Manual Testing

- **Accessibility Inspector**: Audit labels, traits, and contrast against Simulator and devices.
- **VoiceOver testing**: Enable in Settings > Accessibility > VoiceOver. Navigate every screen with swipe gestures.
- **Voice Control testing**: Enable in Settings > Accessibility > Voice Control. Say both "Show Names" and "Show Numbers"; names verify speakable labels, while numbers verify every visible interactive target is reachable even when names are duplicated, missing, or awkward.
- **Full Keyboard Access testing**: Enable in Settings > Accessibility > Keyboards > Full Keyboard Access. Tab through every screen and verify all interactive elements receive focus.
- **Switch Control testing**: Enable in Settings > Accessibility > Switch Control. Verify scan order is logical and custom actions appear for gesture-based interactions.
- **Dynamic Type**: Test with all text sizes in Settings > Accessibility > Display & Text Size > Larger Text.

### Automated Testing with XCTest

Use stable accessibility identifiers to locate `XCUIElement` values, then assert existence, enabled/selected state, meaningful labels/values, and `hasFocus` where the test environment exposes focus. Cover dismissal focus restoration, every modal exit path, and gesture alternatives. UI automation complements—not replaces—VoiceOver, Voice Control, Switch Control, keyboard, Dynamic Type, contrast, Reduce Motion, and Reduce Transparency testing. Load [references/a11y-patterns.md](../../../.agents/skills/ios-accessibility/references/a11y-patterns.md) for XCTest examples.

## Common Mistakes

| Mistake | Fix |
|---|---|
| Trait assignment overwrites behavior | Insert/remove UIKit traits or use SwiftUI accessibility trait modifiers. |
| Dismissal loses focus | Return accessibility focus to the trigger. |
| Rows create excessive swipe stops | Group related children deliberately. |
| Labels repeat control type or omit icon meaning | Use a concise, speakable action/name; traits announce type. |
| Motion, text size, contrast, or transparency is fixed | Respond to the matching accessibility preference and adaptive text styles. |
| Targets are small or color-only | Provide a 44×44 target plus text, shape, or icon semantics. |
| Custom overlay is not modal | Expose modal semantics, escape action, and restoration. |

## Review Checklist

For every common task, record evidence for these gates:

- [ ] Semantics: controls expose concise names, correct roles/states/values, and
  alternatives for decorative, color-only, gesture-only, or adjustable content.
- [ ] Navigation: grouping and traversal are intentional; modals expose modal and
  escape behavior; focus returns to the initiating control.
- [ ] Input: Voice Control names are speakable and unique, Show Names/Numbers both
  work, Switch Control exposes gesture alternatives, and Full Keyboard Access has
  no unreachable controls, traps, or overridden system shortcuts.
- [ ] Adaptation: Dynamic Type, Reduce Motion, Reduce Transparency, Increase
  Contrast, Bold Text, and 44x44-point targets are verified in representative
  layouts and states.
- [ ] Automation: XCTest covers stable identifiers, state, focus where available,
  and every modal exit path without substituting for manual assistive-technology
  testing.
- [ ] Concurrency: accessibility values and notification payloads crossing
  isolation boundaries are `Sendable`.
- [ ] Claims: each App Store accessibility declaration is supported by a completed
  common-task evidence matrix for every declared device type.

## References

- [references/a11y-patterns.md](../../../.agents/skills/ios-accessibility/references/a11y-patterns.md) — SwiftUI and UIKit modifier examples, grouping, custom actions, rotors, Dynamic Type
- [references/nutrition-labels.md](../../../.agents/skills/ios-accessibility/references/nutrition-labels.md) — App Store Accessibility Nutrition Labels: current categories with pass/fail criteria
- [references/media-accessibility.md](../../../.agents/skills/ios-accessibility/references/media-accessibility.md) — Captions, audio descriptions, AVMediaCharacteristic, SDH
