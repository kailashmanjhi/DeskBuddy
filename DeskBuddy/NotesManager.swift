import AppKit
import Foundation

enum NotesManagerError: LocalizedError {
    case emptyNote
    case documentsFolderUnavailable

    var errorDescription: String? {
        switch self {
        case .emptyNote:
            return "Write something first."
        case .documentsFolderUnavailable:
            return "Could not find your Documents folder."
        }
    }
}

final class NotesManager {
    static let shared = NotesManager()

    private let fileManager: FileManager
    private let dateFormatter: DateFormatter

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        self.dateFormatter = formatter
    }

    var notesFolderURL: URL {
        get throws {
            guard let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
                throw NotesManagerError.documentsFolderUnavailable
            }

            return documentsURL.appendingPathComponent("DeskBuddy Notes", isDirectory: true)
        }
    }

    @discardableResult
    func saveQuickNote(_ content: String, date: Date = Date()) throws -> URL? {
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedContent.isEmpty else {
            return nil
        }

        let folderURL = try ensureNotesDirectory()

        let fileName = "\(dateFormatter.string(from: date))-quick-note.txt"
        let fileURL = folderURL.appendingPathComponent(fileName, isDirectory: false)
        try trimmedContent.write(to: fileURL, atomically: true, encoding: .utf8)

        return fileURL
    }

    @discardableResult
    func ensureNotesDirectory() throws -> URL {
        let folderURL = try notesFolderURL
        try fileManager.createDirectory(at: folderURL, withIntermediateDirectories: true)
        return folderURL
    }

    func openNotesFolder() {
        do {
            let folderURL = try ensureNotesDirectory()
            guard NSWorkspace.shared.open(folderURL) else {
                NSSound.beep()
                debugPrint("DeskBuddy could not open notes folder: \(folderURL.path)")
                return
            }
        } catch {
            NSSound.beep()
            debugPrint("DeskBuddy could not prepare notes folder: \(error.localizedDescription)")
        }
    }
}
