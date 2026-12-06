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
| `submodules/GalleryUI/Sources/GalleryItemNode.swift` | Four closures (`canGoToPreviousItem`, `canGoToNextItem`, `goToPreviousItem`, `goToNextItem`) so a gallery item can page itself. |
| `submodules/GalleryUI/Sources/GalleryPagerNode.swift` | `makeNodeForItem` wires those closures to the pager. |
| `submodules/GalleryUI/Sources/Items/UniversalVideoGalleryItem.swift` | Owns an `ALinkgramLiteVideoGestures` (drag to scrub, previous / next buttons), attached and laid out in `containerLayoutUpdated`; long-press speed-up is ignored while scrubbing. |
| `submodules/GalleryUI/Sources/Items/ALinkgramLiteVideoGestures.swift` | New file, all ALinkgram Lite code (has to live in the GalleryUI module to reach the video item). |
| `submodules/TelegramUI/BUILD` | Depends on `//ALinkgramLite/Core:ALinkgramLiteCore`. |
| `submodules/TelegramUI/Sources/ChatHistoryEntriesForView.swift` | Ad filter: in the main chat history (`includeEmptyEntry`), a run of ads is replaced by one "N messages filtered" service row (`ALinkgramLiteAdFilterPass`). |
| `submodules/TelegramUI/Sources/ChatHistoryListNode.swift` | The history rebuilds when `ALinkgramLiteAdFilter.shared.versionSignal` changes (settings, expanded rows). |
| `submodules/TelegramUI/Sources/ChatController.swift` | `openUrl` hands `alinkgramlite://ads/<run>` (the filtered row) to the ad filter. |
| `submodules/TelegramUI/Sources/ChatInterfaceStateContextMenus.swift` | Message menu: "This Is an Ad" / "Not an Ad", and "Hide This Sender" in groups. |
| `submodules/TelegramUI/Sources/ALinkgramLiteAdFilterHistory.swift` | New file, all ALinkgram Lite code (needs TelegramUI's history types). |
| `submodules/Postbox/AllowedImporters.txt` | Allows `ALinkgramLiteAdFilterHistory.swift` to import Postbox (it builds history placeholder messages like the official history builder does). |
| `submodules/AccountContext/Sources/AccountContext.swift` | `TranslationConfiguration.with` returns `.system` for messages and chats on iOS 18+: translation runs on the iPhone (Apple's Translation framework) whatever the server configuration says. |
| `submodules/TelegramUI/Sources/ChatHistoryListNode.swift` | Chat translation is applied without Premium. |
| `submodules/TelegramUI/Sources/ChatControllerContentData.swift` | The "Translate to …" bar (one-tap translate) shows without Premium. |
| `submodules/TelegramUI/Components/TranslateHeaderPanelComponent/Sources/ChatTranslationPanelNode.swift` | The bar's buttons work without Premium (no Premium screen). |
| `submodules/TelegramUI/Components/Chat/ChatMessageTextBubbleContentNode/Sources/ChatMessageTextBubbleContentNode.swift` | A translated message keeps its original text; the translation follows as a quote. |
| `submodules/TelegramUI/Components/TranslateHeaderPanelComponent/BUILD` | Depends on `//ALinkgramLite/Core:ALinkgramLiteCore`. |
| `submodules/TelegramUI/Sources/ChatHistoryEntriesForView.swift` | Saved Messages categories: the sync document is never shown; a chosen category shows only its messages; a "Category: …" row sits at the bottom of Saved Messages. |
| `submodules/TelegramUI/Sources/ChatHistoryListNode.swift` | The history also rebuilds when the categories change. |
| `submodules/TelegramUI/Sources/ChatController.swift` | `openUrl` hands `alinkgramlite://categories` (the bottom row) to the categories picker. |
| `submodules/TelegramUI/Sources/ChatInterfaceStateContextMenus.swift` | Saved Messages message menu: "Add to Category…". |
| `submodules/TelegramUI/Sources/Chat/ChatControllerLoadDisplayNode.swift` | Opening Saved Messages starts the categories sync. |
| `submodules/ChatListUI/BUILD` | Depends on `//ALinkgramLite/Core:ALinkgramLiteCore`. |
| `submodules/ChatListUI/Sources/Node/ChatListNodeEntries.swift` | The categories sync document is never the Saved Messages preview. |
| `submodules/TelegramUI/Sources/ALinkgramLiteSavedCategoriesUI.swift` | New file, all ALinkgram Lite code (categories row, pickers, sync); listed in `Postbox/AllowedImporters.txt`. |
| `submodules/ChatListUI/Sources/ChatListSearchListPaneNode.swift` | Global search results never include the categories sync document. |
| `Telegram/BUILD` | `VersionInfoPlist` reads `ALinkgramLite/version.json` (our own version, 1.0.0 for the first release) instead of the official `versions.json`. |
| `submodules/GalleryUI/BUILD` | Depends on `//ALinkgramLite/Core:ALinkgramLiteCore` (the video drag switch). |
| `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/BUILD`, `.../ProfileScreen/BUILD` | Depend on `//ALinkgramLite/SettingsUI:ALinkgramLiteSettingsUI`. |
| `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoSettingsItems.swift` | Settings (classic): an "ALinkgram Lite" row below Language; "My Stars" only with a balance; no "Ask a Question" (Telegram's volunteer support does not cover this app). |
| `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoScreen.swift`, `PeerInfoScreenSettingsActions.swift` | `PeerInfoSettingsSection.aLinkgramLite` opens our settings screen. |
| `submodules/TelegramUI/Components/Settings/SettingsModel/Sources/SettingsRows.swift` (+ its tests) | Settings v2: the same three changes as the classic Settings. |
| `submodules/TelegramUI/Components/PeerInfo/ProfileScreen/Sources/Settings/SettingsRowViews.swift`, `SettingsActions.swift` | Settings v2: draws the "ALinkgram Lite" row and opens our settings screen. |
| `submodules/TelegramUIPreferences/Sources/TranslationSettings.swift` | "Show Translate Button" is on by default, so the message menu offers Translate without a trip to Language settings. |
| `submodules/GalleryUI/Sources/Items/UniversalVideoGalleryItem.swift` | Drag to scrub works on every video (Telegram only treats videos of 30 s or longer as seekable). |
| `submodules/TelegramUI/Sources/ChatHistoryEntriesForView.swift` | The Saved Messages categories row takes its date from the last shown message, not from the hidden sync document (no stray "Today" header). |
| `Telegram/Telegram-iOS/Resources/intro/telegram_sphere@2x.png`, `telegram_plane1@2x.png` (and the copies in `submodules/RMIntro/Sources/platform/ios/Resources/`) | Welcome screen: our app icon instead of Telegram's logo, the paper plane is transparent (Telegram API terms 2.4: no official logo). |
| `Telegram/Telegram-iOS/en.lproj/Localizable.strings` | Welcome screen first page: "ALinkgram Lite", "An unofficial app built on the Telegram API" (terms 2.2/2.3; the welcome screen always shows the English strings). |
| `Telegram/BUILD` | Info.plist: adds `NSLocationAlwaysAndWhenInUseUsageDescription` (App Store Connect ITMS-90683); drops `UIAppFonts` (the SF Camera font, see below). |
| `submodules/TelegramUI/BUILD` | `TelegramUIResources` leaves out `Resources/Fonts/AremacFS-*` (Apple's SF Camera font; ITMS-91198 rejects embedded Apple fonts from 2027-10-01; no code uses it). |
| `Telegram/BUILD`, `Telegram/Telegram-iOS/*.lproj/InfoPlist.strings` | Location and motion purpose strings name ALinkgram Lite instead of Telegram (the contacts one still says Telegram: contacts do go to Telegram's cloud). |
| `submodules/ChatListUI/Sources/Node/ChatListNodeEntries.swift` | When the categories sync document is the last message of Saved Messages, the chat list preview reads "Favorites categories synced" instead of being empty. |
| (all categories code) | Saved Messages categories use ALinkgram's document (`#alinkgram_favorites`, `alinkgram-favorites.json`, its JSON fields and TDLib message ids), so both apps share one set of categories; the first test builds' `#alinkgramlite_categories` document is deleted when found. |
| `submodules/AccountUtils/Sources/AccountUtils.swift`, `SettingsUI/Sources/DeleteAccountOptionsController.swift`, `SettingsUI/Sources/LogoutOptionsController.swift`, `PeerInfoScreen/Sources/PeerInfoScreenSettingsActions.swift`, `SettingsModel/Sources/SettingsRows.swift` (+ tests) | No limit on the number of accounts (Telegram allows 3, or 4 with Premium; the limit is client-side only). |
| `submodules/TelegramUI/Sources/AppDelegate.swift` | Starts ALinkgram Lite Pro at launch (StoreKit 2 entitlements and the transaction listener). |
| `submodules/TelegramUI/BUILD` | Depends on `//ALinkgramLite/SettingsUI:ALinkgramLiteSettingsUI` (the Pro page opens from Saved Messages categories). |
| `submodules/TelegramUI/Sources/ChatHistoryEntriesForView.swift` | (2026-12-05 later) The categories row and category filter were taken out of Saved Messages again; only the sync document stays hidden. Categories are managed in Settings › ALinkgram Lite › Categories. |
| `PeerInfoSettingsItems.swift`, `SettingsRows.swift` (+ tests) | No "Send a Gift" row in Settings (gifts are still sent from chats and profiles). |
| `submodules/TelegramUI/Sources/ChatInterfaceStateContextMenus.swift` | No "Send Logs" in the message menu (Telegram shows it whenever logging is on, which test builds turn on by default). |
