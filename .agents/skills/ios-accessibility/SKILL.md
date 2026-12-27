---
name: ios-accessibility
description: "Build and audit SwiftUI, UIKit, and AppKit accessibility for VoiceOver, Voice Control, Switch Control, Full Keyboard Access, Dynamic Type, focus restoration, labels/traits/actions, traversal, custom rotors, NSAccessibility, XCTest checks, adaptive system preferences, and App Store accessibility declarations. Use when implementing accessible UI, fixing an accessibility audit, testing assistive-technology behavior, or substantiating App Store Accessibility Nutrition Labels."
---

# iOS/macOS Accessibility - SwiftUI, UIKit, and AppKit

Build SwiftUI, UIKit, and AppKit interfaces that remain operable with VoiceOver, Switch Control, Voice Control, Full Keyboard Access, and adaptive accessibility settings.

## Contents

- [Core Principles](#core-principles)
- [How VoiceOver Reads Elements](#how-voiceover-reads-elements)
- [SwiftUI Accessibility Modifiers](#swiftui-accessibility-modifiers)
- [Focus Management](#focus-management)
- [Dynamic Type](#dynamic-type)
- [Custom Rotors](#custom-rotors)
- [System Accessibility Preferences](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#system-accessibility-preferences)
- [Decorative Content](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#decorative-content)
- [Voice Control](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#voice-control)
- [Switch Control](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#switch-control)
- [Full Keyboard Access](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#full-keyboard-access)
- [Assistive Access (iOS 18+)](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#assistive-access-ios-18)
- [UIKit Accessibility Patterns](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#uikit-accessibility-patterns)
- [AppKit Accessibility Patterns](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#appkit-accessibility-patterns)
- [Accessibility Custom Content](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#accessibility-custom-content)
- [App Store Accessibility Nutrition Labels](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#app-store-accessibility-nutrition-labels)
- [Testing Accessibility](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#testing-accessibility)
- [Common Mistakes](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#common-mistakes)
- [Review Checklist](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#review-checklist)
- [References](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#references)

---

## Core Principles

1. Prefer semantic system controls; custom controls must expose the same name,
   role, value, state, and actions.
2. Preserve every task across assistive input: do not make a gesture, color,
   motion, hover state, or visual arrangement the only path to meaning or action.
3. Keep focus and traversal intentional across navigation, presentation, updates,
   and dismissal.
4. Let text, layout, contrast, transparency, and motion adapt to the user's
   accessibility settings.
5. Treat App Store accessibility declarations as evidence-backed product claims,
   not as a summary of isolated control-level support.

## How VoiceOver Reads Elements

VoiceOver reads element properties in a fixed, non-configurable order:

**Label -> Value -> Trait -> Hint**

Design your labels, values, and hints with this reading order in mind.

## SwiftUI Accessibility Modifiers

See [references/a11y-patterns.md](references/a11y-patterns.md) for detailed SwiftUI modifier examples (labels, hints, traits, grouping, custom controls, adjustable actions, and custom actions).

## Focus Management

Focus management is where most apps fail. When a sheet, alert, or popover is dismissed, VoiceOver focus MUST return to the element that triggered it.

This section is about accessibility focus for assistive technologies. For keyboard focus, directional focus, `focusSection()`, scene-focused values, and `UIFocusGuide`, use the `focus-engine` skill.

Audit element order and grouping in [Traversal Order](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md#traversal-order); route keyboard-focus mechanics to `focus-engine`.

### `@AccessibilityFocusState` (iOS 15+)

`@AccessibilityFocusState` is a property wrapper that reads and writes the current accessibility focus. It works with `Bool` for single-target focus or an optional `Hashable` enum for multi-target focus.

```swift
struct ContentView: View {
    @State private var showSheet = false
    @AccessibilityFocusState private var focusOnTrigger: Bool

    var body: some View {
        Button("Open Settings") { showSheet = true }
            .accessibilityFocused($focusOnTrigger)
            .sheet(isPresented: $showSheet) {
                SettingsSheet()
                    .onDisappear {
                        // Slight delay allows the transition to complete before moving focus
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(100))
                            focusOnTrigger = true
                        }
                    }
            }
    }
}
```

### Multi-Target Focus with Enum

```swift
enum A11yFocus: Hashable {
    case nameField
    case emailField
    case submitButton
}

struct FormView: View {
    @AccessibilityFocusState private var focus: A11yFocus?

    var body: some View {
        Form {
            TextField("Name", text: $name)
                .accessibilityFocused($focus, equals: .nameField)
            TextField("Email", text: $email)
                .accessibilityFocused($focus, equals: .emailField)
            Button("Submit") { validate() }
                .accessibilityFocused($focus, equals: .submitButton)
        }
    }

    func validate() {
        if name.isEmpty {
            focus = .nameField // Move VoiceOver to the invalid field
        }
    }
}
```

### Custom Modals

Custom overlay views need the `.isModal` trait to trap VoiceOver focus and an escape action for dismissal:

```swift
CustomDialog()
    .accessibilityAddTraits(.isModal)
    .accessibilityAction(.escape) { dismiss() }
```

Test dismissal as part of the modal contract: users must be able to dismiss the overlay with the relevant assistive-technology escape gesture or keyboard escape path, and focus should return to the trigger or next logical target.

### Accessibility Notifications (UIKit)

When you need to announce changes or move focus imperatively in UIKit contexts:

```swift
// Announce a status change (e.g., "Item deleted", "Upload complete")
UIAccessibility.post(notification: .announcement, argument: "Upload complete")

// Partial screen update -- move focus to a specific element
UIAccessibility.post(notification: .layoutChanged, argument: targetView)

// Full screen transition -- move focus to the new screen
UIAccessibility.post(notification: .screenChanged, argument: newScreenView)
```

## Dynamic Type

Scale text with system text styles. Scale non-text dimensions too: icon sizes, spacing, control heights, and custom hit-region dimensions should use `@ScaledMetric(relativeTo:)` where they need to track text size.

See [references/a11y-patterns.md](references/a11y-patterns.md) for Dynamic Type and adaptive layout examples, including `@ScaledMetric` and minimum tap target patterns.

## Custom Rotors

Rotors let VoiceOver users quickly navigate to specific content types. Add custom rotors for content-heavy screens. See [references/a11y-patterns.md](references/a11y-patterns.md) for complete rotor examples.

## Continued in other files

Read the file that covers your task; the sections were moved there word for word.

- [docs/instructions/skills/ios-accessibility.md](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/ios-accessibility.md): System Accessibility Preferences; Decorative Content; Voice Control; Switch Control; Full Keyboard Access; Traversal Order; Assistive Access (iOS 18+); UIKit Accessibility Patterns; AppKit Accessibility Patterns; Accessibility Custom Content; App Store Accessibility Nutrition Labels; Testing Accessibility; Common Mistakes; Review Checklist; References
