# Changes to official files

Every official file ALinkgram Lite changes, and why. Keep this list complete: it is what has
to be re-applied when moving to a newer official release.

| File | Change |
|---|---|
| `Telegram/BUILD` | App name: every `<string>Telegram</string>` (CFBundleDisplayName / CFBundleName of the app and its extensions) is `ALinkgram Lite`. |
| `Telegram/BUILD` | `app_icons` points to `//ALinkgramLite/Branding:ALinkgramLite_icon`; `alternate_icons = []` (marked `# [ALinkgram Lite]`). |
| `Telegram/Telegram-iOS/ar.lproj/InfoPlist.strings` | Localized display name is `ALinkgram Lite` (brand names are not translated). |
| `Telegram/Telegram-iOS/ko.lproj/InfoPlist.strings` | Same as above. |
| `submodules/TelegramUI/Sources/AppDelegate.swift` | `getAvailableAlternateIcons` returns no icons, so the in-app icon picker does not offer Telegram's icons. |
