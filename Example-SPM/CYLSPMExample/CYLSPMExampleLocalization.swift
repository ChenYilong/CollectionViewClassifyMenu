//
//  CYLSPMExampleLocalization.swift
//  CYLSPMExample
//
//  [EN] The example's strings live in CYLSPMExample.bundle (one .lproj per language); every lookup goes through
//       CYLSPMExampleLocalizedString. Keys are the Simplified Chinese text.
//  [CN] 本示例的文字放在 CYLSPMExample.bundle（每种语言一个 .lproj）；一律通过 CYLSPMExampleLocalizedString 查找。
//       键即简体中文原文。
//

import Foundation

enum CYLSPMExampleLocalization {
    private static var cachedBundle: Bundle?

    /**
     [EN] The .lproj of CYLSPMExample.bundle that matches the user's languages.
     [CN] CYLSPMExample.bundle 中与用户语言匹配的 .lproj。
     */
    static var resourceBundle: Bundle {
        if let bundle = cachedBundle {
            return bundle
        }
        let base = Bundle.main.url(forResource: "CYLSPMExample", withExtension: "bundle").flatMap(Bundle.init(url:)) ?? .main
        let language = Bundle.preferredLocalizations(from: base.localizations,
                                                     forPreferences: Locale.preferredLanguages).first ?? "zh-Hans"
        let bundle = base.path(forResource: language, ofType: "lproj").flatMap(Bundle.init(path:)) ?? base
        cachedBundle = bundle
        return bundle
    }
}

/**
 [EN] A string of CYLSPMExample.bundle; `arguments` fill its format specifiers.
 [CN] CYLSPMExample.bundle 中的文字；`arguments` 填入其格式占位符。
 */
func CYLSPMExampleLocalizedString(_ key: String, _ arguments: CVarArg...) -> String {
    let format = CYLSPMExampleLocalization.resourceBundle.localizedString(forKey: key, value: key, table: nil)
    return arguments.isEmpty ? format : String(format: format, arguments: arguments)
}
