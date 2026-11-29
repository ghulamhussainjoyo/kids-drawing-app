# Architecture — Kids Drawing App

**Status:** Initial technical baseline  
**Platforms:** iOS and Android  
**Prototype strategy:** Flutter first, then an equivalent React Native + Skia prototype. No production framework decision is made until both are benchmarked.

## 1. Architectural goals
- Natural, responsive freehand drawing.
- Accurate region-constrained painting with no bleed.
- Rendering independent from presentation widgets.
- Editable strokes/layers, undo/redo and offline persistence.
- High-resolution export.
- Measurable performance on physical devices.

## 2. Layered architecture
1. **Presentation:** screens, toolbar, brush picker, palette, gestures and accessibility.
2. **Application/state:** drawing session, commands, undo/redo, selection and document lifecycle.
3. **Domain:** document, layer, region, stroke and brush models.
4. **Rendering engine:** input sampling, stroke construction, brush rendering, clipping, compositing, caching and hit testing.
5. **Infrastructure:** artwork loading, persistence, asset decoding and export.

The UI sends normalized input and commands to the engine. It must not implement brush geometry or region clipping.

## 3. Codebase map (live tree)

**Last updated:** 2026-11-29

Single source of truth for file locations. Stack: Flutter `CupertinoApp`, Provider MVVM, Floor SQLite catalog (v2), SharedPreferences settings via `LocalStorage` → `SettingsRepository`, audio via `AppSound` (`flutter_soloud` effects, music and voice clips, `flutter_tts` as the voice fallback). User flow: **Splash → Genre → Gallery → Drawing**; settings from Genre via parent gate → `SettingDialog`.

Create a folder only when the first file needs it. Forbidden folder names: `utils`, `helpers`, `common`, `misc`, `shared` (except existing `lib/utils/responsive.dart`). AI coding rules live in `.cursor/rules/`.

### 3.1 Placement and imports

- `screen/` under each `lib/app/<feature>/` is the route widget only (`CupertinoPageScaffold`, `CupertinoPageRoute`).
- Sound, voice and haptics: `core/audio/`, behind the one `AppSound` facade. `core/audio` may read `types/` but never `state/`, `app/` or `data/`, so preferences are pushed in from `SettingViewModel`.
- Shared buttons: `core/ui/button/`. `PressButton` owns the press sound, haptic and timing; `CircleButton`, `RoundedButton` and `PillButton` compose it. Anything tappable goes through it — a raw `GestureDetector` with an `onTap` is a bug, because it makes no sound.
- Shared drawing logic: `core/engine/`. Each paint engine: one `DrawingTool` in `core/tools/`. `StationaryTools` owns the stick catalogs (`PencilTools`, `GlitterTools`, …) and the live paint engines; `CategoryModel.brushType` picks a category's engine.
- **Live composition root:** `lib/main.dart` — `MultiProvider` wires `CatalogRepository`, `SettingsRepository`, `DrawingViewModel`, `GalleryViewModel`, `GenreViewModel`, `SettingViewModel`.
- Screen imports: its `state/`, own `widgets/`, `core/ui/`, `lib/types/`. Never `data/local` impls or repository impls from screens.
- `data/` never imports `state/`, `app/`, or Flutter UI libraries.
- `core/` never imports `app/` or `state/`. `core/tools` may import `core/engine`; engine never imports a concrete tool.

**When you add, move, rename, or delete any file under `lib/`, update this section and bump Last updated (see §3.6).**

### 3.2 `lib/` annotated files

Presentation routes and widgets: `lib/app/`. Domain types: `lib/types/`. No `lib/features/` in this repo.

#### `lib/` root

- `main.dart` — App entry: Floor DB + v2 migration, device id, catalog seed, AppSound preload, MultiProvider (Setting, Genre, Drawing, Gallery), CupertinoApp with SoundRouteObserver → SplashScreen.

#### `lib/app/drawing/`

