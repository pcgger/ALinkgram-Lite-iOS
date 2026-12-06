load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")

# ALinkgram Lite settings screen (Settings › ALinkgram Lite): ad filter, Saved Messages categories, video, translation,
# about. Opened from both of Telegram's Settings implementations (PeerInfoScreen and the v2 ProfileScreen).
swift_library(
    name = "ALinkgramLiteSettingsUI",
    module_name = "ALinkgramLiteSettingsUI",
    srcs = glob([
        "Sources/**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    deps = [
        "//ALinkgramLite/Core:ALinkgramLiteCore",
        "//submodules/SSignalKit/SwiftSignalKit:SwiftSignalKit",
        "//submodules/Display:Display",
        "//submodules/TelegramCore:TelegramCore",
        "//submodules/TelegramPresentationData:TelegramPresentationData",
        "//submodules/AccountContext:AccountContext",
        "//submodules/ItemListUI:ItemListUI",
        "//submodules/PromptUI:PromptUI",
        "//submodules/PresentationDataUtils:PresentationDataUtils",
    ],
    visibility = [
        "//visibility:public",
    ],
)
