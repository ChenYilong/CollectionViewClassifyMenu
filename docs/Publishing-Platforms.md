# Publishing the other platforms

Modelled on CYLDeallocBlockExecutor's [`docs/Publishing-Platforms.md`](https://github.com/ChenYilong/CYLDeallocBlockExecutor/blob/feat/platform-publish/docs/Publishing-Platforms.md) (owner's request, 2026-12-07). **The GitHub secrets, the environment and the tag rules are the same as there**, so one set of values serves both repositories.

iOS is published by the git tag: the SwiftPM source mirror `CollectionViewClassifyMenu-Swift` is tagged by `scripts/release.sh <x.y.z>` and by the Release workflow (`.github/workflows/release.yml`), with the repository secret `SWIFT_MIRROR_TOKEN` (see [release.md](release.md)). This document covers the other platforms: one release tag should publish every registry.

**Status (2026-12-07): nothing has been uploaded to any registry.** Publishing, registering names and creating secrets are the owner's; registry versions can never be replaced. What exists and what does not:

| Piece | State |
| --- | --- |
| `scripts/release.sh`, `scripts/check-release-tags.sh`, `.github/workflows/release.yml` (GitHub Release, SwiftPM mirror, Flutter package build, pub.dev behind a variable) | exist, used |
| Maven group `io.github.chenyilong` for the Android library | pull request #59 (`feat/maven-group-io-github-chenyilong`); until it is merged the coordinate is `com.cyl:classifymenu`, which Central rejects |
| `scripts/publish-platforms.sh` and `.github/workflows/publish-platforms.yml` (the CYLDeallocBlockExecutor names) | **not written yet**; they are the next step and read exactly the secrets below. Agent sessions cannot push workflow files over HTTPS: the file goes to `docs/todo/<date>/` and the owner moves it to `.github/workflows/` |
| Version to release | the version files say **1.0.2** (`scripts/release-version.sh get`); the newest tag is 1.0.1. The tag also releases iOS |

## What is published where