- `app/drawing/metrics/tools.panel.metrics.dart` — Fixed metrics for drawing tools panel column sizing.
- `app/drawing/screen/complete.screen.dart` — Post-drawing completion UI: polaroid preview, keep/let go, save bubble.
- `app/drawing/screen/drawing.screen.dart` — Main landscape coloring session; binds DrawingViewModel to canvas/tools rails.
- `app/drawing/screen/erase.confirm.screen.dart` — Clear-all confirmation sheet; YES clears layers via ViewModel.
- `app/drawing/widgets/actions/clip.mode.button.dart` — Toggles region clip mode affordance on canvas toolbar.
- `app/drawing/widgets/actions/complete.check.button.dart` — Navigates to CompleteScreen when artwork done.
- `app/drawing/widgets/actions/drawing.canvas.actions.dart` — Undo/redo/erase action cluster for canvas column.
- `app/drawing/widgets/canva/canvas.pinch.dart` — Pinch/zoom/pan gesture math; updates CanvasViewTransform.
- `app/drawing/widgets/canva/burst.overlay.dart` — Screen-space burst layer over the canvas; own ticker only while particles live; `spawn(point)` on finger lift.
- `app/drawing/widgets/canva/workspace.canvas.dart` — Pointer input → ViewModel strokes; `shimmerTicker` (20 fps) while committed or active glitter (committed flag cached on stroke-list changes); hosts WorkspacePainter + BurstOverlay.
- `app/drawing/widgets/canva/workspace.painter.dart` — CustomPainter: regions, layers, glitter shimmer (`shimmerSeconds`).
- `app/drawing/widgets/complete/complete.action.bar.dart` — Top actions on completion screen.
- `app/drawing/widgets/complete/complete.keep.let.go.bar.dart` — Keep vs Let go pill bar.
- `app/drawing/widgets/complete/complete.polaroid.card.dart` — Polaroid frame with snapshot preview.
- `app/drawing/widgets/complete/complete.saved.bubble.dart` — Saved confirmation bubble UI.
- `app/drawing/widgets/complete/complete.scene.backdrop.dart` — Completion screen decorative backdrop.
- `app/drawing/widgets/controller/controller.tools.dart` — Left column density slider and controller tools.
- `app/drawing/widgets/tools/category.rail.dart` — Stationary category picker rail (pencil/marker/etc.).
- `app/drawing/widgets/tools/drawing.tools.dart` — Right tools column: colors, sticks, category integration.
- `app/drawing/widgets/tools/tool.grid.dart` — ToolGrid: 2-column grid for square items (color balls, letters); tiled categories use RoundedButton.
- `app/drawing/widgets/tools/size.slider.display.dart` — SizeSliderDisplay: vertical brush-size slider; drag handling plus the size bubble shown in an `OverlayPortal` beside the handle while dragging.
- `app/drawing/widgets/tools/size.slider.painter.dart` — SizeSliderPainter: lavender track, purple taper, handle bar.
- `app/drawing/widgets/tools/size.bubble.painter.dart` — SizeBubblePainter: speech bubble with a dot showing the live brush size in the brush colour.

#### `lib/app/gallery/`

- `app/gallery/metrics/gallery.scroller.metrics.dart` — GalleryScrollerMetrics: section widths, landing offsets, grid padding and top-bar height for the gallery scroller; widths measured once per build.
- `app/gallery/screen/gallery.screen.dart` — Column of [back-button row, horizontal artwork scroller]; select artwork → DrawingViewModel.selectArtwork. Backdrop colour and back-button icon both follow one `GallerySectionSpot` read per build.
- `app/gallery/widgets/gallery.back.button.dart` — GalleryBackButton: leaves the gallery; the button is the genre's own icon (`assets/gallery/back/<slug>.png`, falling back to the genre picture) with the arrow on it, cross-fading into the next genre's. Arrow flips for RTL.
- `app/gallery/widgets/gallery.box.item.dart` — Single artwork tile in gallery grid.
- `app/gallery/widgets/gallery.grid.dart` — Grid of GalleryBoxItem for current section.
- `app/gallery/widgets/gallery.section.background.dart` — GallerySectionBackground: reads the scroller into a `GallerySectionSpot` (`spotAt`) and lerps the backdrop colour from it (`colorFor`); owns the per-genre `sectionColors`.

#### `lib/app/genre/`

