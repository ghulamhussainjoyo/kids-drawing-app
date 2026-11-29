import 'dart:async';
import 'dart:collection';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../core/audio/app.sound.dart';
import '../../core/engine/layer.manager.dart';
import '../../core/engine/region.engine.dart';
import '../../core/engine/stroke.dabber.dart';
import '../../core/tools/drawing.tool.dart';
import '../../core/tools/eraser.drawing.tool.dart';
import '../../core/tools/stationary.tools.dart';
import '../../core/tools/stationary/category.tool.stationary.dart';
import '../../data/local/artwork/artwork.thumbnail.baker.dart';
import '../../data/local/floor/artwork.entity.dart';
import '../../data/repositories/artwork/catalog.repository.dart';
import '../../types/brush.config.dart';
import '../../types/brush.type.dart';
import '../../types/category.model.dart';
import '../../types/drawing.stroke.dart';
import '../../types/paint.color.dart';
import '../../types/tools/stationary.model.dart';

/// Drawing session state: active brush, committed strokes and history.
class DrawingViewModel extends ChangeNotifier {
  final CatalogRepository catalogRepository;
  late ArtworkThumbnailBaker thumbnailBaker;
  final StationaryTools stationaryTools = StationaryTools();

  final AppSound sound;

  DrawingViewModel({required this.catalogRepository, required this.sound}) {
    thumbnailBaker = ArtworkThumbnailBaker();
  }

  String? selectedArtworkId;
  ArtworkEntity? openRow;
  StationaryModel? selectedTool;
  LayerManager? layerManager;
  RegionEngine? regionEngine;
  String selectedCategory = 'pencil';

  /// Category whose tools the panel lists. Stays put while erasing, so the
  /// eraser keeps the previous tools on screen.
  String toolsCategory = 'pencil';

  /// Slider position (0–1) remembered per category, so every tool keeps its
  /// own size.
  final Map<String, double> _densityByCategory = {};

  static const double defaultDensity = 0.45;
  static const double minBrushSize = 20;
  static const double maxBrushSize = 80;
  static const double minSampleDistance = 1.5;

  final List<DrawingStroke> strokesList = [];
  final List<DrawingStroke> redoStack = [];
  final ValueNotifier<int> activeStrokeTicks = ValueNotifier<int>(0);
  final ValueNotifier<bool> isDrawing = ValueNotifier<bool>(false);

  final paintColor = PaintColor.solid(id: 'red', color: Color(0xFFF44336));

  late BrushConfig brushConfig = BrushConfig(
    size: _sizeFor(defaultDensity),
    type: BrushType.pencil,
    paintColor: paintColor,
  );

  DrawingStroke? active;
  StrokeDabber? activeDabberField;
  int revisionValue = 0;
  int nextStrokeId = 1;
  bool completedStroke = false;
  bool hasOpenedArtwork = false;
  bool clipToRegions = true;
  Timer? _saveTimer;

  int get revision => revisionValue;
  BrushConfig get brush => brushConfig;
  DrawingTool get tool => stationaryTools.toolForCategory(selectedCategory);

  DrawingTool Function(BrushType type) get toolFor => stationaryTools.toolFor;
  bool get canRedo => redoStack.isNotEmpty;
  DrawingStroke? get activeStroke => active;
  bool get canUndo => strokesList.isNotEmpty;
  bool get hasCompletedStroke => completedStroke;
  StrokeDabber? get activeDabber => activeDabberField;
  List<DrawingStroke> get strokes => UnmodifiableListView(strokesList);
  CategoryModel get category => stationaryTools.getCategory(selectedCategory);
  CategoryModel get toolsCategoryModel {
    return stationaryTools.getCategory(toolsCategory);
  }

  bool get isErasing => selectedCategory == CategoryTools.eraserName;
  double get density => _densityByCategory[selectedCategory] ?? defaultDensity;

  /// Dot colour in the size bubble: white paper for the eraser.
  Color get sliderPreviewColor {
    if (isErasing) return EraserTool.paper;
    return brush.paintColor.color;
  }

  String get categoryImage {
    return stationaryTools.getCategoryImage(selectedCategory);
  }

  Future<void> selectArtwork(String artworkKey) async {
    selectedArtworkId = artworkKey;
    await openSelectedArtwork();
    notifyListeners();
  }

