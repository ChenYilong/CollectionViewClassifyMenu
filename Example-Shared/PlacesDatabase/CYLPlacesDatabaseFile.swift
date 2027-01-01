//
//  CYLPlacesDatabaseFile.swift
//  The demo app and the Example (both compile this file)
//
//  The bundled places database, copied out of the app bundle as the Android example does
//  (ClassifyPlacesDatabase.kt): once per process, again whenever the copy differs from the bundled file, through a
//  temporary file renamed into place, on a background thread at launch.
//

import Foundation

enum CYLPlacesDatabaseFile {

    /**
     * The copy in Application Support, to be opened read-only. It is made once: a caller that arrives during the copy
     * waits for it. The bundled file itself when the copy fails; `nil` when the app does not bundle the database.
     */
    static let url: URL? = {
        guard let bundled = Bundle.main.url(forResource: "cyl_places", withExtension: "sqlite") else {
            NSLog("[CYLPlacesDatabaseFile] cyl_places.sqlite is missing from the app")
            return nil
        }
        do {
            let copy = try folder().appendingPathComponent(bundled.lastPathComponent)
            try copyIfNeeded(from: bundled, to: copy)
            return copy
        } catch {
            NSLog("[CYLPlacesDatabaseFile] Cannot copy the database (%@), using the bundled file.", String(describing: error))
            return bundled
        }
    }()

    /**
     * The app's databases folder, in Application Support: the system keeps it, unlike Caches. It is made when missing.
     */
    static func folder() throws -> URL {
        let folder = try FileManager.default
            .url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            // Without a sandbox (Mac) Application Support is shared by every app.
            .appendingPathComponent(Bundle.main.bundleIdentifier ?? "CYLPlacesDatabase", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /** Copies the database off the main thread, at launch, before a screen needs it. */
    static func prepareInBackground() {
        DispatchQueue.global(qos: .userInitiated).async { _ = url }
    }

    /**
     * Makes `copy` the same as `source`, and leaves it alone when it already is. The write is atomic (a temporary file
     * renamed into place), so a stopped copy never leaves half a database.
     */
    static func copyIfNeeded(from source: URL, to copy: URL) throws {
        let bytes = try Data(contentsOf: source)
        if let existing = try? Data(contentsOf: copy), existing == bytes { return }
        try bytes.write(to: copy, options: .atomic)
    }
}
