#!/usr/bin/env python3
"""The local Maven repository the Flutter and React Native hosts resolve from must be complete.

[EN] Run after `:library:publishReleasePublicationToBuildRepository`. For every POM in library/build/repo, each
dependency of the groups published only there (com.cyl, io.github.chenyilong) must be in that repository too: they are
not on Maven Central, so a missing one fails the host's build. The example hosts must also let JitPack serve
CYLDeallocBlockExecutor, which CYLTabBarController's utils module needs.
[CN] 在 `:library:publishReleasePublicationToBuildRepository` 之后运行。library/build/repo 中每个 POM 的依赖，凡属只发布在
这里的组（com.cyl、io.github.chenyilong），本仓库里也必须有：它们不在 Maven Central，缺一个宿主就构建失败。示例宿主还必须
允许 JitPack 提供 CYLTabBarController 的 utils 模块所需的 CYLDeallocBlockExecutor。

Usage: python3 android/scripts/check_build_repo.py [repository directory]
"""

import re
import sys
import xml.etree.ElementTree as ElementTree
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LOCAL_GROUPS = ("com.cyl", "io.github.chenyilong")
HOSTS = (
    "flutter/cyl_tag_list/example/android/build.gradle.kts",
    "react-native/react-native-cyl-tag-list/example/android/build.gradle",
)
NAMESPACE = {"m": "http://maven.apache.org/POM/4.0.0"}


def missing_artifacts(repository):
    problems = []
    poms = sorted(repository.rglob("*.pom"))
    if not poms:
        return [f"no POM under {repository}: publish the library first"]
    for pom in poms:
        for dependency in ElementTree.parse(pom).getroot().findall("m:dependencies/m:dependency", NAMESPACE):
            group, artifact, version = (
                dependency.findtext(f"m:{name}", default="", namespaces=NAMESPACE)
                for name in ("groupId", "artifactId", "version")
            )
            if group not in LOCAL_GROUPS:
                continue
            needed = repository.joinpath(*group.split("."), artifact, version, f"{artifact}-{version}.pom")
            if not needed.is_file():
                problems.append(f"{pom.name} needs {group}:{artifact}:{version}, which is not in the repository")
    return problems


def hosts_without_jitpack_group():
    allowed = re.compile(r'includeGroupByRegex\([\'"]com\\\\\.github\\\\\.ChenYilong')
    return [
        f"{host}: JitPack must also serve the group com.github.ChenYilong.CYLDeallocBlockExecutor"
        for host in HOSTS
        if not allowed.search((ROOT / host).read_text(encoding="utf-8"))
    ]


def main():
    repository = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "android/merged/library/build/repo"
    problems = missing_artifacts(repository) + hosts_without_jitpack_group()
    for problem in problems:
        print(problem)
    print(f"{len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
