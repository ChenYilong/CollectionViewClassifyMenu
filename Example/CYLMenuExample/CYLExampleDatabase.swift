//
//  CYLExampleDatabase.swift
//  CYLMenuExample
//
//  The Example's SQLite database (libsqlite3 of the iOS SDK), so that every filter demo runs the
//  whole chain: tags selected → SQL built from them → query → list refreshed. It holds
//  - reviews / review_keywords: the reviews of scenario 1 (CYLReviewStore);
//  - places: shops and venues for the classify menu demo ported from CollectionViewClassifyMenu's
//    original app (its data.json categories and tags, and the regions of its filter);
//  - selections: the conditions each demo last confirmed, restored when it opens again.
//  The reviews and places are read from the copy of the bundled database (CYLPlacesDatabaseFile), attached as
//  `shared`; the selections are stored in this database (cyl_selections.sqlite, as on Android), so a new copy keeps them.
//

import Foundation
import SQLite3
import CollectionViewClassifyMenu

let CYLExampleDatabaseErrorDomain = "CYLExampleDatabaseErrorDomain"

/// SQLite's SQLITE_TRANSIENT: the text is copied before sqlite3_bind_text returns.
private let CYLSQLiteTransient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

/// A statement and the values bound to its "?" placeholders, as shown to the user.
@objcMembers
final class CYLExampleSQLQuery: NSObject {
    let sql: String
    /// NSString / String, NSNumber / numbers, or NSNull.
    let arguments: [Any]

    init(sql: String, arguments: [Any]? = nil) {
        self.sql = sql
        self.arguments = arguments ?? []
        super.init()
    }

    /// The SQL with each "?" replaced by its value ('text', numbers as is), for display only.
    func displayString() -> String {
        let parts = sql.components(separatedBy: "?")
        var result = ""
        for (index, part) in parts.enumerated() {
            result += part
            guard index + 1 < parts.count else { break }
            let value: Any = index < arguments.count ? arguments[index] : NSNull()
            if let text = value as? String {
                result += "'\(text.replacingOccurrences(of: "'", with: "''"))'"
            } else if let number = value as? NSNumber {
                result += number.stringValue
            } else {
                result += "NULL"
            }
        }
        return result
    }
}

@objcMembers
final class CYLExampleDatabase: NSObject {

    private static let sharedInstance: CYLExampleDatabase = {
        do {
            let url = try CYLPlacesDatabaseFile.folder().appendingPathComponent("cyl_selections.sqlite")
            let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            moveSelectionsDatabase(from: caches.appendingPathComponent("CYLMenuExample.sqlite"), to: url)
            return try CYLExampleDatabase(path: url.path)
        } catch {
            NSLog("[CYLMenuExample] Cannot open the selections database (%@), using an in-memory database.", String(describing: error))
            // An in-memory database can always be opened and filled.
            return try! CYLExampleDatabase(path: ":memory:")
        }
    }()

    /// Earlier versions kept the selections in Caches, which the system may empty: moves that file once.
    static func moveSelectionsDatabase(from old: URL, to new: URL) {
        let files = FileManager.default
        guard files.fileExists(atPath: old.path), !files.fileExists(atPath: new.path) else { return }
        do {
            try files.moveItem(at: old, to: new)
        } catch {
            NSLog("[CYLMenuExample] Cannot move %@ (%@).", old.path, String(describing: error))
        }
    }

    /// The Example's database, opened on first use.
    static func shared() -> CYLExampleDatabase {
        sharedInstance
    }

    /// Copies and opens the database off the main thread, at launch. A caller of shared() that arrives before it
    /// is done waits for it (the static property is initialized once).
    static func prepareInBackground() {
        DispatchQueue.global(qos: .userInitiated).async { _ = sharedInstance }
    }

    /// The same as shared() (the Objective-C name).
    @nonobjc static var sharedDatabase: CYLExampleDatabase {
        sharedInstance
    }

    let path: String
    private var handle: OpaquePointer?

    /// A database at `path` (":memory:" for an in-memory one) for the selections, with the shared data attached.
    init(path: String) throws {
        self.path = path
        super.init()
        if sqlite3_open_v2(path, &handle, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) != SQLITE_OK {
            let error = lastError()
            sqlite3_close(handle)
            handle = nil
            throw error
        }
        try createTables()
        try attachSharedDatabase()
    }

    deinit {
        if let handle {
            sqlite3_close(handle)
        }
    }

    func lastError() -> NSError {
        let message = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "cannot open the database"
        let code = handle.map { Int(sqlite3_errcode($0)) } ?? Int(SQLITE_CANTOPEN)
        return NSError(domain: CYLExampleDatabaseErrorDomain, code: code, userInfo: [NSLocalizedDescriptionKey: message])
    }

    // MARK: Statements

    private func preparedStatement(_ sql: String, arguments: [Any]?) throws -> OpaquePointer {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(handle, sql, -1, &statement, nil) == SQLITE_OK, let prepared = statement else {
            throw lastError()
        }
        for (offset, value) in (arguments ?? []).enumerated() {
            let index = Int32(offset + 1)
            let result: Int32
            if let text = value as? String {
                result = sqlite3_bind_text(prepared, index, text, -1, CYLSQLiteTransient)
            } else if let number = value as? NSNumber {
                let type = String(cString: number.objCType)
                let floating = type == "d" || type == "f"
                result = floating ? sqlite3_bind_double(prepared, index, number.doubleValue)
                                  : sqlite3_bind_int64(prepared, index, number.int64Value)
            } else {
                result = sqlite3_bind_null(prepared, index)
            }
            if result != SQLITE_OK {
                let error = lastError()
                sqlite3_finalize(prepared)
                throw error
            }
        }
        return prepared
    }

