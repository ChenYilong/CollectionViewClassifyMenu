#!/usr/bin/env swift
// Usage: swift scripts/release-ram/display-mirror.swift [--off] [--status] [--dry-run]      macOS only.
//
// Mirrors every display onto the main one, or with --off makes them separate again. The change lasts until you log out
// or change it in System Settings > Displays. --status only lists the displays.
import CoreGraphics
import Foundation

let arguments = Set(CommandLine.arguments.dropFirst())
func say(_ text: String) { print("[display-mirror] \(text)") }
guard arguments.isSubset(of: ["--off", "--status", "--dry-run"]) else {
    say("unknown option; use --off, --status or --dry-run")
    exit(2)
}

var count: UInt32 = 0
var ids = [CGDirectDisplayID](repeating: 0, count: 16)
guard CGGetOnlineDisplayList(16, &ids, &count) == .success, count > 0 else {
    say("no display found (no window server access?)")
    exit(1)
}
let displays = Array(ids.prefix(Int(count)))
let main = CGMainDisplayID()
func report() {
    for id in displays {
        let source = CGDisplayMirrorsDisplay(id)
        let role = id == main ? "main" : (source == kCGNullDirectDisplay ? "separate" : "mirrors display \(source)")
        say("display \(id) \(CGDisplayPixelsWide(id))x\(CGDisplayPixelsHigh(id)): \(role)")
    }
}
report()
if arguments.contains("--status") { exit(0) }

let off = arguments.contains("--off")
let others = displays.filter { $0 != main }
if others.isEmpty {
    say("only one display: nothing to mirror")
    exit(0)
}
if arguments.contains("--dry-run") {
    say("dry run: would \(off ? "separate" : "mirror onto display \(main)") \(others)")
    exit(0)
}
var configuration: CGDisplayConfigRef?
guard CGBeginDisplayConfiguration(&configuration) == .success, let change = configuration else {
    say("could not start a display change")
    exit(1)
}
for id in others {
    let result = CGConfigureDisplayMirrorOfDisplay(change, id, off ? kCGNullDirectDisplay : main)
    guard result == .success else {
        CGCancelDisplayConfiguration(change)
        say("display \(id) refused the change (error \(result.rawValue))")
        exit(1)
    }
}
let result = CGCompleteDisplayConfiguration(change, .forSession)
guard result == .success else {
    say("the display change failed (error \(result.rawValue))")
    exit(1)
}
sleep(2)
report()
say(off ? "displays are separate" : "displays are mirrored")
