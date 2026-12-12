# 🗺️ Kipsy — Master Development Roadmap

Kipsy is an intelligent visual knowledge vault that allows users to capture, organize, and visualize any kind of data (screenshots, PDFs, links, images, and notes) into an interactive Obsidian-like graph and mind map.

---

## 🏗️ System Architecture & Stack Decisions

- **Framework**: Flutter 3.x (Dart)
- **Architecture**: Feature-First Clean Architecture (`data`, `domain`, `presentation`)
- **State Management**: `flutter_bloc` / `cubit` (or `flutter_riverpod`)
- **Navigation**: `go_router` (declarative routing with auth guards)
- **Local Storage**: `drift` (SQLite ORM for graph relation nodes) + `flutter_secure_storage`
- **Media & Ingestion**: `photo_manager` (for local screenshot folder scanning)
- **Visualization**: `InteractiveViewer` + Custom `CustomPainter` / Force-Directed Graph Layout Engine

---

## 📅 Roadmap Checklist

### Phase 1: Project Setup & System Foundations
- [ ] **Dependencies & Tools Setup**
  - [ ] Add core packages: `go_router`, `flutter_bloc` (or `riverpod`), `drift`, `equatable`, `gap`, `flutter_svg`, `cached_network_image`.
  - [ ] Configure `analysis_options.yaml` for strict linting rules.
- [ ] **Directory & File Structure (Feature-First)**
  - [ ] Set up `lib/core/` (constants, theme, utils, network, errors, widgets).
  - [ ] Set up `lib/features/` (`auth`, `onboarding`, `home`, `ingest`, `graph`, `library`, `settings`).
- [ ] **Theme & Design System**
  - [ ] `app_colors.dart`: Light/Dark color palettes matching Figma design.
  - [ ] `app_typography.dart`: Text styles, font families, sizing scale.
  - [ ] `app_dimensions.dart`: Margins, paddings, border radius, icon sizes.
  - [ ] `app_theme.dart`: ThemeData configuration for Light & Dark mode.
- [ ] **Core Utilities & Base Components**
  - [ ] `custom_button.dart`, `custom_text_field.dart`, `loading_indicator.dart`, `error_view.dart`.
  - [ ] Date formatters, file helpers, URL validators, permission helpers.

---

### Phase 2: Onboarding & Authentication Flow
- [ ] **Splash Screen**
  - [ ] Configure `flutter_native_splash`.
  - [ ] Build animated splash logic to check auth token & onboarding status.
- [ ] **Onboarding Screen**
  - [ ] Build multi-slide onboarding widget matching Figma (illustrative values of Kipsy).
  - [ ] Store "onboarding_completed" flag in local preferences.
- [ ] **Authentication Screens**
  - [ ] **Welcome / Auth Home**: Social login options + Login/Register entry points.
  - [ ] **Login Screen**: Email/Password form validation, state handler, forgot password link.
  - [ ] **Register Screen**: Account creation form, terms checkbox, validation.
  - [ ] **Forgot & Reset Password**: Email recovery input and confirmation UI.
- [ ] **Auth Router Guard**
  - [ ] Connect auth state listener to `go_router` redirection logic.

---

### Phase 3: UI Navigation & Layout Framework
- [ ] **Main Shell Route & Bottom Navigation**
  - [ ] Implement `StatefulShellRoute` using `go_router` for bottom navigation persistence.
  - [ ] Design custom navigation bar tabs:
    - 🏠 **Home / Dashboard**
    - 📸 **Screenshot Ingest / Quick Capture**
    - 🧠 **Mind Map / Graph Visualizer**
    - 📚 **Library / Vault**
    - ⚙️ **Settings / Profile**

---

### Phase 4: Data Ingestion & Media Management Engine
- [ ] **Screenshot Folder Scanner**
  - [ ] Request storage/media permissions using `permission_handler` and `photo_manager`.
  - [ ] Scan local device screenshots folder for recent images.
  - [ ] Build "Screenshot Selection & Curation Grid" so users pick what to store vs discard.
- [ ] **Multi-Format Data Collectors**
  - [ ] **Links**: URL input + Metadata preview scraper (Title, Favicon, Description, OG Image).
  - [ ] **PDFs**: File picker integration, thumbnail generator, page count & text extractor.
  - [ ] **Images & Camera**: Quick snapshot & image import.
  - [ ] **Notes & Markdown**: Rich text / Markdown quick note creator.

---

### Phase 5: Knowledge Graph & Mind Map Engine (Obsidian Style)
- [ ] **Graph Data Models**
  - [ ] Define `Node` (id, title, payloadType, tags, creationDate, color).
  - [ ] Define `Edge` (sourceNodeId, targetNodeId, relationType, strength).
- [ ] **Force-Directed Layout Canvas**
  - [ ] Implement Force-Directed placement algorithm (nodes repel, edges pull).
  - [ ] Render node network with smooth `CustomPainter`.
  - [ ] Add touch controls: Pinch-to-zoom, panning (`InteractiveViewer`), node drag-and-drop.
- [ ] **Node Interaction & Details View**
  - [ ] Node selection highlight & connection preview.
  - [ ] Bottom sheet or side modal for node payload preview (view link, read PDF, open screenshot).
  - [ ] Manual node linking tool (draw connection between 2 items).

---

### Phase 6: Categorization & Intelligent Tagging
- [ ] **Tagging & Collections System**
  - [ ] Automatic tag extraction from text/OCR/URLs.
  - [ ] Manual custom tags & color-coded collections.
- [ ] **Search & Filtering System**
  - [ ] Global search bar across all captured data types.
  - [ ] Filter by content type (Screenshots, PDFs, Links, Notes), tag, date range, or graph node depth.

---

### Phase 7: State Management & Data Persistence
- [ ] **Local Relational Database Setup**
  - [ ] Setup `Drift` schema for items, tags, links, and relationships.
  - [ ] Build local repository pattern for CRUD operations.
- [ ] **Cloud Sync & Backup (Optional / Phase 2 Backend)**
  - [ ] Integrate Supabase / Firebase for encrypted cloud backup & cross-device sync.

---

### Phase 8: Testing & Optimization
- [ ] **Unit & Repository Testing**
  - [ ] Test graph relationship logic and data parsers.
- [ ] **Widget & Integration Testing**
  - [ ] Test Auth flows, tab navigation, and screenshot ingestion grid.
- [ ] **Performance Profiling**
  - [ ] Optimize canvas frame rate for large graph nodes (100+ nodes).
  - [ ] Optimize image thumbnail caching & memory consumption.
