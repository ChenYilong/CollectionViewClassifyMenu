# Publishing the other platforms

Modelled on CYLDeallocBlockExecutor's [`docs/Publishing-Platforms.md`](https://github.com/ChenYilong/CYLDeallocBlockExecutor/blob/feat/platform-publish/docs/Publishing-Platforms.md) (owner's request, 2026-12-07). **The GitHub secrets, the environment, the workflow file name and the tag rules are the same as there**, so one set of names serves both repositories.

iOS is published by the git tag: the SwiftPM source mirror `CollectionViewClassifyMenu-Swift` is tagged by `scripts/release.sh <x.y.z>` and by the Release workflow (`.github/workflows/release.yml`), with the repository secret `SWIFT_MIRROR_TOKEN` (see [release.md](release.md)). This document does the same for the other platforms: one release tag should publish every registry, with `scripts/publish-platforms.sh` and the workflow `publish-platforms.yml` (staged under `docs/todo/<date>/` and then moved to `.github/workflows/`, because agent sessions cannot push workflow files over HTTPS).

**Renamed (2026-12-08):** the pub.dev package is `cyl_collection_view_classify_menu` from 1.0.6 on (owner's naming rule, package name only); `cyl_tag_list`
(up to 1.0.5) is discontinued. Lines below that name `cyl_tag_list` are history.

**Status (2026-12-07): `cyl-tag-list-miniprogram@1.0.2` is on npm (run 47722806264). `cyl_tag_list` 1.0.3 is on pub.dev through `release.yml` (first automated publish). Maven Central and React Native start with 1.0.4: CYLTabBarController 1.100.6 never reached Central, its 1.101.0 did (all five modules answer 200 on repo1), and 1.0.4 moves the Android pin to it; `cyl_tag_list` 1.0.2 is on pub.dev (published by hand from this Mac, 2026-12-07; its Android part resolves once `classifymenu` 1.0.2 is on Central); automated publishing is on (owner, 2026-12-07: GitHub Actions, repository `ChenYilong/CollectionViewClassifyMenu`, tag pattern `{{version}}`, no environment) and `PUB_DEV_ENABLED=true`, so `release.yml` publishes the next tag. The workflow is `.github/workflows/publish-platforms.yml` (master `dcb0f844`); the environment `release` exists (reviewer ChenYilong, deployments from `master` and `x.y.z` tags only).** Publishing, registering names and creating secrets are the owner's; registry versions can never be replaced. What exists and what does not:

| Piece | State |
| --- | --- |
| `scripts/release.sh`, `scripts/check-release-tags.sh`, `.github/workflows/release.yml` (GitHub Release, SwiftPM mirror, Flutter package build, pub.dev behind a variable) | exist, used |
| Maven group `io.github.chenyilong` for the Android library | merged (#59, master `81700418`) |
| `scripts/publish-platforms.sh` | written (pull request #60); dry runs pass for the mini program, React Native and Flutter (see "What was checked") |
| `publish-platforms.yml` (the CYLDeallocBlockExecutor name) | `.github/workflows/publish-platforms.yml` since master `dcb0f844`; Maven Central and npm. pub.dev stays in `release.yml` (`PUB_DEV_ENABLED`) |
| Android library for Central | `android/merged/library`: version from `-PclassifymenuVersion` (the tag), POM name, description, url, developers and scm, javadoc jar, in-memory signing, and a `central` repository that receives only `io/github/chenyilong/classifymenu/` |
| Version to release | current files: **1.0.6** (`scripts/release-version.sh get`, never tagged); newest tag: 1.0.5; next tag: **1.101.2 or higher** ([`scripts/check-version-floor.sh`](../scripts/check-version-floor.sh) refuses a lower one). Not yet verified (2026-12-17): the first real tag run of `release.yml` and `publish-platforms.yml` with the floor step; write the run id here when it happens. The tag also releases iOS |

## What is published where

| Platform | Registry | Package | Secrets |
| --- | --- | --- | --- |
| Android | Maven Central (Central Portal) | `io.github.chenyilong:cyl-collection-view-classify-menu` (after #59) | 4, below |
| React Native | npm | `cyl-collection-view-classify-menu-react-native` from 1.0.6, `react-native-cyl-tag-list` up to 1.0.5 (deprecated) | none after the first publish (OIDC); `NPM_TOKEN` (or a first publish by hand) for the first one of a new name |
| Mini Program | npm | `cyl-collection-view-classify-menu-miniprogram` from 1.0.6, `cyl-tag-list-miniprogram` up to 1.0.5 (deprecated) | same as above |
| Flutter | pub.dev | `cyl_collection_view_classify_menu` from 1.0.6, `cyl_tag_list` up to 1.0.5 (discontinued) (the HarmonyOS part `cyl_collection_view_classify_menu_ohos`, until 1.0.5 `cyl_tag_list_ohos`, is `publish_to: none`) | none (OIDC); the first version by hand; repository variable `PUB_DEV_ENABLED=true` |
| HarmonyOS | OpenHarmony third-party library center (ohpm) | HAR `cyl-collection-view-classify-menu` (named `@cyl/classifymenu` before 1.0.6, never published) | none in CI: by hand (below) |
| iOS | SwiftPM tag and mirror | `CollectionViewClassifyMenu-Swift` | `SWIFT_MIRROR_TOKEN` |

Renamed on 2026-12-08 (owner's naming rule, package names only, released together in 1.0.6): base = the CocoaPods name with `cyl`,
`cyl-collection-view-classify-menu`; pub.dev snake_case (`_ohos` for the HarmonyOS part), Maven and ohpm kebab-case, npm kebab-case
plus `-react-native` / `-miniprogram`. Registries cannot rename: the old names stay at 1.0.5; the owner discontinues `cyl_tag_list` on
pub.dev (suggested replacement `cyl_collection_view_classify_menu`) and runs `npm deprecate <old> "Renamed to <new>"` for both npm
packages. Folders (`flutter/cyl_tag_list`, `packages/cyl-tag-list-miniprogram`, `react-native/react-native-cyl-tag-list`,
`harmony/classifymenu`) keep their names.

"Gradle" users consume the Android package from Maven Central, so no Gradle key is needed: the Gradle Plugin Portal is only for Gradle plugins (keys `gradle.publish.key` and `gradle.publish.secret`), and this library is not one. JitPack builds from a tag on request and needs no key, but this repository has no `jitpack.yml`, so JitPack is not a supported route today. CocoaPods trunk is read-only since 2026-12-02: the git tag is the release.

**Order across repositories.** The Android library depends on `io.github.chenyilong:cyl-animated-item:1.101.1` (since 1.0.6; before: `cyltabbarcontroller-animateditem` since 1.0.4) (and, through it, `cyl-badge` and `cyl-utils`), published from CYLTabBarController (its repository holds no Maven secret today, see "Checked on GitHub" below; how those modules are uploaded is not checked here). Those modules must be on Central before this library's POM resolves, and `-utils` still takes `com.github.ChenYilong.CYLDeallocBlockExecutor:cyl-dealloc-block-executor-core` from JitPack until CYLDeallocBlockExecutor is on Central: integrators then also need the JitPack repository. The Flutter plugin's Android part uses `io.github.chenyilong:cyl-collection-view-classify-menu`, so the Maven publication comes before the first pub.dev release. Broken knowingly on 2026-12-07 on the owner's order (as `cyl_tab_bar_controller` the same day): `cyl_tag_list` 1.0.2 is on pub.dev before `classifymenu` 1.0.2 is on Central, so its Android part resolves only after that.

Names checked on 2026-12-07 (free means the registry answered 404): npm `react-native-cyl-tag-list` and `cyl-tag-list-miniprogram` free; pub.dev `cyl_tag_list` free (taken by this project since 2026-12-07: 1.0.2 published); Maven Central has no artifact under `io/github/chenyilong/` (also 404 for the tab bar's `cyltabbarcontroller-animateditem` 1.100.0, 1.100.5 and 1.100.6). Names can be taken by anyone before you register: do it first.

## Secrets to create in GitHub

Same names as CYLDeallocBlockExecutor. Put the secrets in the repository (Settings > Secrets and variables > Actions) or in the environment `release`: a job with `environment: release` sees both, so secrets already set at repository level need no change. The environment (Settings > Environments, yourself as required reviewer; GitHub creates it on the first run if it is missing) only adds an approval step before the irreversible uploads. Add a tag ruleset (Settings > Rules) so that only you can create `x.y.z` tags. Repeat the first four in `ChenYilong/CYLTabBarController` if its Android modules are to be uploaded from CI.

| Secret | What | Needed for |
| --- | --- | --- |
| `MAVEN_CENTRAL_USERNAME` | Central Portal user token, username half | Android |
| `MAVEN_CENTRAL_PASSWORD` | Central Portal user token, password half | Android |
| `SIGNING_KEY` | armored private PGP key (`gpg --armor --export-secret-keys <id>`) | Android |
| `SIGNING_PASSWORD` | the key's passphrase | Android |
| `NPM_TOKEN` | npm granular access token, read and write, bypassing 2FA | npm, until a trusted publisher exists |
| `SWIFT_MIRROR_TOKEN` | fine-grained token, `contents: write` on `CollectionViewClassifyMenu-Swift` | iOS mirror |

`release.yml` also accepts the older name `SPM_MIRROR_TOKEN`; keep `SWIFT_MIRROR_TOKEN`, as in the other repositories. Repository **variables**: `PUB_DEV_ENABLED=true` (after the first pub.dev version exists) and the optional `MACOS_RUNNER` (`ios.yml` reads `vars.MACOS_RUNNER || 'macos-26'`; not set today). Nothing else: pub.dev and npm (after the first publish) use GitHub's OIDC token (the jobs have `id-token: write`). JitPack needs no secret.

### Checked on GitHub (2026-12-07, names only; `gh secret list`, `gh variable list`, `gh api repos/<repo>/environments`)

A GitHub secret can only be written, never read back, and repositories of a personal account share nothing: each repository needs its own value for the same name. The names are what must agree between the workflow, the script and this table.

| Name | CollectionViewClassifyMenu (this repository) | CYLDeallocBlockExecutor (the model) | CYLTabBarController |
| --- | --- | --- | --- |
| `SWIFT_MIRROR_TOKEN` | set (2026-12-03); `release.yml` reads `SPM_MIRROR_TOKEN \|\| SWIFT_MIRROR_TOKEN` | set | set |
| `MAVEN_CENTRAL_USERNAME`, `MAVEN_CENTRAL_PASSWORD`, `SIGNING_KEY`, `SIGNING_PASSWORD` | set (2026-12-06, 21:38–21:43 UTC) | set (2026-12-06) | **not set** |
| `NPM_TOKEN` | set (2026-12-06, 21:45 UTC) | set (2026-12-06) | not set |
| `JETPACK_ACCESS_TOKEN` | not set; nothing here reads it | set (2026-12-06); not named in the model document | not set |
| `COCOAPODS_TRUNK_TOKEN` | not set (the trunk is read-only, nothing needs it) | not set | set (2026-11-04) |
| environment `release` | **does not exist** (only `copilot`); GitHub creates it on the first run that names it, add the required reviewer then | exists | does not exist |
| variables (`PUB_DEV_ENABLED`, `MACOS_RUNNER`) | `PUB_DEV_ENABLED=true` (set 2026-12-07 with the owner's `gh` login) | none | none |

So for this repository the six names above are the right ones (the same six the model repository holds), and since 2026-12-06 21:45 UTC all six exist here: no further secret is needed in this repository. Still missing: the environment `release` with a required reviewer (create it before the first tag; one created by GitHub on the first run has no reviewer, so the uploads would not wait for approval), and the four Maven secrets in `ChenYilong/CYLTabBarController`, whose Android modules must reach Central first. `JETPACK_ACCESS_TOKEN` is not needed.

**The signing pair is required for Maven Central.** Central refuses a deployment in which any file lacks a PGP signature (`.asc`); the user token only says who uploads. Without `SIGNING_KEY` or `SIGNING_PASSWORD` the Android job must stop before the upload and name the missing secret. The only ways around it are to skip Maven Central, or to create a key inside CI, which Central cannot verify against a keyserver. Look for an existing key before making one: the key CYLTabBarController used for Maven (and CYLDeallocBlockExecutor reuses) is on the computer that published there; an agent session does not export a private key into a chat. On that computer:

- `gpg --list-secret-keys --keyid-format long`: the 16 characters after `sec   rsa4096/` are `<KEY_ID>`; `gpgconf --list-dirs homedir` shows where the keys live (usually `~/.gnupg`).
- `gpg --armor --export-secret-keys <KEY_ID> | pbcopy`, then paste into the GitHub secret `SIGNING_KEY` (do not commit it, do not print it); the key's passphrase is `SIGNING_PASSWORD`.
- `gpg --keyserver hkps://keyserver.ubuntu.com --send-keys <KEY_ID>`: Central verifies the signatures against the public key on a keyserver.
- `gpg --armor --export <KEY_ID> > cyl-public.asc`: the public key as a file, to check a signature later.

CI has no gpg keyring: Gradle signs in memory with the two secrets (`android/merged/library/build.gradle.kts` reads `SIGNING_KEY` and `SIGNING_PASSWORD` from the environment), and every file of the deployment (aar or jar, pom, sources, javadoc) needs its own `.asc`. If no computer has the key, make a new one once, on your own machine:

1. `gpg --full-generate-key`, and answer its questions like this:
   - **Kind of key: `1` (RSA and RSA).** It is the default; option `4` (RSA, sign only) also signs for Maven Central, but the default is what Gradle's signing documentation and most Central guides use. Do not choose DSA, ECC or "existing key on a card".
   - **Key size: `4096`.**
   - **Valid for: `2y`** (confirm with `y`). An expired key makes Central reject the next upload, so put a reminder in your calendar and extend it with `gpg --edit-key <key id>`, `expire`, `save`, then upload the public key again. `0` (never expires) also works and removes that chore; for a key whose private half sits in a GitHub secret, `2y` is the safer choice.
   - **Real name and e-mail:** they become public on the keyserver. Use `ChenYilong` and your GitHub no-reply address (`<number>+ChenYilong@users.noreply.github.com`, shown in GitHub Settings > Emails), not a private address. Central does not check the e-mail.
   - **Passphrase:** a strong one, not empty. It is `SIGNING_PASSWORD`.
2. `gpg --list-secret-keys --keyid-format LONG`: note the key id.
3. `gpg --keyserver hkps://keyserver.ubuntu.com --send-keys <key id>`: Central looks the public key up on keyservers.
4. `gpg --armor --export-secret-keys <key id>`: the whole output, with the BEGIN and END lines, is `SIGNING_KEY`.

**If step 3 fails with "no route to host" (or a timeout).** Plain `--keyserver keyserver.ubuntu.com` talks to the HKP port 11371, which many networks, company firewalls and proxies block. Try in this order:

1. Use HTTPS, port 443: `gpg --keyserver hkps://keyserver.ubuntu.com --send-keys <key id>` (the commands above already say `hkps://`). Behind a proxy add `--keyserver-options http-proxy=http://<host>:<port>`.
2. Upload in the browser, which needs no gpg network access: `gpg --armor --export <key id>`, copy the whole output, and paste it at https://keyserver.ubuntu.com/#submitKey. Do the same at https://keys.openpgp.org/upload if you want a second keyserver (the page then offers to verify your e-mail; searching by fingerprint works without it).
3. Another network: a phone hotspot or a VPN, then step 1 again.
4. Check that the key is public: open `https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x<key id>` in a browser; it must show a `BEGIN PGP PUBLIC KEY BLOCK`. Or `gpg --keyserver hkps://keyserver.ubuntu.com --recv-keys <key id>` on another computer. A new key can need a few minutes to appear.

A token and a key belong to the account, not to a repository: the same Central token and the same key serve this repository, CYLDeallocBlockExecutor and CYLTabBarController; only the GitHub secret has to be entered in each.

## Registration, per platform

### Maven Central (Android)
CYLTabBarController publishes under `io.github.chenyilong` (its `scripts/publish-android.sh`, `docs/Android-Library.md`). If its namespace, user token and signing key are set up, steps 1 to 3 are done: reuse the same values here. Otherwise:
1. Sign in at https://central.sonatype.com with your GitHub account. Namespaces > add `io.github.chenyilong`; Central shows a verification key: create the public repository it names under your GitHub account, press Verify, then delete the repository.
2. Account > Generate User Token: the two values are `MAVEN_CENTRAL_USERNAME` and `MAVEN_CENTRAL_PASSWORD`.
3. Make or find the signing key (above): `SIGNING_KEY`, `SIGNING_PASSWORD`.
4. The first upload should use `publishingType=USER_MANAGED`: the deployment waits in the Portal until you press Publish (`CENTRAL_PUBLISHING_TYPE=AUTOMATIC` can change it after you trust the flow). Source: https://central.sonatype.org/publish/publish-portal-api/.
5. Locally the library is published to `android/merged/library/build/repo` by `android/scripts/gradle.sh merged :library:publishReleasePublicationToBuildRepository`, which also copies the tab bar modules it needs; the publish script will upload that layout, with signatures.

### npm (React Native, Mini Program)
1. Create an npm account and enable 2FA; add a granular token (packages: read and write) as `NPM_TOKEN`.
2. First release: the packages do not exist yet, so a trusted publisher cannot be configured. The workflow publishes with `NPM_TOKEN`.
3. After the first publish, on npmjs.com > the package > Settings > Trusted Publisher: GitHub Actions, user `ChenYilong`, repository `CollectionViewClassifyMenu`, workflow file `publish-platforms.yml`, environment `release`. Then delete `NPM_TOKEN`. The configuration expires if no publish succeeds within 2 days. Needs npm 11.5.1 or later and Node 22.14 or later (the job uses Node 24), GitHub-hosted runners, and `repository.url` equal to the GitHub repository (the script writes it). Source: https://docs.npmjs.com/trusted-publishers. Do not give `actions/setup-node` a `registry-url`: it sets `NODE_AUTH_TOKEN` and defeats the OIDC login.
4. Both packages publish from a temporary copy: version from the tag, `private` removed, `files` limited to the runtime files (no tests or examples). The React Native package is `react-native/react-native-cyl-tag-list` (version `0.1.0` today); the Mini Program package is `CrossPlatform/wechat-miniprogram/packages/cyl-tag-list-miniprogram` (`0.2.0`); the script publishes both, and the Maven artifact, at the tag's version (1.0.2 for the next tag); the owner can overrule before the tag.

### pub.dev (Flutter)
1. Sign in at https://pub.dev with a Google account. Publish the first version by hand: `scripts/flutter-release.sh <tag>` builds the package (dry run included); in the unpacked copy run `dart pub publish`.
2. On the package page > Admin > Automated publishing: enable GitHub Actions, repository `ChenYilong/CollectionViewClassifyMenu`, tag pattern `{{version}}` (our tags are bare `x.y.z`; pub.dev documents the placeholder, a pattern without a prefix is UNVERIFIED), and leave "require environment" off (`release.yml`'s `flutter-package` job has no `environment:`; add `environment: release` there first to require it). Source: https://dart.dev/go/automated-publishing. Anyone who can push a matching tag can publish: keep the tag ruleset.
3. Then set the repository variable `PUB_DEV_ENABLED=true`; `release.yml` publishes only with it.
4. The package has no pub.dev dependency except Flutter itself; its iOS part points at the SwiftPM mirror tag (`flutter-release.sh` rewrites the local path) and its Android part at `io.github.chenyilong:cyl-collection-view-classify-menu:<tag>` on Maven (`flutter-release.sh` sets the version since 2026-12-07, so `release.yml` and `publish-platforms.sh` ship the same package).

### HarmonyOS (ohpm)
No CI step, as in the other repository: `ohpm publish` asks for the private key's passphrase interactively, and no documented way to give it non-interactively was found. By hand, once per release: register at the OpenHarmony third-party library center, `ssh-keygen -m PEM -t RSA -b 4096` (the passphrase must not be empty), upload the public key in the personal center, `ohpm config set key_path <private key>`, `ohpm config set publish_id <id>`, build the HAR with DevEco Studio, set its version, `ohpm publish <har>`; a manual review follows. The HAR's dependencies are `file:` paths today (`cylanimateditem`, `cylbadge`, copied from CYLTabBarController): they must be published first, or the package must change to registry versions. UNVERIFIED here: no ohpm publish was ever run from this repository.

### WeChat (optional)
The npm library needs no WeChat account. A mini program account (AppID) and an upload key are only needed to upload the demo mini program; the key has an IP allow-list, so GitHub-hosted runners cannot upload: do it by hand in WeChat DevTools. The AppID is never written into this repository (`project.private.config.json` stays on the owner's computer; the repository keeps `touristappid`).

## Release order

1. **Merge #60** (the script, the Android publication for Central). #58 and #59 are merged (master `81700418`).
2. **Publish the tab bar's Android modules** from CYLTabBarController (its `scripts/publish-android.sh central`, press Publish in the Portal) and wait until `repo1.maven.org/maven2/io/github/chenyilong/cyl-animated-item/` answers 200.
3. **Secrets and registrations** as above (Maven: all four; npm: `NPM_TOKEN` for the first publish; `SWIFT_MIRROR_TOKEN`).
4. **Add the workflow.** Copy the staged `docs/todo/<date>/publish-platforms.yml` to `.github/workflows/publish-platforms.yml` (same file name: npm and pub.dev name it) on the release branch, with GitHub's "Add file". A tag push runs the workflow file of the tagged commit, so it must be in the commit that is tagged. Since 2026-12-07 sessions add workflow files themselves with the owner's `gh` login (workflow scope; `docs/instructions/ci-cd.md`); done for this file at `dcb0f844`.
5. **CI green**, merge, then `scripts/release.sh <x.y.z>`: it tags the main repository and the Swift mirror (`scripts/check-release-tags.sh` checks both), and the tag push starts `release.yml` and `publish-platforms.yml` (the other platforms, behind the `release` approval).
6. **Read the run.** Maven Central: the deployment waits in the Portal (`USER_MANAGED`); press Publish after it shows VALIDATED. Until then `repo1.maven.org` has nothing. npm: when the first publish worked, configure the trusted publisher and delete `NPM_TOKEN`. pub.dev: publish the first version by hand before the workflow can. HarmonyOS: by hand.
7. **A failed platform** is repaired by running the workflow again with the same tag (Actions > Publish platforms > Run workflow, tag `x.y.z`): platforms that already have the version print "already published" and are skipped.
8. **Afterwards**: the Android usage text names the Central coordinate, and the usage documents of the other platforms get their install lines.

## Run it

```
bash scripts/publish-platforms.sh <android|react-native|mini-program|flutter|all> <x.y.z>            # dry run, uploads nothing
bash scripts/publish-platforms.sh <platform> <x.y.z> --publish                                         # needs the tag on origin and the secrets
```

Each platform first asks its registry whether the version exists and then does nothing ("already published"), so a repair run of one platform is safe. A missing secret stops with its name, like the `SWIFT_MIRROR_TOKEN` step. Every run checks the version files (`scripts/release-version.sh check`); `--publish` also requires `scripts/check-release-tags.sh <x.y.z>` (the tag exists on both repositories). Android, React Native and Flutter stop before any upload while the pinned `io.github.chenyilong:cyltabbarcontroller-animateditem` version is not on Maven Central (a dry run only warns). All npm packages and the Maven artifact take the tag's version (the tracked `package.json` files say 0.1.0 and 0.2.0, and the hosts ask for `classifymenu:0.1.0` locally; the staged copies are rewritten). `harmonyos` prints the manual steps.

## What was checked (2026-12-06 and 2026-12-07, macOS)

- `io.github.chenyilong:cyl-collection-view-classify-menu:0.1.0` publishes to the local repository next to the tab bar modules; `android/scripts/check_build_repo.py` reports 0 problems; the React Native example's Android `assembleRelease` and the Flutter example's `tag_list_test` on an Android emulator pass against it.
- Registry answers and the GitHub secret, variable and environment names: see "Names checked" and "Checked on GitHub" above (no secret value was read).
- 2026-12-07, `scripts/publish-platforms.sh <platform> 1.0.2` (dry runs, PR #60): **mini program** `cyl-tag-list-miniprogram@1.0.2`, 82 files, 198 kB; **React Native** `react-native-cyl-tag-list@1.0.2`, 43 files (`src`, `lib`, `android`, `ios`, podspec, README, LICENSE; no build output), its Android part asking for `classifymenu:1.0.2`; **Flutter** `flutter pub publish --dry-run`, 0 warnings; **Android** the Central bundle holds only `io/github/chenyilong/classifymenu/1.0.2/` (aar, pom, module, sources and javadoc jars, checksums), POM with name, description, url, developers, scm and both licenses. The React Native build needed a fix: `tsconfig.build.json` replaced the base `exclude`, so `bob build` type-checked `harmony-example/` and failed.
- Signing: a throwaway key (temporary keyring, deleted afterwards) passed as the environment variables `SIGNING_KEY` and `SIGNING_PASSWORD` gave a `.asc` for the aar, pom, module, sources and javadoc jars, and `gpg --verify` accepted the pom's.
- **Verified since:** npm upload (`cyl-tag-list-miniprogram@1.0.2`, workflow run 47722806264) and pub.dev upload (`cyl_tag_list` 1.0.2 by hand).
- **UNVERIFIED:** the owner's real key, any upload to the Central Portal, the workflow's Maven and React Native jobs (stopped at the gate so far), pub.dev's prefix-less tag pattern, how CYLTabBarController uploads its Maven modules, the React Native podspec's `s.dependency "CollectionViewClassifyMenu"` with the trunk read-only, and everything under HarmonyOS.

## Owner decisions

1. The names above (npm `react-native-cyl-tag-list`, `cyl-tag-list-miniprogram`, pub.dev `cyl_tag_list`, Maven group `io.github.chenyilong`, artifact `classifymenu`). Changing one after the first publish is impossible; the CYLDeallocBlockExecutor packages use the `cyl-…` pattern (`cyl-dealloc-block-executor`), so `cyl-tag-list` for React Native would match it.
2. The version to release (1.0.2 in the version files). The script gives the npm packages and the Maven artifact the same version; overrule before the tag if they should keep 0.x.
3. The environment `release` with yourself as required reviewer (the six secrets are set since 2026-12-06), and the tag ruleset.
4. npm: configure the trusted publisher for `cyl-collection-view-classify-menu-miniprogram` and `cyl-collection-view-classify-menu-react-native` after their first publish (1.0.6, by `NPM_TOKEN`; earlier `cyl-tag-list-miniprogram`) (GitHub Actions, `ChenYilong/CollectionViewClassifyMenu`, workflow `publish-platforms.yml`, environment `release`), then delete `NPM_TOKEN` (npm warns that tokens bypassing 2FA are being restricted). The React Native package still needs `NPM_TOKEN` for its first publish, so keep the token until that one is out too.