- `app/genre/screen/genre.screen.dart` — Hub after splash; carousel, live bg from settings, parent gate → settings.
- `app/genre/widget/genre.carousel.dart` — Horizontal genre picker; pushes GalleryScreen.
- `app/genre/widget/genre.circle.item.dart` — One genre circle in carousel.
- `app/genre/widget/genre.live.background.dart` — Animated parallax background when liveBackgroundOn.
- `app/genre/widget/genre.title.dart` — Arched genre title typography widget.

#### `lib/app/parent_gate/`

- `app/parent_gate/screen/ask.grown.up.screen.dart` — Parent math challenge full screen.
- `app/parent_gate/utils/grown.up.math.challenge.dart` — Random equation generation and validation.
- `app/parent_gate/utils/parent.gate.dart` — showDialog wrapper routing to AskGrownUpScreen.
- `app/parent_gate/widgets/grown.up.equation.card.dart` — Equation display and answer chips UI.

#### `lib/app/setting/`

- `app/setting/model/interest.option.dart` — Little Artist interest catalog entry model.
- `app/setting/model/language.entry.dart` — Language flag catalog for LanguagePanel.
- `app/setting/model/setting.section.x.dart` — SettingSection labels, icons, colors extension.
- `app/setting/model/setting_section.dart` — SettingSection enum for nav sections.
- `app/setting/panels/about_panel.dart` — About app card + version via package_info_plus.
- `app/setting/panels/help_panel.dart` — Help placeholder copy.
- `app/setting/panels/language_panel.dart` — Language flag grid; scrollable: false scaffold body.
- `app/setting/panels/little_artist_panel.dart` — Hub rows → gender/age/interests sub-screens.
- `app/setting/panels/music_panel.dart` — Music toggle, volume, track picker rows.
- `app/setting/panels/sounds_voice_panel.dart` — Voice/SFX/vibration toggles.
- `app/setting/panels/subscription_panel.dart` — Subscription ticket UI + paywall placeholder.
- `app/setting/screen/little.artist.age.screen.dart` — Age range picker for Little Artist.
- `app/setting/screen/little.artist.gender.screen.dart` — Gender/siblings picker.
- `app/setting/screen/little.artist.interests.screen.dart` — Multi-select interests grid.
- `app/setting/screen/setting.screen.dart` — SettingDialog modal: glass shell, nav, SizedBox.expand panels.
- `app/setting/widgets/interest.tile.dart` — Selectable interest tile with animation.
- `app/setting/widgets/little.artist.hub.row.dart` — Tappable settings row for Little Artist hub.
- `app/setting/widgets/music.volume.slider.dart` — Styled volume slider for Music panel.
- `app/setting/widgets/paw_print_icon.dart` — Paw vector icon for glass shell decoration.
- `app/setting/widgets/setting.card.dart` — Frosted card container for settings rows.
- `app/setting/widgets/setting.colors.dart` — Setting-specific color tokens.
- `app/setting/widgets/setting.disabled.dart` — Wraps disabled panel sections opacity.
- `app/setting/widgets/setting.nav.dart` — Left inset nav list in settings dialog.
- `app/setting/widgets/setting.panel.scaffold.dart` — Fixed title+close header; scrollable/flex body.
- `app/setting/widgets/setting_glass_shell.dart` — Frosted notebook chrome; paws + puppy; no global close.
- `app/setting/widgets/setting_nav_item.dart` — Single nav row in SettingNav.
- `app/setting/widgets/setting_toggle_row.dart` — Icon + title + Cupertino switch in SettingCard.

#### `lib/app/splash/`

- `app/splash/splash.screen.dart` — Branded splash: puppy mascot, progress bar, listens to SplashViewModel; navigates to GenreScreen when ready.

#### `lib/core/audio/`

