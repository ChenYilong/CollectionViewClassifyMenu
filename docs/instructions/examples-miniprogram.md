# Example demo rules: Mini Program

Moved word for word from [docs/instructions/examples.md](examples.md) on 2026-12-27, to keep that file at 200 lines or fewer.

## Mini Program: AppID and who develops it

Owner's rule, 2026-12-01.

- The repository's `CrossPlatform/wechat-miniprogram/project.config.json` keeps `"appid": "touristappid"`, which WeChat
  DevTools rejects (`APPID_ERROR`).
- The WeChat Mini Program AppID is stored locally on the Windows computer, in
  `C:\w\cvcm-b\CrossPlatform\wechat-miniprogram\project.private.config.json` (git-ignored, outside this checkout; this
  rule authorizes reading that one file). **Use the `appid` value in that file.**
- Put the AppID only into a local copy of the project (for example a temporary folder with a short path), and delete
  the copy when the work is done. Never commit the AppID, and never write it into documents, logs, screenshot labels or
  replies. Preview, upload and release are not covered by this rule.
- **A macOS session forwards Mini Program development to a Windows session** (anything that needs WeChat DevTools: running,
  screenshots, device checks), with the context and the acceptance criteria
  ([sessions.md](sessions.md#session-roles-by-name-mac-for-ios-win-for-the-other-platforms)). The Windows session
  completes it.
- Windows steps: copy the project, set `appid` in the copy's `project.config.json`, then with the `wechatide` skill:
  `open_project_window`, `build_npm` (the tag list library comes from `packages/`; an old `miniprogram_npm/` copy is
  stale), then the checks and screenshots.
