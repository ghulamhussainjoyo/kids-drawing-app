import 'package:flutter/cupertino.dart';
import 'package:kids_drawing_flutter/app/gallery/metrics/gallery.scroller.metrics.dart';
import 'package:kids_drawing_flutter/app/gallery/widgets/gallery.back.button.dart';
import 'package:kids_drawing_flutter/app/gallery/widgets/gallery.grid.dart';
import 'package:kids_drawing_flutter/app/gallery/widgets/gallery.section.background.dart';
import 'package:kids_drawing_flutter/state/gallery/gallery.view-model.dart';
import 'package:kids_drawing_flutter/state/genre/genre.view-model.dart';
import 'package:kids_drawing_flutter/types/gallery/gallery.section.spot.dart';
import 'package:kids_drawing_flutter/types/genre/genre.model.dart';
import 'package:provider/provider.dart';

/// One long horizontal scroller of every genre's artworks, with a back
/// button above it. Backdrop and back button both follow the scroll.
class GalleryScreen extends StatefulWidget {
  /// Landing id: a catalog genre, or `coloring-arts` for scroller start.
  final String category;

  const GalleryScreen({super.key, required this.category});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  static const String coloringArtsId = 'coloring-arts';

  late final ScrollController controller;
  List<String> sectionIds = const [];
  bool ready = false;

  @override
  void initState() {
    super.initState();
    controller = ScrollController();
    controller.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      sectionIds = _catalogSectionIds();
      _loadAndLand();
    });
  }

  @override
  void dispose() {
    controller.removeListener(_onScroll);
    controller.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------ genres

  List<GenreModel> get _genres {
    return Provider.of<GenreViewModel>(context, listen: false).genres;
  }

  List<String> _catalogSectionIds() {
    final ids = <String>[];
    for (final genre in _genres) {
      if (genre.id == coloringArtsId) {
        continue;
      }
      ids.add(genre.id);
    }
    return ids;
  }

  GenreModel? _genreById(String? id) {
    if (id == null) {
      return null;
    }
    for (final genre in _genres) {
      if (genre.id == id) {
        return genre;
      }
    }
    return null;
  }

  // ----------------------------------------------------------------- loading

  GalleryViewModel get _gallery {
    return Provider.of<GalleryViewModel>(context, listen: false);
  }

  Future<void> _loadAndLand() async {
    await _gallery.loadAll(sectionIds);
    if (!mounted) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _jumpToLanding();
      setState(() {
        ready = true;
      });
    });
  }

  void _jumpToLanding() {
    if (!controller.hasClients) {
      return;
    }
    final offset = _metrics.offsetOf(widget.category);
    final maxOffset = controller.position.maxScrollExtent;
    controller.jumpTo(offset.clamp(0.0, maxOffset));
  }

  // ---------------------------------------------------------------- geometry

  GalleryScrollerMetrics get _metrics {
    return GalleryScrollerMetrics.of(
      context,
      sectionIds: sectionIds,
      artworkCount: _artworkCount,
    );
  }

  int _artworkCount(String sectionId) {
    return _gallery.artworksForGenre(sectionId).length;
  }

  // ------------------------------------------------------------------ scroll

  void _onScroll() {
    setState(() {});
  }

  double get _scrollOffset {
    if (!controller.hasClients) {
      return 0;
    }
    return controller.offset;
  }

  bool _isLoading(GalleryViewModel gallery) {
    if (ready) {
      return false;
    }
    return gallery.loading;
  }

  /// Hidden until the scroller has jumped to the landing genre, so the child
  /// never sees it fly past the other genres.
  double get _artworkOpacity {
    if (ready) {
      return 1;
    }
    return 0;
  }

  void _goBack() {
    Navigator.of(context).pop();
  }

  // ------------------------------------------------------------------- build

  /// The button sits at the reading start: left in English, right in Arabic
  /// or Urdu, which `Row` and `EdgeInsetsDirectional` flip with the language.
  Widget _buildTopBar(GallerySectionSpot? spot) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: GalleryScrollerMetrics.gridPadding,
        end: GalleryScrollerMetrics.gridPadding,
        top: GalleryScrollerMetrics.topBarPadding,
      ),
      child: Row(
        children: [
          GalleryBackButton(
            genre: _genreById(spot?.sectionId),
            nextGenre: _genreById(spot?.nextSectionId),
            blend: spot?.blend ?? 0,
            onPressed: _goBack,
          ),
        ],
      ),
    );
  }

  Widget _buildArtworks(
    GalleryViewModel gallery,
    GalleryScrollerMetrics metrics,
  ) {
    if (_isLoading(gallery)) {
      return const Center(child: CupertinoActivityIndicator());
    }
    return Opacity(
      opacity: _artworkOpacity,
      child: _buildSections(gallery, metrics),
    );
  }

  Widget _buildSections(
    GalleryViewModel gallery,
    GalleryScrollerMetrics metrics,
  ) {
    return ListView(
      controller: controller,
      scrollDirection: Axis.horizontal,
      children: [
        for (final sectionId in sectionIds)
          GalleryGrid(artworks: gallery.artworksForGenre(sectionId)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final gallery = Provider.of<GalleryViewModel>(context);
    final metrics = _metrics;
    final background = GallerySectionBackground(
      sectionIds: sectionIds,
      sectionWidth: metrics.widthOf,
    );
    // Read once: the backdrop and the back button share it, so they change
    // together as the artworks scroll from one genre into the next.
    final spot = background.spotAt(
      scrollOffset: _scrollOffset,
      screenWidth: MediaQuery.sizeOf(context).width,
    );

    return CupertinoPageScaffold(
      backgroundColor: background.colorFor(spot),
      child: Column(
        children: [
          _buildTopBar(spot),
          Expanded(child: _buildArtworks(gallery, metrics)),
        ],
      ),
    );
  }
}
