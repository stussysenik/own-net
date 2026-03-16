# Lessons Learned

## Session 1 (2026-03-16) — Initial Setup

1. **XcodeGen is available** — use `project.yml` instead of manual Xcode project creation
2. **Source types.ts has camelCase metadata keys** — but the database uses `snake_case`. Our CardMetadata CodingKeys handle both directions.
3. **Engagement counts can be `number | string`** — implemented FlexibleCount enum with Codable support
4. **Share Extension uses UIKit** not SwiftUI — keep it as UIKit UIViewController for compatibility
5. **Offline queue for Share Extension** — serialize failed saves to App Group container JSON file