- `core/audio/ambience.player.dart` — AmbiencePlayer: a genre's short clips at random gaps, no clip twice in a row; one cancellable `Timer`.
- `core/audio/app.sound.dart` — AppSound: the one facade screens and ViewModels call; owns the players, the preference flags and the app-lifecycle observer.
- `core/audio/music.player.dart` — MusicPlayer: looping background track decoded in memory (gapless), with duck/unduck under voice and pause/resume.
- `core/audio/sfx.player.dart` — SfxPlayer: short clips loaded once; one-shots plus the single stroke loop; a missing file is remembered and skipped.
- `core/audio/sound.assets.dart` — SoundAssets: every audio path; the one place to swap a sound.
- `core/audio/sound.route.observer.dart` — SoundRouteObserver: the going-in / coming-back sounds on `PageRoute` push/pop, which also catches the iOS edge-swipe.
- `core/audio/touch.haptics.dart` — TouchHaptics: tap and select buzz; stroke ticks throttled by distance and time.
- `core/audio/voice.clips.dart` — VoiceClips: plays a line's recording, bundled or downloaded; `fileNameFor` is the slug rule shared with the renderer and the admin dashboard.
- `core/audio/voice.lines.dart` — VoiceLines: optional `assets/voice/<lang>.json` overrides; falls back to the English text on the model.
- `core/audio/voice.player.dart` — VoicePlayer: flutter_tts, the fallback when a line has no clip; locale resolution with English fallback, prefers a female voice.

#### `lib/core/engine/`

- `core/engine/burst.engine.dart` — Finger-lift particle burst from the lift point, screen space, immutable particles; ephemeral not in undo.
- `core/engine/burst.shapes.dart` — BurstShape enum + unit paths (star, flower, heart, butterfly, sparkle).
- `core/engine/canvas.engine.dart` — CanvasViewTransform zoom/pan/fit math.
- `core/engine/dab.buffer.dart` — Ring buffer of dab stamps for rendering.
- `core/engine/dab.tip.dart` — Single dab stamp geometry; `rotationJitter` (spray turns freely).
- `core/engine/layer.manager.dart` — Paints layers; bakes `_paintImage` + `_glitterMask` (where glitter is still visible); shimmer over committed + active glitter via `DrawingTool.paintShimmer`. Tools with `paintsOverOutlines` (stickers) are not baked; they draw above the outlines every frame. `fillsRegion` tools (bucket) mask their whole region.
- `core/engine/region.engine.dart` — Region hit-test, lazy clip paths via `clipPathFor()`, first-touch region pick; `background` region = page minus every region (built lazily), picked when no part is near. Front-to-back iteration for hit-testing with raw paths.
- `core/engine/stroke.dabber.dart` — Converts pointer samples to dab sequence; `isEmpty` when nothing to paint; `texture` and `lastPoint` for image tools.
- `core/engine/stroke.renderer.dart` — Paints dab buffers and strokes to canvas.

#### `lib/core/storage/`

- `core/storage/database.storage.dart` — Placeholder/reserved; empty file.
- `core/storage/local.storage.dart` — SharedPreferences wrapper for settings keys.

#### `lib/core/tools/`