  Future<void> openSelectedArtwork() async {
    final artworkKey = selectedArtworkId;
    if (artworkKey == null) {
      return;
    }
    cancelStroke();
    _saveTimer?.cancel();
    if (hasOpenedArtwork) {
      strokesList.clear();
      redoStack.clear();
      revisionValue++;
      completedStroke = false;
      layerManager?.dispose();
    }

    final row = await catalogRepository.getByKey(artworkKey);
    if (row == null) {
      throw StateError('Artwork not found: $artworkKey');
    }
    openRow = row;
    final page = catalogRepository.loadTemplate(row);
    final restored = catalogRepository.loadStrokes(row);
    regionEngine = RegionEngine(page);
    layerManager = LayerManager(regionEngine: regionEngine!);
    await _preloadTextures(restored);
    strokesList.addAll(restored);
    nextStrokeId = _nextIdAfter(restored);
    clipToRegions = true;
    revisionValue++;
    hasOpenedArtwork = true;
  }

  /// The category whose voice line and stroke sound are in play.
  CategoryModel get activeCategory {
    return stationaryTools.getCategory(selectedCategory);
  }

  /// Loads the tool's image first, so its first stroke can paint it.
  Future<void> selectTool(StationaryModel tool) async {
    if (isErasing) selectCategory(toolsCategory);
    await stationaryTools.preload(tool.texture);
    selectedTool = tool;
    brushConfig = brushConfig.copyWith(
      paintColor: PaintColor(id: tool.id, colors: tool.colors),
      texture: tool.texture,
    );
    sound.toolSelected(activeCategory, tool);
    notifyListeners();
  }

  void selectCategory(String name) {
    if (name == selectedCategory) return;
    selectedCategory = name;
    brushConfig = brushConfig.copyWith(type: tool.type);
    setBrushSize(_sizeFor(density));
    if (!isErasing) _showToolsOf(name);
    sound.categorySelected(activeCategory);
    notifyListeners();
  }

  void _showToolsOf(String name) {
    final previous = stationaryTools.getToolsByCategory(toolsCategory);
    final next = stationaryTools.getToolsByCategory(name);
    toolsCategory = name;
    if (!_sameToolIds(previous, next)) {
      selectedTool = null;
    }
  }

  void setDensity(double value) {
    _densityByCategory[selectedCategory] = value;
    setBrushSize(_sizeFor(value));
  }

  static double _sizeFor(double density) {
    return minBrushSize + density * (maxBrushSize - minBrushSize);
  }

  void selectColor(PaintColor paintColor) {
    if (paintColor.id == brushConfig.paintColor.id) return;
    brushConfig = brushConfig.copyWith(paintColor: paintColor);
    notifyListeners();
  }

  void setBrushSize(double size) {
    if (size == brushConfig.size) return;
    brushConfig = brushConfig.copyWith(size: size);
  }

  void toggleClipToRegions() {
    clipToRegions = !clipToRegions;
    notifyListeners();
  }

  bool beginStroke(Offset point, {double pickRadius = 0}) {
    final engine = regionEngine;
    if (engine == null) {
      return false;
    }
    active = null;
    activeDabberField = null;

    final regionId = _regionIdFor(engine, point, pickRadius);
    if (regionId == null) {
      return false;
    }

    final stroke = DrawingStroke(
      id: nextStrokeId,
      regionId: regionId,
      brush: brushConfig.copyWith(type: tool.type),
      seed: nextStrokeId,
      points: [point],
    );
    active = stroke;
    activeDabberField = tool.createDabber(stroke)
      ..addPoint(point)
      ..updateTail();
    nextStrokeId++;
    activeStrokeTicks.value++;
    isDrawing.value = true;
    sound.strokeBegan(activeCategory, point);
    return true;
  }

  /// Region a stroke starting at [point] paints in, or null when it cannot
  /// start there.
  String? _regionIdFor(RegionEngine engine, Offset point, double pickRadius) {
    if (_picksRegion()) {
      return engine.regionAt(point, pickRadius: pickRadius)?.id;
    }
    if (!_isOnPage(engine, point)) return null;
    return DrawingStroke.freeRegionId;
  }

  /// Whether the current tool paints inside one region: the bucket always,
  /// stickers never, every other tool when clip mode is on.
  bool _picksRegion() {
    if (tool.paintsOverOutlines) return false;
    if (tool.fillsRegion) return true;
    return clipToRegions;
  }

