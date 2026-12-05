import Foundation

/// Switches that open official features to everyone in ALinkgram Lite. Kept as functions in this module so the
/// official code that reads them still compiles without "will never be executed" warnings.
public enum ALinkgramLiteFeatures {
    /// Translation runs on the iPhone, so it needs no Premium.
    public static var translationForEveryone: Bool {
        return true
    }
}