    /// Runs a statement that returns no rows. Arguments: String, NSNumber (or numbers) or NSNull.
    func executeSQL(_ sql: String, arguments: [Any]? = nil) throws {
        let statement = try preparedStatement(sql, arguments: arguments)
        let result = sqlite3_step(statement)
        sqlite3_finalize(statement)
        if result != SQLITE_DONE && result != SQLITE_ROW {
            throw lastError()
        }
    }

    /// Rows of a SELECT, one dictionary per row (column name → String, NSNumber or NSNull).
    func rows(forSQL sql: String, arguments: [Any]? = nil) throws -> [[String: Any]] {
        let statement = try preparedStatement(sql, arguments: arguments)
        defer { sqlite3_finalize(statement) }
        var rows: [[String: Any]] = []
        var result = sqlite3_step(statement)
        while result == SQLITE_ROW {
            var row: [String: Any] = [:]
            for column in 0..<sqlite3_column_count(statement) {
                let name = String(cString: sqlite3_column_name(statement, column))
                switch sqlite3_column_type(statement, column) {
                case SQLITE_INTEGER: row[name] = NSNumber(value: sqlite3_column_int64(statement, column))
                case SQLITE_FLOAT: row[name] = NSNumber(value: sqlite3_column_double(statement, column))
                case SQLITE_TEXT: row[name] = sqlite3_column_text(statement, column).map { String(cString: $0) } ?? ""
                default: row[name] = NSNull()
                }
            }
            rows.append(row)
            result = sqlite3_step(statement)
        }
        if result != SQLITE_DONE {
            throw lastError()
        }
        return rows
    }

    /// The same as rows(forSQL:arguments:) (the spelling of the Objective-C selector).
    @nonobjc func rowsForSQL(_ sql: String, arguments: [Any]? = nil) throws -> [[String: Any]] {
        try rows(forSQL: sql, arguments: arguments)
    }

    func rows(for query: CYLExampleSQLQuery) throws -> [[String: Any]] {
        try rows(forSQL: query.sql, arguments: query.arguments)
    }

    /// Runs `block` in one transaction: committed if it returns true, rolled back otherwise.
    @discardableResult
    func inTransaction(_ block: (CYLExampleDatabase) -> Bool) -> Bool {
        guard (try? executeSQL("BEGIN")) != nil else { return false }
        let ok = block(self)
        try? executeSQL(ok ? "COMMIT" : "ROLLBACK")
        return ok
    }

    /// Number of rows of a table.
    func count(ofTable table: String) -> Int {
        let sql = "SELECT COUNT(*) AS n FROM \"\(table.replacingOccurrences(of: "\"", with: ""))\""
        return ((try? rows(forSQL: sql))?.first?["n"] as? NSNumber)?.intValue ?? 0
    }

    /// The same as count(ofTable:) (the spelling of the Objective-C selector).
    @nonobjc func countOfTable(_ table: String) -> Int {
        count(ofTable: table)
    }

    // MARK: Schema and data

    private func createTables() throws {
        let statements = [
            // Earlier versions filled these tables here; left in place they would hide the attached ones. "main." and
            // before ATTACH: an unqualified name would reach the shared database.
            "DROP TABLE IF EXISTS main.review_keywords",
            "DROP TABLE IF EXISTS main.reviews",
            "DROP TABLE IF EXISTS main.places",
            "CREATE TABLE IF NOT EXISTS selections (scenario TEXT NOT NULL, section INTEGER NOT NULL, item INTEGER NOT NULL)",
        ]
        for sql in statements {
            try executeSQL(sql)
        }
    }

    /// The shared database of every platform's example (docs/cross-platform.md): the copy of the bundled
    /// Example-Shared/Database/cyl_places.sqlite, made from data.json by scripts/generate-places-db.py.
    static var sharedDatabaseURL: URL? {
        CYLPlacesDatabaseFile.url
    }

    /// Attaches the shared database (the same rows the Android example and the demo app read): its tables are
    /// queried by their unqualified names.
    private func attachSharedDatabase() throws {
        guard let shared = Self.sharedDatabaseURL else {
            throw NSError(domain: CYLExampleDatabaseErrorDomain, code: Int(SQLITE_CANTOPEN),
                          userInfo: [NSLocalizedDescriptionKey: "cyl_places.sqlite is not in the app bundle"])
        }
        try executeSQL("ATTACH DATABASE ? AS shared", arguments: [shared.path])
    }

    // MARK: Selections

    /// The [section, item] pairs a demo saved last, or nil.
    func savedSelection(forScenario scenario: String) -> [IndexPath]? {
        let rows = (try? rows(forSQL: "SELECT section, item FROM selections WHERE scenario = ? ORDER BY section, item",
                              arguments: [scenario])) ?? []
        guard !rows.isEmpty else { return nil }
        return rows.map { row in
            IndexPath(item: (row["item"] as? NSNumber)?.intValue ?? 0, section: (row["section"] as? NSNumber)?.intValue ?? 0)
        }
    }

    /// Saves a demo's selection (replacing the previous one).
    @discardableResult
    func saveSelection(_ indexPaths: [IndexPath], forScenario scenario: String) -> Bool {
        inTransaction { database in
            guard (try? database.executeSQL("DELETE FROM selections WHERE scenario = ?", arguments: [scenario])) != nil else {
                return false
            }
            for indexPath in indexPaths {
                guard (try? database.executeSQL("INSERT INTO selections VALUES (?, ?, ?)",
                                                arguments: [scenario, NSNumber(value: indexPath.section),
                                                            NSNumber(value: indexPath.item)])) != nil else {
                    return false
                }
            }
            return true
        }
    }
}
