# Skill uikit-accessibility-auditor: continued

Moved word for word from [.agents/skills/uikit-accessibility-auditor/SKILL.md](../../../.agents/skills/uikit-accessibility-auditor/SKILL.md) on 2026-12-27, to keep that file at 200 lines or fewer. Paths written as code in this file are relative to `.agents/skills/uikit-accessibility-auditor/`. Upstream license: [UPSTREAM-LICENSE](../../../.agents/skills/uikit-accessibility-auditor/UPSTREAM-LICENSE).

## When the user provides code

- Quote only the minimal relevant line(s) you’re changing.
- Prefer a “before/after” snippet or a unified-diff style block.
- Avoid speculative changes; make assumptions explicit if needed.

## Example request

“Review this UIViewController and its cells using the UIKit Accessibility Auditor. Return prioritized findings (P0/P1/P2) and a patch-ready diff.”

## What a good answer looks like (response structure example)

### Findings
- **P0:** ...
- **P1:** ...
- **P2:** ...

### Suggested patch
```diff
- ...
+ ...
```

### Manual testing checklist
- VoiceOver: ...
- Dynamic Type: ...
- Hit targets: ...
- Screen change announcements: ...

## References

These references represent the primary sources used when evaluating and prioritizing accessibility findings.

- Apple Human Interface Guidelines – Accessibility  
  https://developer.apple.com/design/human-interface-guidelines/accessibility

- UIAccessibility Programming Guide  
  https://developer.apple.com/documentation/uikit/accessibility

- Supporting Dynamic Type in UIKit  
  https://developer.apple.com/documentation/uikit/uifontmetrics

## Version

1.1.0