- `core/tools/drawing.tool.dart` — Abstract DrawingTool paint engine interface; shared `stampDabs` atlas helper; optional `paintShimmer` overlay hook; `fillsRegion` / `paintsOverOutlines` flags.
- `core/tools/brush.drawing.tool.dart` — BrushTool: opaque paint with bristle streaks along the stroke.
- `core/tools/bucket.drawing.tool.dart` — BucketTool: one tap fills the tapped region or the background; multi-color balls fill with a gradient.
- `core/tools/crayon.drawing.tool.dart` — CrayonTool: waxy band, ragged edges, smooth inside.
- `core/tools/glitter.drawing.tool.dart` — GlitterTool: opaque band + page-fixed sparkle flecks (srcATop); `paintShimmer` fades 3 glint sets.
- `core/tools/glitter.textures.dart` — Procedural tip, sparkle tile and glint tiles, built once with `toImageSync`.
- `core/tools/eraser.drawing.tool.dart` — EraserTool: crisp round tip (marker tip) that paints paper white, so erasing is an ordinary stroke (clips, undo, glitter mask cut all apply). Its `eraser` category is pinned below the category rail.
- `core/tools/marker.drawing.tool.dart` — MarkerTool: crisp, even translucent stroke (opaque dabs in a 72% layer, thin edge fade), so a stroke never darkens itself.
- `core/tools/pattern.drawing.tool.dart` — PatternTool: opaque band filled with a page-fixed pattern tile (srcIn).
- `core/tools/marker.textures.dart` — Round solid tips; `softEdge` sets how much of the radius fades (crisp for marker, feathered for watercolor).
- `core/tools/pencil.drawing.tool.dart` — PencilTool paint engine (primary).
- `core/tools/pencils.textures.dart` — Pencil tip textures and lanes.
- `core/tools/spray.drawing.tool.dart` — SprayTool: spatter of mixed-size dots, densest along the path.
- `core/tools/sticker.drawing.tool.dart` — StickerTool: places the stroke's image at the finger, drawn above outlines; size follows the brush size.
- `core/tools/texture.library.dart` — TextureLibrary: decodes pattern tiles and sticker images once; `load` before painting.
- `core/tools/watercolor.drawing.tool.dart` — WatercolorTool: light wash (~37% middle), feathered edge with a darker wet-edge band, fine mottled grain that never punches white holes; normal blend.
- `core/tools/texture.canvas.dart` — TextureCanvas: renders a procedural texture to an image.
- `core/tools/stationary.tools.dart` — StationaryTools: catalogs per category plus the live paint engines (created on first use from a `BrushType` map) and the `TextureLibrary`; `toolFor(BrushType)`, `toolForCategory(name)`, `preload(texture)`.
- `core/tools/stationary/category.tool.stationary.dart` — CategoryTools: rail categories (image, colors, brushType, grid/tiled); `getCategory(name)`.
- `core/tools/stationary/brush.tool.dart` — BrushTools paint brush catalog.
- `core/tools/stationary/color.balls.tool.dart` — ColorBallTools color ball catalog (grid).
- `core/tools/stationary/crayon.tool.dart` — CrayonTools crayon catalog.
- `core/tools/stationary/glitter.tool.dart` — GlitterTools glitter tube catalog.
- `core/tools/stationary/letters.tool.dart` — LetterTools A–Z catalog (tiled grid).
- `core/tools/stationary/marker.tool.dart` — MarkerTools marker catalog.
- `core/tools/stationary/pencil.tool.dart` — PencilTools color pencil catalog.
- `core/tools/stationary/spray.tool.dart` — SprayTools spray can catalog.
- `core/tools/stationary/tape.tool.dart` — TapeTools washi tape catalog.
- `core/tools/stationary/watercolor.tool.dart` — WatercolorTools watercolor tube catalog.

#### `lib/core/ui/`

- `core/ui/theme/app.colors.dart` — App-wide color palette tokens.
- `core/ui/theme/app.theme.dart` — CupertinoThemeData with Nunito defaults.
- `core/ui/theme/app.typography.dart` — boldStyle, semiBoldStyle, numericStyle tokens.
- `core/ui/button/circle.button.dart` — Round filled tappable icon/digit button; built on PressButton.
- `core/ui/button/pill.button.dart` — PillButton: the shared rounded text button ("CONTINUE", "YES"); built on PressButton.
- `core/ui/button/press.button.dart` — PressButton: shared press sound, haptic and hold timing; takes a `child` or `builder(context, pressed)`.
- `core/ui/button/press.sound.dart` — PressSound: `enter` for anything forward, `exit` for back / close / cancel.
- `core/ui/button/rounded.button.dart` — Rounded image tile button; built on PressButton.

#### `lib/data/`

- `data/local/artwork/artwork.catalog.seeder.dart` — Seeds Floor DB from JSON seeds per device; backfills a missing thumbnail or `voice` on existing rows.
- `data/local/artwork/artwork.path.parser.dart` — Parses SVG/path strings into regions.
- `data/local/artwork/artwork.thumbnail.baker.dart` — Renders artwork thumbnails for gallery.
- `data/local/artwork/json.artwork.loader.dart` — Loads coloring JSON into ColoringArtwork; regions keep raw paths (clip paths are computed lazily by RegionEngine).
- `data/local/artwork/strokes.json.codec.dart` — Serialize/deserialize strokes for persistence.
- `data/local/device.id.store.dart` — Stable per-install device id.
- `data/local/floor/app.database.dart` — Floor @Database definition; v2 added the artwork `voice` column.
- `data/local/floor/app.database.g.dart` — Floor codegen — do not hand-edit.
- `data/local/floor/artwork.dao.dart` — Artwork Floor DAO queries.
- `data/local/floor/artwork.entity.dart` — Artwork table entity; `voice` = line read when it opens.
- `data/repositories/artwork/catalog.repository.dart` — CatalogRepository interface.
- `data/repositories/artwork/catalog.repository.impl.dart` — Floor-backed catalog read/write.
- `data/repositories/gallery/gallery.repository.dart` — Gallery section data (stub/light).
- `data/repositories/genre/artwork/artwork.repository.dart` — Genre artwork placeholder.
- `data/repositories/genre/genre.repository.dart` — Genre list repository; holds each genre's `voice` line and `ambience` clips.
- `data/repositories/settings/settings.repository.dart` — SettingsRepository interface.
- `data/repositories/settings/settings.repository.impl.dart` — Settings persisted via LocalStorage.
- `data/seed/artwork.seed.catalog.dart` — List of bundled artwork seed entries.
- `data/seed/artwork.seed.entry.dart` — One seed manifest entry; optional `voice` line.
- `data/seed/school/school.bag.seed.dart` — School bag seed asset refs.
- `data/seed/school/school.eraser.seed.dart` — Eraser seed refs.
- `data/seed/school/school.pencil.seed.dart` — Pencil seed refs.

