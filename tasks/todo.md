# OwnNet Implementation Progress

## Step 0: Setup
- [x] Create monorepo structure in `~/Desktop/own-net/`
- [x] Initialize git repository
- [x] Create Xcode project with OwnNet + OwnNetShareExtension targets
- [x] Add `supabase-swift` SPM dependency (in project.yml)
- [x] Set up App Groups + Keychain Sharing entitlements
- [ ] Clone and install `stussysenik/cc-config` globally
- [ ] Configure Supabase credentials in xcconfig

## Phase 1: SwiftUI MVP

### Models (THE INSIDE)
- [x] `CardType.swift` — 10-case enum with display names and SF Symbols
- [x] `CardMetadata.swift` — ~50 optional fields, flat struct with CodingKeys
- [x] `Card.swift` — Core entity with snake_case CodingKeys
- [x] `Space.swift` — Smart Space with query parsing and card matching
- [x] `Platform.swift` — 19 platforms with detection, colors, icons

### Services (PERSISTENCE LAYER)
- [x] `KeychainService.swift` — actor-based, shared App Group access
- [x] `SupabaseService.swift` — CRUD, pagination, Realtime subscription
- [x] `APIService.swift` — POST to existing Vercel /api/save
- [x] `SearchEngine.swift` — lexical scoring ported from search.ts
- [x] `ImageCache.swift` — NSCache + URLCache, CachedAsyncImage view
- [x] `Config.swift` — centralized app configuration

### Theme
- [x] `DesignTokens.swift` — spacing, radius, typography, shadows, grid

### ViewModels (STATE MANAGEMENT)
- [x] `CardsViewModel.swift` — pagination, infinite scroll, Realtime
- [x] `SearchViewModel.swift` — debounced search with type/tag filters
- [x] `AuthViewModel.swift` — Apple Sign In → Supabase → Keychain

### Views (THE OUTSIDE)
- [x] `MasonryGridView.swift` — WaterfallLayout (Layout protocol)
- [x] `CardView.swift` — platform-aware card renderer
- [x] `CardDetailView.swift` — carousel, notes editor, tag chips, actions
- [x] `SearchView.swift` — debounced input, filters, results grid
- [x] `SpacesView.swift` — space grid with smart filtering
- [x] `SettingsView.swift` — theme, accent, account
- [x] `ContentView.swift` — root navigation with auth gate
- [x] `LoginView.swift` — Apple Sign In
- [x] `AddView.swift` — URL/note quick-save

### Share Extension
- [x] `ShareViewController.swift` — adapted with offline queue

### Remaining
- [ ] Resolve SPM dependencies (xcodebuild)
- [ ] Configure Supabase URL/key via xcconfig
- [ ] Test on Simulator
- [ ] Auth flow end-to-end
- [ ] Verify card loading from Supabase
- [ ] Verify search matches web app results

## Phase 2: Zig Core — Not started
## Phase 3: Elixir/Phoenix Backend — Not started
## Phase 4: ElectricSQL Sync — Not started
## Phase 5: Full Platform — Not started
