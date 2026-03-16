<!-- OPENSPEC:START -->
# OpenSpec Instructions

These instructions are for AI assistants working in this project.

Always open `@/openspec/AGENTS.md` when the request:
- Mentions planning or proposals (words like proposal, spec, change, plan)
- Introduces new capabilities, breaking changes, architecture shifts, or big performance/security work
- Sounds ambiguous and you need the authoritative spec before coding

Use `@/openspec/AGENTS.md` to learn:
- How to create and apply change proposals
- Spec format and conventions
- Project structure and guidelines

Keep this managed block so 'openspec update' can refresh the instructions.

<!-- OPENSPEC:END -->

# OwnNet

Native SwiftUI rewrite of mymind-clone-web with Zig universal core.

## Architecture

```
SwiftUI (iOS/macOS) ←→ Zig Core (search, platform detection, CRDT)
          ↕                        ↕
    ElectricSQL (SQLite)    WASM target (web)
          ↕
  Elixir/Phoenix (API, AI enrichment)
          ↕
  PostgreSQL + pgvector
```

## Monorepo Structure

```
own-net/
├── apps/ios/           # SwiftUI app (XcodeGen project.yml)
│   ├── OwnNet/         # Main app target
│   │   ├── Models/     # Card, CardMetadata, Space, Platform, CardType
│   │   ├── Services/   # Supabase, API, Keychain, Search, ImageCache
│   │   ├── ViewModels/ # Cards, Search, Auth
│   │   ├── Views/      # SwiftUI views (masonry, cards, detail, search)
│   │   └── Theme/      # Design tokens (spacing, colors, typography)
│   └── OwnNetShareExtension/  # iOS Share Sheet
├── core/               # Zig universal core (Phase 2)
├── server/             # Elixir/Phoenix backend (Phase 3)
└── tasks/              # todo.md, lessons.md
```

## Key Conventions

- **Inside-out development**: Models → Services → ViewModels → Views
- **CodingKeys everywhere**: All Codable types use explicit snake_case mapping
- **Actor isolation**: Services use `actor` for thread safety
- **Design tokens**: 4px base unit grid from DesignTokens.swift
- **Platform detection**: 19 platforms with brand-accurate colors

## Phase 1 Stack (Current)

- SwiftUI (iOS 17+)
- supabase-swift SDK
- Existing Vercel API for /api/save
- XcodeGen for project generation

## Commands

```bash
# Generate Xcode project
cd apps/ios && xcodegen generate

# Build
xcodebuild -project apps/ios/OwnNet.xcodeproj -scheme OwnNet -sdk iphonesimulator

# Source reference
ls ~/Desktop/mymind-clone-web/apps/web/lib/  # TypeScript sources
```