#### `lib/state/`

- `state/drawing/drawing.view-model.dart` — Drawing session: tool, layers, regions, catalog load.
- `state/gallery/gallery.view-model.dart` — Gallery section selection and navigation helpers.
- `state/genre/genre.view-model.dart` — Genre carousel state.
- `state/setting/setting.view-model.dart` — Settings prefs UI state; loads via SettingsRepository.
- `state/splash/splash.view-model.dart` — Splash loading pipeline: sync, seed, bake thumbnails, connectivity check; exposes progress/status for UI.

#### `lib/types/`

- `types/brush.config.dart` — BrushConfig snapshot on strokes; `texture` = pattern tile or sticker asset.
- `types/brush.type.dart` — BrushType enum.
- `types/category.model.dart` — CategoryModel for tool categories; `brushType` engine, `grid`/`tiled` layout, `voice` line, `drawSound` + `loopSound`.
- `types/coloring.artwork.dart` — Loaded artwork: regions, paths, metadata.
- `types/drawing.region.dart` — Closed paintable region model; raw path for hit-testing, lazy `clipPath` for paint clipping (computed by RegionEngine on first access).
- `types/drawing.stroke.dart` — Stroke points, color, regionId, brush.
- `types/gallery/gallery.section.spot.dart` — GallerySectionSpot: which genre section the gallery scroller sits on, and its blend into the next.
- `types/gellery/gallery.model.dart` — Gallery section model (note folder spelling).
- `types/genre/genre.model.dart` — Genre carousel item model; `voice` line and `ambience` clip pool.
- `types/paint.color.dart` — Paint colors as a list: one = solid, more = blend along the stroke (`colorAt`).
- `types/tools/stationary.model.dart` — Stick model for all catalogs; `colors` list, `color` = first; optional `texture`; `spokenName` = `voice` or the name read aloud.

#### `lib/utils/`

- `utils/responsive.dart` — context.rs() responsive scaling extension.


### 3.2b `test/` and `tool/` (not shipped)

- `test/press_button_test.dart` — PressButton taps fire the callback and survive having no `AppSound` above them.
- `test/voice_clips_test.dart` — Pins `VoiceClips.fileNameFor`, the filename contract shared with the renderer and the admin dashboard.
- `tool/voice_lines_export_test.dart` — Writes every line the app can speak to `tool/voice_lines.json`. Run by path (`flutter test tool/voice_lines_export_test.dart`); it is a test only because the catalogs import `dart:ui`.
- `tool/voice_lines.json` — The exported list: text, the clip filename it must be saved as, and which keys use it. The clips themselves are made outside the repo and dropped into `assets/voice/en/`.

### 3.3 `assets/` (folders)

