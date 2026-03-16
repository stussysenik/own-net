# OwnNet

> Your mind, natively. A ground-up SwiftUI rewrite of [mymind-clone-web](https://github.com/stussysenik/mymind-clone-web).

---

## What is this?

OwnNet is a **personal knowledge collector and search engine** — a place to save
links, images, notes, and ideas, then find them instantly through intelligent search.

The original [mymind-clone-web](https://github.com/stussysenik/mymind-clone-web)
was built with Next.js 16 + Supabase. OwnNet is **not a fork** — it's a native
iOS rebuild from scratch, designed to feel like it belongs on your phone.

The long-term vision: a **universal core in Zig** powering iOS, macOS, and web
(via WASM), with an **Elixir/Phoenix backend** for AI enrichment and sync.

---

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                      Clients                            │
│                                                         │
│   SwiftUI (iOS/macOS)           WASM (Web)              │
│         │                          │                    │
│         └──────────┬───────────────┘                    │
│                    │                                    │
│             ┌──────┴──────┐                             │
│             │  Zig Core   │  search · platform          │
│             │             │  detection · CRDT            │
│             └──────┬──────┘                             │
│                    │                                    │
├────────────────────┼────────────────────────────────────┤
│                    │        Sync & Storage               │
│                    │                                    │
│          ┌─────────┴─────────┐                          │
│          │   ElectricSQL     │  offline-first            │
│          │   (SQLite)        │  local replica            │
│          └─────────┬─────────┘                          │
│                    │                                    │
├────────────────────┼────────────────────────────────────┤
│                    │        Backend                      │
│                    │                                    │
│          ┌─────────┴─────────┐                          │
│          │  Elixir/Phoenix   │  API · AI enrichment      │
│          │                   │  Phoenix.Sync             │
│          └─────────┬─────────┘                          │
│                    │                                    │
│          ┌─────────┴─────────┐                          │
│          │  PostgreSQL       │  pgvector                 │
│          │                   │  semantic search           │
│          └───────────────────┘                          │
└─────────────────────────────────────────────────────────┘
```

---

## Project Structure

```
own-net/
├── apps/
│   └── ios/                        # SwiftUI app (XcodeGen)
│       ├── project.yml             # XcodeGen manifest
│       ├── OwnNet/
│       │   ├── Models/             # Card, CardMetadata, Space, Platform, CardType
│       │   ├── Services/           # Supabase, API, Keychain, Search, ImageCache
│       │   ├── ViewModels/         # Cards, Search, Auth
│       │   ├── Views/              # Masonry grid, cards, detail, search, settings
│       │   └── Theme/              # Design tokens (4px grid, typography, shadows)
│       └── OwnNetShareExtension/   # iOS Share Sheet
├── core/                           # Zig universal core (Phase 2)
├── server/                         # Elixir/Phoenix backend (Phase 3)
├── tasks/                          # todo.md, lessons.md
└── CLAUDE.md                       # AI assistant project context
```

---

## Roadmap

| Phase | What | Status |
|:------|:-----|:-------|
| **1** | **SwiftUI MVP** — Models, services, views, share extension | `███████████░` In Progress |
| **2** | **Zig Core** — Search engine, platform detection, CRDT sync | `░░░░░░░░░░░░` Not Started |
| **3** | **Elixir/Phoenix** — API, AI enrichment, Phoenix.Sync | `░░░░░░░░░░░░` Not Started |
| **4** | **ElectricSQL Sync** — Offline-first with local SQLite replica | `░░░░░░░░░░░░` Not Started |
| **5** | **Full Platform** — macOS target, WASM web build | `░░░░░░░░░░░░` Not Started |

---

## Current Status

**Phase 1 is code-complete.** 26 Swift files, ~3,700 lines of production code.

All layers are built:

- **Models** — `Card`, `CardMetadata` (~50 fields), `CardType` (10 variants),
  `Platform` (19 platforms with brand colors), `Space` (smart query parsing)
- **Services** — Supabase CRUD + Realtime, Vercel API bridge, actor-based Keychain,
  lexical search engine (ported from TypeScript), two-tier image cache
- **ViewModels** — Paginated card loading, debounced search with filters, Apple Sign In flow
- **Views** — Masonry grid, platform-aware cards, detail carousel, search, spaces,
  settings, share extension with offline queue
- **Theme** — Design tokens with 4px base grid, semantic spacing, typography scale

**What's next:** Resolve SPM dependencies, configure Supabase credentials, test on simulator,
verify end-to-end auth and card loading.

---

## Getting Started

### Prerequisites

- Xcode 16+ with iOS 17 SDK
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)
- A Supabase project (URL + anon key)

### Setup

```bash
# Clone
git clone https://github.com/stussysenik/own-net.git
cd own-net

# Generate Xcode project
cd apps/ios
xcodegen generate

# Open in Xcode
open OwnNet.xcodeproj
```

### Configuration

Create `apps/ios/Config.xcconfig`:

```
SUPABASE_URL = https://your-project.supabase.co
SUPABASE_ANON_KEY = your-anon-key
API_ENDPOINT = https://your-vercel-api.vercel.app/api/save
API_ENDPOINT_DEV = http://localhost:3000/api/save
```

### Build & Run

```bash
# Build for simulator
xcodebuild -project apps/ios/OwnNet.xcodeproj \
  -scheme OwnNet \
  -sdk iphonesimulator \
  build

# Or just hit Cmd+R in Xcode
```

---

## Key Conventions

| Convention | Why |
|:-----------|:----|
| **Inside-out development** | Models → Services → ViewModels → Views. Data shapes drive everything. |
| **CodingKeys everywhere** | All `Codable` types use explicit `snake_case` mapping. No assumptions. |
| **Actor isolation** | Services use Swift `actor` for thread safety. No locks, no races. |
| **Design tokens** | 4px base unit grid. All spacing, radius, and typography from `DesignTokens.swift`. |
| **Platform detection** | 19 platforms identified by URL pattern, each with brand-accurate colors. |

---

## Reference Project

OwnNet is a native rewrite of **[mymind-clone-web](https://github.com/stussysenik/mymind-clone-web)** —
a full-stack Next.js 16 app with Supabase, Vercel AI SDK, and server actions.

| Feature | mymind-clone-web | OwnNet |
|:--------|:-----------------|:-------|
| Framework | Next.js 16 + React 19 | SwiftUI (iOS 17+) |
| Database | Supabase (PostgreSQL) | Supabase → ElectricSQL |
| Search | TypeScript lexical scoring | Swift port → Zig core |
| Auth | Supabase Auth | Apple Sign In → Supabase |
| AI | Vercel AI SDK + OpenAI | Elixir/Phoenix (planned) |
| Sync | Server-first | Offline-first (planned) |
| Platforms | Web only | iOS → macOS → Web (WASM) |

The TypeScript source at `~/Desktop/mymind-clone-web/apps/web/lib/` serves as the
reference implementation for search scoring, platform detection, and data modeling.

---

<sub>Built with SwiftUI, designed for self-hosting, powered by the belief that your
digital mind should live on your own hardware.</sub>
