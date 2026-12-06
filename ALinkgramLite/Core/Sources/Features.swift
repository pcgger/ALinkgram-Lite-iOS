import Foundation

/// Switches that open official features to everyone in ALinkgram Lite. Kept as functions in this module so the
/// official code that reads them still compiles without "will never be executed" warnings.
public enum ALinkgramLiteFeatures {
    /// Translation runs on the iPhone, so it needs no Premium.
    public static var translationForEveryone: Bool {
        return true
    }

    /// Telegram's "Send Logs" message menu item (a developer tool, on in test builds); hidden in ALinkgram Lite.
    public static var showsDebugSendLogs: Bool {
        return false
    }

    private static let videoScrubKey = "ALinkgramLite.VideoScrub.Enabled"

    /// Dragging left and right on a video scrubs (ALinkgram Lite settings, on by default).
    public static var videoScrubEnabled: Bool {
        get {
            return UserDefaults.standard.object(forKey: videoScrubKey) as? Bool ?? true
        }
        set {
            UserDefaults.standard.set(newValue, forKey: videoScrubKey)
        }
    }
}