- `assets/fonts/` — Nunito variable font registered in `pubspec.yaml`.
- `assets/brushes/` — Brush category icons (pencil, glitter, paintbrush).
- `assets/gallery/` — Gallery section hero images.
- `assets/genre/live_background/` — Parallax layers for animated genre hub background.
- `assets/stationary/<category>/` — Item images used by catalogs: pencil, marker, glitter, brush, crayon, spray, watercolor, color-balls, tape, letters (PNG used; SVG kept as source). `assets/stationary/tape/patterns/` holds the seamless 512×512 pattern tiles.
- `assets/sounds/ui/` — Press pair (forward / leaving), tool select, genre bell, burst.
- `assets/sounds/draw/` — One stroke sound per tool category (`CategoryModel.drawSound`).
- `assets/sounds/ambience/` — Short genre background clips, shared between genres.
- `assets/sounds/music/` — Background tracks by the ids in `MusicPanel.tracks`.
- `assets/voice/` — Optional `<lang>.json` spoken-line overrides; English needs none.
- `assets/voice/en/` — The spoken lines themselves, one MP3 per line, named by `VoiceClips.fileNameFor`.
- `assets/png/` — Shared PNGs (e.g. settings puppy).
- `assets/svgs/` — SVG assets (paw, category backgrounds).


### 3.4 Project docs and Cursor rules

**`docs/`**

- `Admin-Dashboard.md` — Remote catalog: the Supabase schema, the clip filename contract, dashboard screens and the daily sync.
- `Architecture.md` — This file; **§3 is the live codebase map**.
- `Design.md` — Visual design notes.
- `Memory.md` — Product decisions; §3 points here for paths (not a duplicate tree).
- `PRD.md`, `TRD.md` — Product and technical requirements.
- `Roadmap-Stages.md` — Delivery stages.
- `Rules.md` — Human + AI discipline; tree read/update obligations.
- `Sound-Assets.md` — Audio file manifest: what ships, what is still to author, voice packs.
- `UI-UX.md` — UX flows and patterns.

**`.cursor/rules/`** (Cursor agents — follow alongside `Rules.md`)

- `architecture.mdc` — Folder layout and import boundaries.
- `coding-standards.mdc` — One unit per file, SOLID, naming.
- `data-layer.mdc` — Data layer constraints.
- `drawing-engine.mdc` — Engine vs UI separation.
- `reuse-first.mdc` — Search before creating widgets.
- `simple-code.mdc` — No clever abstractions in `core/`.
- `typography.mdc` — Nunito + `AppTypography` tokens.
- `ui-screens.mdc` — Screen/widget conventions.
- `viewmodel.mdc` — ViewModel patterns.
- `doc-tree.mdc` — Keep Architecture §3 in sync when `lib/` changes.

### 3.5 Reuse quick index

Before creating a new class, search §3 and this table:

| Need | Use |
| --- | --- |
| Round icon / digit button | `core/ui/button/circle.button.dart` |
| Rounded image tile | `core/ui/button/rounded.button.dart` |
| A rounded text button | `core/ui/button/pill.button.dart` |
| A new kind of button (press sound, haptic, hold) | `core/ui/button/press.button.dart` |
| Any sound, voice line or vibration | `core/audio/app.sound.dart` |
| An audio file path | `core/audio/sound.assets.dart` |
| Settings panel chrome (title, close, scroll) | `app/setting/widgets/setting.panel.scaffold.dart` |
| Settings frosted row card | `app/setting/widgets/setting.card.dart` |
| Toggle row in settings | `app/setting/widgets/setting_toggle_row.dart` |
| Typography | `core/ui/theme/app.typography.dart` |
| New paint engine | `core/tools/drawing.tool.dart` + copy existing `*.drawing.tool.dart` |
| Responsive sizing | `utils/responsive.dart` (`context.rs`) |

### 3.6 Tree maintenance

1. Any task that adds, moves, renames, or deletes files under `lib/` must update §3.2 in the same change set.
2. Bump **Last updated** at the top of §3.
3. For new shared widgets used by 2+ features, list them in §3.5 if they are primary reuse targets.
4. Do not hand-edit `app.database.g.dart`; note only in the tree.

### 3.7 MVVM mapping (live)

```mermaid
flowchart TD
    Main["main.dart MultiProvider"] --> AppWidget
    Main --> VMs[Setting Genre Drawing Gallery VMs]
    Main --> Sound["AppSound core/audio"]
    AppWidget --> RouteObs["SoundRouteObserver"] --> Sound
    VMs --> Sound
    CoreUi --> Sound
    Sound --> Players["Sfx Music Ambience Voice Haptics"]
    AppWidget --> AppRoutes["lib/app screens"]
    AppRoutes -->|"Provider select/read"| VMs
    DrawingVM["DrawingViewModel"] --> CatalogRepo["CatalogRepository"]
    SettingVM["SettingViewModel"] --> SettingsRepo["SettingsRepository"]
    DrawingVM --> Engine["RegionEngine LayerManager"]
    DrawingVM --> Tools["StationaryTools Pencil Marker Glitter"]
    Tools --> Engine
    CatalogRepo --> Floor["data/local/floor"]
    SettingsRepo --> Prefs["core/storage LocalStorage"]
    AppRoutes --> CoreUi["core/ui"]
    DrawingScreen --> Workspace["workspace.canvas painter"]
    Workspace --> Engine
```

