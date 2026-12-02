import Foundation
import os.log

/// App logger that intentionally never accepts script content.
public enum AppLogger {
    private static let subsystem = "com.promptpilot.app"

    public static let general = Logger(subsystem: subsystem, category: "general")
    public static let detection = Logger(subsystem: subsystem, category: "detection")
    public static let overlay = Logger(subsystem: subsystem, category: "overlay")
    public static let persistence = Logger(subsystem: subsystem, category: "persistence")
    public static let shortcuts = Logger(subsystem: subsystem, category: "shortcuts")
}
