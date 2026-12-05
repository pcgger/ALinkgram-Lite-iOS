# ALinkgram Lite

A lightweight Telegram client for iOS built from the official Telegram-iOS source,
staying as close to the App Store release of Telegram as possible.

- Base: official `TelegramMessenger/Telegram-iOS`, the commit that matches the current
  App Store version (see `versions.json`).
- Everything of our own lives in this `ALinkgramLite/` folder. Changes to official files are
  kept to a minimum and every one is listed in `CHANGES-TO-OFFICIAL.md`.
- Swift changes in official files are wrapped in `// [ALinkgram Lite] begin` / `// [ALinkgram Lite] end`.

Configuration: copy `Configuration/build-configuration.template.json`, fill in your own
`api_id` / `api_hash` (https://my.telegram.org) and build as described in the top-level README.

Licensed under GPL v2 or later, like Telegram-iOS.