- `DrawingViewModel` owns session state, `CatalogRepository`, engines, and active `DrawingTool`.
- Sound: every screen, ViewModel and `PressButton` calls `AppSound`; `SettingViewModel` pushes the preferences into it. `core/audio` never reads `state/`.
- Voice: `AppSound` asks `VoiceClips` for a recording first and falls back to `VoicePlayer` (device TTS). Clips are rendered outside the app — see [`docs/Sound-Assets.md`](Sound-Assets.md).
- Settings: `SettingViewModel` → `SettingsRepository` → `LocalStorage` (prefs); UI in `app/setting/`.
- Gallery selects artwork via `GalleryViewModel` + `DrawingViewModel.selectArtwork`.

## 4. Core domain objects
- **DrawingDocument:** stable ID, schema version, artwork ID, logical canvas dimensions, ordered layers and metadata.
- **DrawingLayer:** ID, name, type, visibility, opacity, blend mode, order and content.
- **DrawingRegion:** stable ID, artwork ID, closed path/mask, bounds, z-order, paintable flag and optional semantic name.
- **DrawingStroke:** ID, layer ID, brush snapshot, color, points and optional region ID.
- **BrushConfig:** type, color, size, opacity, spacing, hardness/texture parameters and dynamics.

Point samples may include position, timestamp, pressure, tilt and orientation when available.

## 5. Coordinate spaces
Use explicit screen, canvas and artwork coordinate spaces. Convert screen input to canvas coordinates using the inverse canvas transform. Store strokes in canvas coordinates. Store region paths in artwork coordinates and transform them consistently. Never persist raw screen coordinates.

## 6. Rendering pipeline
1. Receive pointer/stylus samples.
2. Convert to canvas coordinates.
3. Filter noisy samples while preserving corners and timing.
4. Construct a path or brush-dab sequence.
5. Render to the active paint layer.
6. Apply the selected region clip when region mode is active.
7. Composite paint layers.
8. Draw artwork outlines/foreground details above paint.
9. Present the frame.

Region clipping must use the actual closed path or mask, not a rectangular bounding box.

## 7. Layers and artwork
Typical back-to-front stack:
1. Background.
2. Paint layers.
3. Stickers/objects.
4. Artwork outline/foreground details.

Each independently paintable artwork part must be a closed vector path or an equivalent mask with a stable ID. Flattened PNG/JPG alone is insufficient for precise region clipping unless accompanied by separately authored masks.

## 8. State and history
A completed stroke is one undo operation; do not create history entries for every pointer move. Erase, fill, sticker and layer changes are also discrete operations. Define history memory limits and compaction before large sessions.

## 9. Persistence and offline behavior
Persist editable stroke data and document metadata locally. Version the schema, use atomic writes, cache artwork locally, and autosave at safe transaction boundaries. Core drawing must work without network access.

## 10. Export
Render at requested pixel dimensions, independently of screen resolution. Support transparent or solid backgrounds. Composite all visible layers in correct order.

## 11. Framework boundary
Flutter prototype: Flutter Canvas/CustomPainter and platform capabilities. React Native prototype: Skia. Share domain behavior, artwork and acceptance tests; do not force identical internal implementations.

## 12. Performance and observability
Measure input-to-visible latency, frame-time distribution, missed frames, active point count, memory, CPU/GPU where available, export duration, thermal behavior and stability.
Targets (not yet measured): at least 60 FPS on agreed baseline devices, 120 FPS where supported, and an aim of under 20 ms input-to-visible latency.

## 13. Decisions to validate
Vector clips vs raster masks vs hybrid; immediate vs cached rendering; persistence format; pressure/tilt APIs; artwork complexity limits. Decide using profiling and prototype evidence.
