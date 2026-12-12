#!/usr/bin/env python3
"""Write docs/cross-platform-api.md: the iOS configuration API, each row with its Flutter, React Native and mini program counterpart.

  cross_platform_api.py            write docs/cross-platform-api.md
  cross_platform_api.py --check    exit 1 when the document is out of date, or a counterpart is not verified
  cross_platform_api.py --todo     print the TODO rows, one per line: platform, row

Rows (all parsed from the Swift core, `CYLTagListView+CYLConfiguration.swift` and `CYLMenuDataSource.swift`):
  - every public static key of the key types (`CYLTagListKey`, `CYLMenuFoldControlKey`, `CYLTagSectionKey`,
    `CYLTagItemKey`, `CYLMenuStyleKey`, `CYLTagAppearanceKey`);
  - the public methods of `CYLTagListView` that file adds (create and apply a configuration);
  - the `CYLMenuDelegate` events a list built from a configuration reports, chosen in the map file `events`.
The values a key accepts are in its description (the Swift doc comment); they are not rows of their own.

A counterpart is verified by this script, never asserted:
  - Mini program (its own JavaScript implementation): the key string must be READ (`.key`, `["key"]` or `'key'`, comments
    removed) inside the function that the map file `miniProgramScopes` names for the key's type.
  - Flutter and React Native pass the whole configuration to the native cores unchanged (the script checks the anchors in
    the Dart / TypeScript, iOS and Android sources of each wrapper, `FORWARDS`). The counterpart is then the native cores'
    support: iOS Swift by definition, Android when the library has a constant with the key's name and value that its code
    uses (`android/merged/library/.../com/cyl/classifymenu`). A key the Android core lacks stays TODO for both wrappers.
  - Methods and events (not keys) and any row named in the map file `platforms` are checked by the file and the text
    the map names (`file` contains `contains`, comments removed for code files). `na` marks a row that cannot exist on
    the platform, with its reason; the row says `N/A: <reason>` and is not counted as done.
Score line per platform: `done / all rows (n N/A)`; the percentage is done / (all rows - N/A rows) x 100.
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
CORE = ROOT / "CollectionViewClassifyMenu/Class"
CONFIGURATION_SWIFT = CORE / "TagList/CYLTagListView+CYLConfiguration.swift"
DELEGATE_SWIFT = CORE / "Other/Tool/CYLMenuDataSource.swift"
ANDROID = ROOT / "android/merged/library/src/main/java/com/cyl/classifymenu"
MAP = ROOT / "scripts/cross-platform-api-map.json"
DOC = ROOT / "docs/cross-platform-api.md"
FLUTTER = ROOT / "flutter/cyl_tag_list"
REACT_NATIVE = ROOT / "react-native/react-native-cyl-tag-list"
MINI_PROGRAM = ROOT / "CrossPlatform/wechat-miniprogram/packages/cyl-tag-list-miniprogram/miniprogram_dist"

PLATFORMS = [("flutter", "Flutter"), ("reactNative", "React Native"), ("miniProgram", "Mini program")]

# The Android constants of a key type are named <prefix><Key name>, e.g. CYLTagListViewSections.
ANDROID_PREFIX = {
    "CYLTagListKey": "CYLTagListView", "CYLMenuFoldControlKey": "CYLMenuFoldControlKey", "CYLTagSectionKey": "CYLTagSection",
    "CYLTagItemKey": "CYLTagItem", "CYLMenuStyleKey": "CYLMenuStyle", "CYLTagAppearanceKey": "CYLTagAppearance",
}

KEEP = "<!-- bilingual:keep -->"
FLUTTER_DART = FLUTTER / "lib/cyl_collection_view_classify_menu.dart"
FLUTTER_KOTLIN = FLUTTER / "android/src/main/kotlin/com/cyl/cyl_tag_list/CylTagListPlugin.kt"
FLUTTER_SWIFT = FLUTTER / "ios/cyl_collection_view_classify_menu/Sources/cyl_collection_view_classify_menu/CylTagListPlugin.swift"
REACT_NATIVE_KOTLIN = REACT_NATIVE / "android/src/main/java/com/cyltaglist/CylTagListView.kt"
REACT_NATIVE_SWIFT = REACT_NATIVE / "ios/Bridge/CylTagListBridge.swift"
# The two branches of the `asset:` rewrite that each side keeps: the string with the prefix is changed, everything else is returned as it is.
KOTLIN_REWRITES = 'if (value.startsWith("asset:"))'
KOTLIN_RETURNS = "else -> value"
SWIFT_REWRITES = 'where string.hasPrefix("asset:")'
SWIFT_RETURNS = "default:"

# Where each wrapper hands the configuration to a native core: (file, text), all comments removed.
FORWARDS = {
    "flutter": [
        (FLUTTER_DART, "'configuration': widget.configuration"),
        (FLUTTER_KOTLIN, "tagList.applyConfiguration(resolved(configuration))"),
        (FLUTTER_KOTLIN, KOTLIN_REWRITES),
        (FLUTTER_KOTLIN, KOTLIN_RETURNS),
        (FLUTTER_SWIFT, "CylHostedTagListView(configuration: Self.resolvingAssets(in: configuration"),
        (FLUTTER_SWIFT, "tagList.applyConfiguration(Self.resolvingAssets(in: configuration"),
        (FLUTTER_SWIFT, SWIFT_REWRITES),
        (FLUTTER_SWIFT, SWIFT_RETURNS),
    ],
    "reactNative": [
        (REACT_NATIVE / "src/CylTagListView.native.tsx", "configuration={JSON.stringify(configuration)}"),
        (REACT_NATIVE_KOTLIN, "resolve(toKotlin(JSONObject(text.ifEmpty"),
        (REACT_NATIVE_KOTLIN, KOTLIN_REWRITES),
        (REACT_NATIVE_KOTLIN, KOTLIN_RETURNS),
        (REACT_NATIVE_SWIFT, "Self.resolvingAssets(in: (try? JSONSerialization.jsonObject"),
        (REACT_NATIVE_SWIFT, "tagList.applyConfiguration(configuration)"),
        (REACT_NATIVE_SWIFT, SWIFT_REWRITES),
        (REACT_NATIVE_SWIFT, SWIFT_RETURNS),
    ],
}


def string_end(text, i):
    """The index of the quote that closes the string literal opened at text[i] (a backslash escapes the next character)."""
    quote, j = text[i], i + 1
    while j < len(text) and text[j] != quote:
        j += 2 if text[j] == "\\" else 1
    return j


def comment_end(text, i):
    """The index after the comment that starts at text[i], or None when no comment starts there."""
    if text.startswith("//", i):
        j = text.find("\n", i)
        return len(text) if j < 0 else j
    if text.startswith("/*", i):
        j = text.find("*/", i + 2)
        return len(text) if j < 0 else j + 2
    return None


def strip_comments(text):
    """Source without comments (// and /* */), strings kept (a quote inside a comment, or `//` inside a string, is safe)."""
    out, i = [], 0
    while i < len(text):
        if text[i] in "\"'`":
            j = string_end(text, i)
            out.append(text[i:j + 1])
            i = j + 1
            continue
        end = comment_end(text, i)
        if end is None:
            out.append(text[i])
            end = i + 1
        i = end
    return "".join(out)


def read(path):
    return path.read_text(encoding="utf-8").replace("\r\n", "\n")


def skip_parameters(code, i):
    """The index after the parenthesis that closes a parameter list whose opening parenthesis is just before `i`."""
    parameters = 1
    while parameters:
        parameters += {"(": 1, ")": -1}.get(code[i], 0)
        i += 1
    return i


def block_from(code, start):
    """The `{ ... }` block that opens at code[start], or None when it never closes."""
    depth, i = 0, start
    while i < len(code):
        if code[i] in "\"'`":
            i = string_end(code, i)
        elif code[i] == "{":
            depth += 1
        elif code[i] == "}":
            depth -= 1
            if depth == 0:
                return code[start:i + 1]
        i += 1
    return None


def function_body(code, name):
    """The text of `function name(...) { ... }` in comment-free JavaScript, or None."""
    match = re.search(r"\bfunction\s+%s\s*\(" % re.escape(name), code)
    if not match:
        return None
    return block_from(code, code.index("{", skip_parameters(code, match.end())))


def doc_text(comment):
    lines = [re.sub(r"^\s*\*\s?", "", line) for line in comment.strip("/* \n").split("\n")]
    return re.sub(r"\s+", " ", " ".join(lines)).strip()


def swift_keys():
    source = read(CONFIGURATION_SWIFT)
    rows = []
    for enum in re.finditer(r"public enum (\w+Key)\s*\{(.*?)\n\}\n", source, re.S):
        for key in re.finditer(r'(?:/\*\*(.*?)\*/\s*)?public static let (\w+) = "([^"]*)"', enum.group(2), re.S):
            rows.append({"kind": "key", "type": enum.group(1), "name": key.group(2), "value": key.group(3),
                         "id": "%s.%s" % (enum.group(1), key.group(2)), "doc": doc_text(key.group(1) or "")})
    return rows


def swift_methods():
    """The public members that the configuration file adds to CYLTagListView, Swift-only ones (no obsoleted bridges)."""
    source = read(CONFIGURATION_SWIFT)
    rows = []
    for extension in re.finditer(r"\nextension CYLTagListView \{(.*?)\n\}\n", source, re.S):
        body = extension.group(1)
        pattern = re.compile(r"(?:/\*\*(.*?)\*/\s*)?((?:@[\w.]+(?:\([^)]*\))?\s*)*)public\s+(?:static\s+)?(?:convenience\s+)?"
                             r"(init|func|var)(?:\s+(\w+))?\s*(\(|:)([^\n{]*)", re.S)
        for m in pattern.finditer(body):
            if "obsoleted" in m.group(2):
                continue
            kind, name, rest = m.group(3), m.group(4), m.group(6)
            static = "static " if re.search(r"public\s+static", m.group(0)) else ""
            if kind == "var":
                signature = name
            else:
                labels = "".join(p.split(":")[0].split()[0] + ":" for p in re.split(r",\s*", rest.split(")")[0]) if ":" in p)
                signature = "%s(%s)" % (name or kind, labels)
            rows.append({"kind": "method", "id": "CYLTagListView.%s%s" % (static, signature), "doc": doc_text(m.group(1) or "")})
    return rows


def doc_before(source, position):
    """The text of the `/** ... */` comment that ends right before `position` (only white space between them), else ''."""
    end = source.rfind("*/", 0, position)
    begin = source.rfind("/**", 0, end)
    if end < 0 or begin < 0 or source[end + 2:position].strip():
        return ""
    return source[begin + 3:end]


def swift_events(chosen):
    """The CYLMenuDelegate methods the map file chooses, in the map's order, found in the Swift protocol."""
    source = read(DELEGATE_SWIFT)
    start = source.index("public protocol CYLMenuDelegate")
    body = source[start:]
    methods = {}
    for m in re.finditer(r"@objc\([^)]*\)\s*optional func menu\(_ menu: Any, ([^\n]*)\)(?: -> \w+)?\n", body):
        params = re.split(r",\s*(?=\w+ \w+:|\w+:)", m.group(1))
        labels = [p.split(":")[0].split()[0] for p in params]
        methods[labels[0]] = ("CYLMenuDelegate.menu(_:%s)" % "".join(l + ":" for l in labels), doc_text(doc_before(body, m.start())))
    rows = []
    for event in chosen:
        if event not in methods:
            raise SystemExit("map file events: %s is not a CYLMenuDelegate method" % event)
        rows.append({"kind": "event", "id": methods[event][0], "doc": methods[event][1]})
    return rows


class Android:
    """The key constants of the Android core's configuration layer and where the code uses them."""

    def __init__(self):
        self.files = {p.name: strip_comments(read(p)) for p in ANDROID.glob("*.kt")}
        self.constants = {}
        for code in self.files.values():
            for m in re.finditer(r'const val (\w+)(?::\s*String)?\s*=\s*"([^"]*)"', code):
                self.constants[m.group(1)] = m.group(2)

    def supports(self, row):
        name = ANDROID_PREFIX[row["type"]] + row["name"][0].upper() + row["name"][1:]
        if self.constants.get(name) != row["value"]:
            return None
        uses = sum(len(re.findall(r"\b%s\b" % name, code)) for code in self.files.values())
        return name if uses >= 2 else None


def mini_program_sources():
    cache = {}

    def code(relative):
        if relative not in cache:
            cache[relative] = strip_comments(read(MINI_PROGRAM / relative))
        return cache[relative]
    return code


def mini_reads(row, mapping, code):
    """The `file: function` of the mini program that reads the row's key, else None."""
    scopes = mapping["miniProgramScopes"].get(row["type"], [])
    word = re.escape(row["value"])
    pattern = re.compile(r"""(?:\.%s\b|["']%s["'])""" % (word, word))
    for scope in scopes:
        source = code(scope["file"])
        if "constant" in scope:
            # A key listed in a constant that the function reads (`APPEARANCE_STATES.forEach(... c[state] ...)`).
            definition = re.search(r"\bconst %s = [^;]*;" % re.escape(scope["constant"]), source)
            reader = function_body(source, scope["readBy"])
            if definition is None or reader is None:
                raise SystemExit("mini program scope %s: no constant %s or function %s" % (scope["file"], scope["constant"], scope["readBy"]))
            if pattern.search(definition.group(0)) and re.search(r"\b%s\b" % re.escape(scope["constant"]), reader):
                return "%s `%s()` through `%s`" % (scope["file"], scope["readBy"], scope["constant"])
            continue
        body = function_body(source, scope["function"])
        if body is None:
            raise SystemExit("mini program scope %s: no function %s" % (scope["file"], scope["function"]))
        if pattern.search(body):
            return "%s `%s()`" % (scope["file"], scope["function"])
    return None


def check_spec(platform, row_id, spec):
    """A map-file counterpart: its file must contain its text (comments removed). Returns the counterpart text."""
    if "na" in spec:
        return "N/A: " + spec["na"]
    path = ROOT / spec["file"]
    if not path.exists():
        raise SystemExit("map file %s %s: no file %s" % (platform, row_id, spec["file"]))
    text = read(path)
    if path.suffix in (".js", ".ts", ".tsx", ".dart", ".kt", ".swift"):
        text = strip_comments(text)
    if spec["contains"] not in text:
        raise SystemExit("map file %s %s: %s does not contain %r" % (platform, row_id, spec["file"], spec["contains"]))
    return spec["counterpart"]


# The only change the wrappers make on the way (the anchors above check that each side does nothing else): a string value that
# starts with "asset:" becomes the path of the app's bundled file (iOS and Android), so the keys whose values name a file get a note.
# React Native also sends JSON (a value of `undefined` is dropped; JSON null reaches iOS as NSNull and Android as null).
FILE_KEYS = {"image", "selectedImage", "animation", "titleImage", "backgroundImage"}


def forwards(platform):
    """Whether the wrapper passes the whole configuration to the native cores on both sides, changing only `asset:` strings."""
    for path, text in FORWARDS[platform]:
        source = strip_comments(read(path))
        if text == SWIFT_RETURNS:
            # The rewrite's other branch: every value that is not an `asset:` string is returned as it is.
            if not re.search(r"default:\s*return value", source):
                return False
        elif text not in source:
            return False
    return True


def native_note(row, platform, context):
    """The cell of a key that Flutter / React Native pass to the native cores: what supports it on Android, else None."""
    name = context["android"].supports(row)
    if not name:
        return None
    note = "passed to the native `applyConfiguration` (iOS `%s.%s`, Android `%s`)" % (row["type"], row["name"], name)
    if row["value"] in FILE_KEYS:
        note += "; an `asset:` string value is rewritten to the app's bundled file"
    if platform == "reactNative" and re.search(r"\b%s\??:" % re.escape(row["value"]), context["typed"]):
        note += "; typed in `CylTagListConfiguration`"
    return note


def counterpart(row, platform, context):
    """The verified counterpart of a row on a platform, or None (TODO)."""
    spec = context["specs"].get(row["id"], {}).get(platform)
    if spec:
        return check_spec(platform, row["id"], spec)
    if row["kind"] != "key":
        return None
    if platform == "miniProgram":
        found = mini_reads(row, context["mapping"], context["code"])
        return found and "reads `%s`: %s" % (row["value"], found)
    return native_note(row, platform, context) if context["passes"][platform] else None


def build():
    mapping = json.loads(read(MAP))
    rows = swift_keys() + swift_methods() + swift_events(mapping["events"])
    specs = mapping["platforms"]
    unknown = sorted(set(specs) - {r["id"] for r in rows})
    if unknown:
        raise SystemExit("map file platforms names rows the Swift core no longer has: " + ", ".join(unknown))
    context = {
        "mapping": mapping, "specs": specs, "android": Android(), "code": mini_program_sources(),
        "passes": {p: forwards(p) for p in ("flutter", "reactNative")},
        "typed": strip_comments(read(REACT_NATIVE / "src/CylTagListConfiguration.ts")),
    }
    for row in rows:
        row["cells"] = {platform: counterpart(row, platform, context) for platform, _ in PLATFORMS}
    return rows, mapping


def score_of(rows, platform):
    """(done, all rows, N/A rows, percentage of the rows that can exist on the platform)."""
    cells = [r["cells"][platform] for r in rows]
    na = sum(1 for c in cells if c and c.startswith("N/A:"))
    done = sum(1 for c in cells if c) - na
    return done, len(rows), na, 100.0 * done / (len(rows) - na)


def cell(text):
    return text.replace("|", "\\|")


def render(rows, mapping):
    out = [
        "---", "title: Cross-platform configuration API", "date: 2026-12-12", "tags: [flutter, react-native, miniprogram, api-parity, score]",
        "---", "",
        "# 跨平台配置 API / Cross-platform configuration API (iOS -> Flutter, React Native, mini program)", "",
        "| 中文 | English |", "|:---|:---|",
        "| 本文列出 iOS 核心（Swift）配置字典的每个键、配置层的公开方法，以及配置创建的列表会上报的事件，并给出 Flutter、React Native 和小程序中的对应项。由 `scripts/cross_platform_api.py` 根据 Swift 源码、各包的源码和 `scripts/cross-platform-api-map.json` 生成，不要手动修改表格。没有对应项的行为 `TODO`。 | Every key of the iOS core's (Swift) configuration dictionary, the public methods of its configuration layer and the events a list built from a configuration reports, each with its Flutter, React Native and mini program counterpart. Generated by `scripts/cross_platform_api.py` from the Swift sources, each package's sources and `scripts/cross-platform-api-map.json`; do not edit the tables by hand. A row without a counterpart is `TODO`. |",
        "| 对应项由脚本核对，不是手写断言。小程序是独立的 JavaScript 实现：键字符串必须被该键所属类型的解析函数读取（去掉注释后）。Flutter 和 React Native 把整个配置交给原生核心；脚本核对两个包 Dart / TypeScript、iOS（交给 Swift 核心的 `applyConfiguration`）和 Android 两侧的传递代码，两侧都只做一处改动：以 `asset:` 开头的字符串值会换成应用内置文件的路径（所以值为文件的键 `image`、`selectedImage`、`animation`、`titleImage`、`backgroundImage` 在行内有说明）；React Native 另外经过 JSON（`undefined` 被丢弃；JSON null 在 iOS 上是 NSNull，在 Android 上是 null）。对应项是原生核心的支持：iOS Swift 当然支持；Android 须有同名同值的键常量并且代码使用它。缺少 Android 常量的键，两个包都保持 `TODO`。键接受的值写在说明里，不单独成行。`N/A: 原因` 表示该平台不可能有这一项，不算已完成：评分行写作「完成 / 全部（n 项 N/A）」，百分比 = 完成 /（全部 − N/A）。 | Counterparts are verified by the script, not asserted. The mini program is its own JavaScript implementation: the key string must be read (comments removed) by the parsing function of the key's type. Flutter and React Native hand the whole configuration to the native cores unchanged (the script checks the forwarding code of each package's Dart / TypeScript, iOS and Android sources), so the counterpart is the native cores' support: iOS Swift by definition; Android when it has a key constant with the same name and value that its code uses. A key the Android core lacks stays `TODO` for both packages. The script checks both sides of each wrapper: Dart / TypeScript hands the map on, the iOS side passes it to the Swift core's `applyConfiguration`, the Android side to the Kotlin core's, and each side changes one thing only: a string value starting with `asset:` becomes the path of the app's bundled file (so the keys that take a file, `image`, `selectedImage`, `animation`, `titleImage` and `backgroundImage`, say so in their row); React Native also goes through JSON (`undefined` is dropped; JSON null is NSNull on iOS and null on Android). The values a key accepts are in its description, not rows of their own. `N/A: <reason>` marks a row that cannot exist on the platform; it is not counted as done: a score line reads `done / all rows (n N/A)` and the percentage is done / (all rows - N/A rows). |",
        "", "## 评分 / Score", "", KEEP,
    ]
    for platform, label in PLATFORMS:
        done, total, na, score = score_of(rows, platform)
        out.append("- **%s: %d / %d (%d N/A) = %.1f / 100.** 评分：%d / %d（%d 项 N/A）= %.1f / 100。" % (label, done, total, na, score, done, total, na, score))
    out += ["", "## 表 / Table", "", KEEP,
            "| iOS API | 说明 / Description | Flutter | React Native | Mini program |", "| --- | --- | --- | --- | --- |"]
    for row in rows:
        if row["kind"] == "key":
            description = 'key "%s". %s' % (row["value"], row["doc"])
            row_id = row["id"]
        else:
            description = "%s. %s" % (row["kind"], row["doc"])
            row_id = row["id"]
        cells = [cell(row["cells"][p] or "TODO") for p, _ in PLATFORMS]
        out.append("| `%s` | %s | %s | %s | %s |" % ((cell(row_id), cell(description)) + tuple(cells)))
    out += ["", "## 评分历史 / Score history", "", KEEP]
    out += ["- " + entry for entry in mapping["history"]]
    return "\n".join(out) + "\n"


def main():
    args = sys.argv[1:]
    rows, mapping = build()
    if "--todo" in args:
        for platform, _ in PLATFORMS:
            for row in rows:
                if not row["cells"][platform]:
                    print(platform, row["id"], sep="\t")
        return 0
    text = render(rows, mapping)
    if "--check" in args:
        if not DOC.exists() or read(DOC) != text:
            print("docs/cross-platform-api.md is out of date (run scripts/cross_platform_api.py)")
            return 1
        print("OK: docs/cross-platform-api.md matches the Swift core and the three packages.")
        return 0
    DOC.write_text(text, encoding="utf-8", newline="\n")
    for platform, label in PLATFORMS:
        done, total, na, score = score_of(rows, platform)
        print("%s: %d / %d (%d N/A) = %.1f" % (label, done, total, na, score))
    return 0


if __name__ == "__main__":
    sys.exit(main())
