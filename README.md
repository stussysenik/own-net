<p align="center">
  <strong>OwnNet</strong>
</p>

<p align="center">
  <em>Your digital mind, running on your own hardware.</em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Swift-5.9+-F05138?logo=swift&logoColor=white" alt="Swift 5.9+">
  <img src="https://img.shields.io/badge/iOS-17+-000000?logo=apple&logoColor=white" alt="iOS 17+">
  <img src="https://img.shields.io/badge/Zig-0.13+-F7A41D?logo=zig&logoColor=white" alt="Zig">
  <img src="https://img.shields.io/badge/Status-Phase%201%20Complete-brightgreen" alt="Phase 1 Complete">
</p>

---

## Why

I got tired of trusting cloud services with my saved links, notes, and screenshots — then watching them get acqui-hired, sunset, or enshittified.

OwnNet is a **personal knowledge collector**. Save anything — links, images, notes, ideas — and find it instantly through intelligent search. It's built to be self-hosted, offline-first, and yours forever.

This is a native rebuild from scratch. Not a web app wrapped in a shell. Not an Electron port. SwiftUI on the frontend, Zig at the core, Elixir on the backend. Each layer chosen for a reason.

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                       Clients                           │
│                                                         │
│    SwiftUI (iOS/macOS)            WASM (Web)            │
│          │                          │                   │
│          └──────────┬───────────────┘                   │
│                     │                                   │
│              ┌──────┴──────┐                            │
│              │  Zig Core   │  search · platform         │
│              │             │  detection · CRDT           │
│              └──────┬──────┘                            │
│                     │                                   │
├─────────────────────┼───────────────────────────────────┤
│                     │         Sync & Storage            │
│                     │                                   │
│           ┌─────────┴─────────┐                         │
│           │   ElectricSQL     │  offline-first           │
│           │   (SQLite)        │  local replica           │
│           └─────────┬─────────┘                         │
│                     │                                   │
├─────────────────────┼───────────────────────────────────┤
│                     │         Backend                   │
│                     │                                   │
│           ┌─────────┴─────────┐                         │
│           │  Elixir/Phoenix   │  API · AI enrichment    │
│           │                   │  Phoenix.Sync            │
│           └─────────┬─────────┘                         │
│                     │                                   │
│           ┌─────────┴─────────┐                         │
│           │  PostgreSQL       │  pgvector               │
│           │                   │  semantic search         │
│           └───────────────────┘                         │
└─────────────────────────────────────────────────────────┘
```

**Why these choices?**
- **SwiftUI** — native performance, native feel, no compromise
- **Zig** — compiles to WASM, C-interop for iOS, one codebase for search/sync across every platform
- **ElectricSQL** — real offline-first sync, not "retry when online" fake offline
- **Elixir/Phoenix** — LiveView for admin, Phoenix.Sync for real-time, OTP for resilience

## What's Built

Phase 1 is **code-complete**: 26 Swift files, ~3,700 lines of production code across all layers.

| Layer | Highlights |
|:------|:-----------|
| **Models** | `Card` with ~50 metadata fields, 10 card types, 19 platform identifiers with brand colors, smart query parsing |
| **Services** | Supabase CRUD + Realtime, Vercel API bridge, actor-based Keychain, lexical search engine, two-tier image cache |
| **ViewModels** | Paginated card loading, debounced search with filters, Apple Sign In auth flow |
| **Views** | Masonry grid, platform-aware card rendering, detail carousel, search, spaces, settings, share extension with offline queue |
| **Theme** | Design token system — 4px base grid, semantic spacing, typography scale, shadows |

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
└── tasks/                          # Planning and progress tracking
```

## Getting Started

### Prerequisites

- Xcode 16+ with iOS 17 SDK
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) — `brew install xcodegen`
- A [Supabase](https://supabase.com) project (URL + anon key)

### Setup

```bash
git clone https://github.com/stussysenik/own-net.git
cd own-net/apps/ios
xcodegen generate
open OwnNet.xcodeproj
```

### Configuration

Create `apps/ios/Config.xcconfig` with your credentials:

```
SUPABASE_URL = https://your-project.supabase.co
SUPABASE_ANON_KEY = your-anon-key
API_ENDPOINT = https://your-api.vercel.app/api/save
```

Then build with **Cmd+R** in Xcode, or:

```bash
xcodebuild -project apps/ios/OwnNet.xcodeproj \
  -scheme OwnNet \
  -sdk iphonesimulator \
  build
```

## Roadmap

| Phase | What | Status |
|:-----:|:-----|:-------|
| **1** | **SwiftUI MVP** — models, services, views, share extension | `████████████` Done |
| **2** | **Zig Core** — search engine, platform detection, CRDT sync | `░░░░░░░░░░░░` Next |
| **3** | **Elixir/Phoenix** — API, AI enrichment, Phoenix.Sync | `░░░░░░░░░░░░` Planned |
| **4** | **ElectricSQL Sync** — offline-first with local SQLite replica | `░░░░░░░░░░░░` Planned |
| **5** | **Full Platform** — macOS target, WASM web build | `░░░░░░░░░░░░` Planned |

## Design Decisions

| Convention | Why |
|:-----------|:----|
| Inside-out development | Data shapes drive everything. Models first, views last. |
| Explicit `CodingKeys` | Every `Codable` type maps `snake_case` ↔ `camelCase`. No implicit magic. |
| Swift `actor` isolation | Thread safety without locks. Services are actors, not classes. |
| 4px base unit grid | All spacing, radius, and typography derive from `DesignTokens.swift`. Consistency by default. |
| 19 platform detectors | URL patterns identify platforms (Twitter, YouTube, GitHub, ...) with brand-accurate colors. |

## Origin

OwnNet is a native rewrite of [mymind-clone-web](https://github.com/stussysenik/mymind-clone-web) — a full-stack Next.js app with Supabase, Vercel AI SDK, and server actions. The TypeScript implementation serves as the reference for search scoring, platform detection, and data modeling.

| | mymind-clone-web | OwnNet |
|:--|:-----------------|:-------|
| Frontend | Next.js 16 + React 19 | SwiftUI (iOS 17+) |
| Database | Supabase (PostgreSQL) | Supabase → ElectricSQL |
| Search | TypeScript lexical scoring | Swift port → Zig core |
| Auth | Supabase Auth | Apple Sign In → Supabase |
| AI | Vercel AI SDK + OpenAI | Elixir/Phoenix (planned) |
| Sync | Server-first | Offline-first (planned) |

---

<sub>Your digital mind should live on your own hardware. That's the whole idea.</sub>
