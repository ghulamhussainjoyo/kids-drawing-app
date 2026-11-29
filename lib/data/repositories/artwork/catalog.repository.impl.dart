import 'package:kids_drawing_flutter/core/i18n/language_code.dart';
import 'package:kids_drawing_flutter/data/local/artwork/artwork.thumbnail.baker.dart';
import 'package:kids_drawing_flutter/data/local/artwork/json.artwork.loader.dart';
import 'package:kids_drawing_flutter/data/local/artwork/strokes.json.codec.dart';
import 'package:kids_drawing_flutter/data/local/floor/artwork.dao.dart';
import 'package:kids_drawing_flutter/data/local/floor/artwork.entity.dart';
import 'package:kids_drawing_flutter/data/local/floor/translation.dao.dart';
import 'package:kids_drawing_flutter/data/repositories/artwork/catalog.repository.dart';
import 'package:kids_drawing_flutter/types/coloring.artwork.dart';
import 'package:kids_drawing_flutter/types/drawing.stroke.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  final String deviceId;
  final ArtworkDao artworkDao;
  final TranslationDao translationDao;
  final JsonArtworkLoader artworkLoader = JsonArtworkLoader();
  final StrokesJsonCodec strokesCodec = StrokesJsonCodec();
  final ArtworkThumbnailBaker thumbnailBaker = ArtworkThumbnailBaker();

  CatalogRepositoryImpl({
    required this.artworkDao,
    required this.translationDao,
    required this.deviceId,
  });

  @override
  Future<List<ArtworkEntity>> listByGenre(String genre) async {
    final rows = await artworkDao.listByGenre(deviceId, genre);
    return Future.wait(rows.map(_withCurrentThumbPath));
  }

  @override
  Future<ArtworkEntity?> getByKey(String artworkKey) async {
    final row = await artworkDao.findByKey(deviceId, artworkKey);
    if (row == null) return null;
    return _withCurrentThumbPath(row);
  }

  Future<ArtworkEntity> _withCurrentThumbPath(ArtworkEntity row) async {
    final path = await thumbnailBaker.resolve(row.thumbnailPath);
    return row.copyWith(thumbnailPath: path);
  }

  @override
  Future<String> resolveVoiceText(String artworkSlug, String language) async {
    final lang = LanguageCode.base(language);
    final rows = await translationDao.artworkVoicePool(artworkSlug, lang);
    if (rows.isNotEmpty) return rows.first.text;

    if (lang != LanguageCode.fallback) {
      final fallback = await translationDao.artworkVoicePool(
        artworkSlug,
        LanguageCode.fallback,
      );
      if (fallback.isNotEmpty) return fallback.first.text;
    }

    return '';
  }

  @override
  ColoringArtwork loadTemplate(ArtworkEntity row) {
    return artworkLoader.load(row.templateJson);
  }

  @override
  List<DrawingStroke> loadStrokes(ArtworkEntity row) {
    return strokesCodec.decode(row.strokesJson);
  }

  @override
  Future<void> saveProgress({
    required ArtworkEntity row,
    required List<DrawingStroke> strokes,
    required double artworkSize,
    String? thumbnailPath,
  }) async {
    final updated = row.copyWith(
      strokesJson: strokesCodec.encode(
        artworkSize: artworkSize,
        strokes: strokes,
      ),
      thumbnailPath: thumbnailPath ?? row.thumbnailPath,
      revision: row.revision + 1,
      dirty: true,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await artworkDao.updateArtwork(updated);
  }
}
