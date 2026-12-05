load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")

# ALinkgram Lite core: settings, ad-filter rules and our own strings. No UI, no Telegram types.
swift_library(
    name = "ALinkgramLiteCore",
    module_name = "ALinkgramLiteCore",
    srcs = glob([
        "Sources/**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    deps = [
        "//submodules/SSignalKit/SwiftSignalKit:SwiftSignalKit",
    ],
    visibility = [
        "//visibility:public",
    ],
)