  bool _isOnPage(RegionEngine engine, Offset point) {
    final size = engine.artwork.size;
    return Rect.fromLTWH(0, 0, size, size).contains(point);
  }

  /// Pattern tiles and stickers used by [strokes], so they bake correctly.
  Future<void> _preloadTextures(List<DrawingStroke> strokes) async {
    for (final stroke in strokes) {
      await stationaryTools.preload(stroke.brush.texture);
    }
  }

  void extendStroke(Offset point) {
    final current = active;
    if (current == null) return;
    if ((point - current.points.last).distance >= minSampleDistance) {
      current.points.add(point);
      activeDabberField?.addPoint(point);
    }
    activeDabberField?.updateTail(point);
    activeStrokeTicks.value++;
  }

  DrawingStroke? endStroke() {
    final current = active;
    if (current == null) return null;
    active = null;
    isDrawing.value = false;
    activeDabberField?.finish();
    strokesList.add(current);
    redoStack.clear();
    revisionValue++;
    completedStroke = true;
    activeStrokeTicks.value++;
    sound.strokeEnded(committed: true);
    notifyListeners();
    _scheduleSave();
    return current;
  }

  void cancelStroke() {
    if (active == null) return;
    active = null;
    isDrawing.value = false;
    activeDabberField = null;
    activeStrokeTicks.value++;
    sound.strokeCancelled();
  }

  void undo() {
    if (!canUndo) return;
    redoStack.add(strokesList.removeLast());
    revisionValue++;
    notifyListeners();
    _scheduleSave();
  }

  void redo() {
    if (!canRedo) return;
    strokesList.add(redoStack.removeLast());
    revisionValue++;
    notifyListeners();
    _scheduleSave();
  }

  void clearAll() {
    cancelStroke();
    if (strokesList.isEmpty && redoStack.isEmpty) return;
    strokesList.clear();
    redoStack.clear();
    revisionValue++;
    completedStroke = false;
    notifyListeners();
    _scheduleSave();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 500), () {
      unawaited(saveProgress(bakeThumbnail: false));
    });
  }

  /// Flushes strokes and bakes a gallery thumbnail. Call on back / pause.
  Future<void> flushSave() async {
    _saveTimer?.cancel();
    await saveProgress(bakeThumbnail: true);
  }

  Future<Uint8List?> exportPngBytes() async {
    final manager = layerManager;
    if (manager == null) {
      return null;
    }
    return thumbnailBaker.bakeBytes(
      layerManager: manager,
      strokes: List<DrawingStroke>.from(strokesList),
      revision: revisionValue,
      toolFor: toolFor,
    );
  }

  Future<void> saveProgress({required bool bakeThumbnail}) async {
    final row = openRow;
    final manager = layerManager;
    if (row == null || manager == null) {
      return;
    }
    String? thumbPath = row.thumbnailPath;
    if (bakeThumbnail) {
      thumbPath = await thumbnailBaker.bake(
        layerManager: manager,
        strokes: List<DrawingStroke>.from(strokesList),
        revision: revisionValue,
        toolFor: toolFor,
        genre: row.genre,
        artworkKey: row.artworkKey,
      );
    }
    await catalogRepository.saveProgress(
      row: row,
      strokes: List<DrawingStroke>.from(strokesList),
      artworkSize: manager.artwork.size,
      thumbnailPath: thumbPath,
    );
    final refreshed = await catalogRepository.getByKey(row.artworkKey);
    if (refreshed != null) {
      openRow = refreshed;
    }
  }

  int _nextIdAfter(List<DrawingStroke> strokes) {
    var maxId = 0;
    for (final stroke in strokes) {
      if (stroke.id > maxId) {
        maxId = stroke.id;
      }
    }
    return maxId + 1;
  }

  bool _sameToolIds(
    List<StationaryModel> previous,
    List<StationaryModel> next,
  ) {
    if (previous.length != next.length) return false;
    for (var index = 0; index < previous.length; index++) {
      if (previous[index].id != next[index].id) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    layerManager?.dispose();
    stationaryTools.dispose();
    activeStrokeTicks.dispose();
    isDrawing.dispose();
    super.dispose();
  }
}