| Platform | Registry | Package | Secrets |
| --- | --- | --- | --- |
| Android | Maven Central (Central Portal) | `io.github.chenyilong:classifymenu` (after #59) | 4, below |
| React Native | npm | `react-native-cyl-tag-list` | none after the first publish (OIDC); `NPM_TOKEN` for the first one |
| Mini Program | npm | `cyl-tag-list-miniprogram` | same as above |
| Flutter | pub.dev | `cyl_tag_list` (`cyl_tag_list_ohos` is `publish_to: none`) | none (OIDC); the first version by hand; repository variable `PUB_DEV_ENABLED=true` |
| HarmonyOS | OpenHarmony third-party library center (ohpm) | HAR `@cyl/classifymenu` | none in CI: by hand (below) |
| iOS | SwiftPM tag and mirror | `CollectionViewClassifyMenu-Swift` | `SWIFT_MIRROR_TOKEN` |

CocoaPods trunk is read-only since 2026-12-02: the git tag is the release. JitPack builds from a tag on request and needs no key, but this repository has no `jitpack.yml`.

**Order across repositories.** The Android library depends on `io.github.chenyilong:cyltabbarcontroller-animateditem:1.100.6` (and, through it, `-badge` and `-utils`), published from CYLTabBarController (its repository holds no Maven secret today, see "Checked on GitHub" below; how those modules are uploaded is not checked here). Those modules must be on Central before this library's POM resolves, and `-utils` still takes `com.github.ChenYilong.CYLDeallocBlockExecutor:cyl-dealloc-block-executor-core` from JitPack until CYLDeallocBlockExecutor is on Central: integrators then also need the JitPack repository. The Flutter plugin's Android part uses `io.github.chenyilong:classifymenu`, so the Maven publication comes before the first pub.dev release.

Names checked on 2026-12-07 (free means the registry answered 404): npm `react-native-cyl-tag-list` and `cyl-tag-list-miniprogram` free; pub.dev `cyl_tag_list` free; Maven Central has no artifact under `io/github/chenyilong/` (also 404 for the tab bar's `cyltabbarcontroller-animateditem` 1.100.0, 1.100.5 and 1.100.6). Names can be taken by anyone before you register: do it first.

## Secrets to create in GitHub

Same names as CYLDeallocBlockExecutor. Put them in the repository (Settings > Secrets and variables > Actions) or in the environment `release`: a job with `environment: release` sees both. The environment (Settings > Environments, yourself as required reviewer) only adds an approval step before the irreversible uploads. Add a tag ruleset (Settings > Rules) so that only you can create `x.y.z` tags. Repeat in `ChenYilong/CYLTabBarController` for the first four (its Android modules).

| Secret | What | Needed for |
| --- | --- | --- |
| `MAVEN_CENTRAL_USERNAME` | Central Portal user token, username half | Android |
| `MAVEN_CENTRAL_PASSWORD` | Central Portal user token, password half | Android |
| `SIGNING_KEY` | armored private PGP key (`gpg --armor --export-secret-keys <id>`) | Android |
| `SIGNING_PASSWORD` | the key's passphrase | Android |
| `NPM_TOKEN` | npm granular access token, read and write, bypassing 2FA | npm, until a trusted publisher exists |
| `SWIFT_MIRROR_TOKEN` | fine-grained token, `contents: write` on `CollectionViewClassifyMenu-Swift` | iOS mirror |

`release.yml` also accepts the older name `SPM_MIRROR_TOKEN`; create `SWIFT_MIRROR_TOKEN`, as in the other repository. Repository **variables**: `PUB_DEV_ENABLED=true` (after the first pub.dev version exists) and the optional `MACOS_RUNNER` (`ios.yml` reads `vars.MACOS_RUNNER || 'macos-26'`; the variable is not set today). Nothing else: pub.dev and npm (after the first publish) use GitHub's OIDC token (the jobs have `id-token: write`).

### Checked on GitHub (2026-12-07, names only; `gh secret list`, `gh variable list`, `gh api repos/<repo>/environments`)

A GitHub secret can only be written, never read back, and repositories of a personal account share nothing: each repository needs its own value for the same name. The names are what must agree between the workflow, the script and this table.

| Name | CollectionViewClassifyMenu (this repository) | CYLDeallocBlockExecutor (the model) | CYLTabBarController |
| --- | --- | --- | --- |
| `SWIFT_MIRROR_TOKEN` | set (2026-12-03); `release.yml` reads `SPM_MIRROR_TOKEN \|\| SWIFT_MIRROR_TOKEN` | set | set |
| `MAVEN_CENTRAL_USERNAME`, `MAVEN_CENTRAL_PASSWORD`, `SIGNING_KEY`, `SIGNING_PASSWORD` | **not set** | set (2026-12-06) | **not set** |
| `NPM_TOKEN` | **not set** | set (2026-12-06) | not set |
| `JETPACK_ACCESS_TOKEN` | not set; nothing here reads it | set (2026-12-06); not named in the model document | not set |
| `COCOAPODS_TRUNK_TOKEN` | not set (the trunk is read-only, nothing needs it) | not set | set (2026-11-04) |
| environment `release` | **does not exist** (only `copilot`); GitHub creates it on the first run that names it, add the required reviewer then | exists | does not exist |
| variables (`PUB_DEV_ENABLED`, `MACOS_RUNNER`) | none set | none | none |

So for this repository the six names above are the right ones (the same six the model repository holds), and today only `SWIFT_MIRROR_TOKEN` exists here. Create the other five (and the environment) in `ChenYilong/CollectionViewClassifyMenu` with the same names; `JETPACK_ACCESS_TOKEN` is not needed.

**The signing pair is required for Maven Central.** Central refuses a deployment in which any file lacks a PGP signature (`.asc`); the user token only says who uploads. Look for an existing key before making one: the key CYLTabBarController used for Maven (and CYLDeallocBlockExecutor reuses) is on the computer that published there. A GitHub secret can only be written, never read back, so the key is exported again from that computer:

- `gpg --list-secret-keys --keyid-format long`: the 16 characters after `sec   rsa4096/` are `<KEY_ID>`.
- `gpg --armor --export-secret-keys <KEY_ID> | pbcopy`, then paste into the secret `SIGNING_KEY` (do not commit it, do not print it); the passphrase is `SIGNING_PASSWORD`.
- `gpg --keyserver hkps://keyserver.ubuntu.com --send-keys <KEY_ID>`: Central verifies the signatures against the public key on a keyserver. If that fails with "no route to host", upload the output of `gpg --armor --export <KEY_ID>` at https://keyserver.ubuntu.com/#submitKey instead.

If no computer has the key, make one once: `gpg --full-generate-key`, kind `1` (RSA and RSA), size `4096`, valid for `2y` (an expired key makes Central reject the next upload), your real name and the GitHub no-reply address (public on the keyserver), a non-empty passphrase. The full walk-through and the keyserver troubleshooting are in the CYLDeallocBlockExecutor document linked above.

## Registration, per platform

### Maven Central (Android)
CYLTabBarController already publishes under `io.github.chenyilong` with the same secret names (its `scripts/publish-android.sh`, `docs/Android-Library.md`). If its namespace, token and key are set up, steps 1 to 3 are done: reuse the same values (a token and a key belong to the account, not to a repository). Otherwise:
1. Sign in at https://central.sonatype.com with your GitHub account. Namespaces > add `io.github.chenyilong`; Central shows a verification key: create the public repository it names under your GitHub account, press Verify, then delete the repository.
2. Account > Generate User Token: the two values are `MAVEN_CENTRAL_USERNAME` and `MAVEN_CENTRAL_PASSWORD`.
3. Make or find the signing key (above): `SIGNING_KEY`, `SIGNING_PASSWORD`.
4. The first upload should use `publishingType=USER_MANAGED`: the deployment waits in the Portal until you press Publish. Source: https://central.sonatype.org/publish/publish-portal-api/.
5. Locally the library is published to `android/merged/library/build/repo` by `android/scripts/gradle.sh merged :library:publishReleasePublicationToBuildRepository`, which also copies the tab bar modules it needs; the publish script will upload that layout, with signatures.

### npm (React Native, Mini Program)
1. Create an npm account and enable 2FA; add a granular token (packages: read and write) as `NPM_TOKEN`.
2. First release: the packages do not exist yet, so a trusted publisher cannot be configured; the workflow publishes with `NPM_TOKEN`.
3. After the first publish, on npmjs.com > the package > Settings > Trusted Publisher: GitHub Actions, user `ChenYilong`, repository `CollectionViewClassifyMenu`, workflow file `publish-platforms.yml`, environment `release`. Then delete `NPM_TOKEN`. Needs npm 11.5.1 or later and Node 22.14 or later, GitHub-hosted runners, and `repository.url` equal to the GitHub repository. Source: https://docs.npmjs.com/trusted-publishers. Do not give `actions/setup-node` a `registry-url`: it sets `NODE_AUTH_TOKEN` and defeats the OIDC login.
4. Both packages publish from a temporary copy: version from the tag, `files` limited to the runtime files (no tests or examples). The React Native package is `react-native/react-native-cyl-tag-list` (version `0.1.0` today); the Mini Program package is `CrossPlatform/wechat-miniprogram/packages/cyl-tag-list-miniprogram` (`0.2.0`); their versions are not the library's, so the script decides whether they follow the tag.

### pub.dev (Flutter)
1. Sign in at https://pub.dev with a Google account. Publish the first version by hand: `scripts/flutter-release.sh <tag>` builds the package (dry run included); in the unpacked copy run `dart pub publish`.
2. On the package page > Admin > Automated publishing: enable GitHub Actions, repository `ChenYilong/CollectionViewClassifyMenu`, tag pattern `{{version}}` (our tags are bare `x.y.z`; a pattern without a prefix is UNVERIFIED), and require the environment `release`. Source: https://dart.dev/go/automated-publishing. Anyone who can push a matching tag can publish: keep the tag ruleset.
3. Then set the repository variable `PUB_DEV_ENABLED=true`; `release.yml` publishes only with it.
4. The package has no pub.dev dependency except Flutter itself; its iOS part points at the SwiftPM mirror tag (`flutter-release.sh` rewrites the local path) and its Android part at `io.github.chenyilong:classifymenu` on Maven.

### HarmonyOS (ohpm)
No CI step, as in the other repository: `ohpm publish` asks for the private key's passphrase interactively. By hand, once per release: register at the OpenHarmony third-party library center, `ssh-keygen -m PEM -t RSA -b 4096` (the passphrase must not be empty), upload the public key in the personal center, `ohpm config set key_path <private key>`, `ohpm config set publish_id <id>`, build the HAR with DevEco Studio, `ohpm publish <har>`; a manual review follows. The HAR's dependencies are `file:` paths today (`cylanimateditem`, `cylbadge`, copied from CYLTabBarController): they must be published first, or the package must change to registry versions. UNVERIFIED: no ohpm publish was ever run from this repository.

### WeChat (optional)
The npm library needs no WeChat account. A mini program account (AppID) and an upload key are only needed to upload the demo mini program; the key has an IP allow-list, so GitHub-hosted runners cannot upload: do it by hand in WeChat DevTools.

## Release order

1. **Merge #59** (the group `io.github.chenyilong`), then `#58` (Flutter example Android version), so the tag contains both.
2. **Publish the tab bar's Android modules** from CYLTabBarController (its `scripts/publish-android.sh central`, press Publish in the Portal) and wait until `repo1.maven.org/maven2/io/github/chenyilong/cyltabbarcontroller-animateditem/` answers 200.
3. **Secrets and registrations** as above (Maven: all four; npm: `NPM_TOKEN` for the first publish; `SWIFT_MIRROR_TOKEN`).
4. **Add the workflow** `publish-platforms.yml` to `.github/workflows/` on the release branch (once written; a tag push runs the workflow file of the tagged commit).
5. **CI green**, merge, then `scripts/release.sh <x.y.z>`: it tags the main repository and the Swift mirror (`scripts/check-release-tags.sh` checks both), and the tag push starts `release.yml` and `publish-platforms.yml` (behind the `release` approval).
6. **Read the run.** Maven Central: press Publish after the deployment shows VALIDATED. npm: after the first publish, configure the trusted publisher and delete `NPM_TOKEN`. pub.dev: first version by hand. HarmonyOS: by hand.
7. **A failed platform** is repaired by running the workflow again with the same tag; platforms that already have the version are skipped ("already published").

## What was checked (2026-12-06 and 2026-12-07, macOS)

- `io.github.chenyilong:classifymenu:0.1.0` publishes to the local repository next to the tab bar modules; `android/scripts/check_build_repo.py` reports 0 problems; the React Native example's Android `assembleRelease` and the Flutter example's `tag_list_test` on an Android emulator pass against it.
- Registry answers: see "Names checked" above.
- **UNVERIFIED:** signing (no key on this machine), any upload to the Central Portal, npm or pub.dev, the unwritten script and workflow, pub.dev's prefix-less tag pattern, and everything under HarmonyOS.

## Owner decisions

1. The names above (npm `react-native-cyl-tag-list`, `cyl-tag-list-miniprogram`, pub.dev `cyl_tag_list`, Maven group `io.github.chenyilong`, artifact `classifymenu`). Changing one after the first publish is impossible; the CYLDeallocBlockExecutor packages use the `cyl-…` pattern (`cyl-dealloc-block-executor`), so `cyl-tag-list` for React Native would match it.
2. The version to release (1.0.2 in the version files) and whether the npm packages follow it.
3. Whether to write `scripts/publish-platforms.sh` and the workflow next (recommended once the secrets exist).
