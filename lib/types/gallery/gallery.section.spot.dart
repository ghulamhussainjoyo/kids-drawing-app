/// Where the gallery scroller sits between two genre sections.
class GallerySectionSpot {
  final double blend;
  final String sectionId;
  final String nextSectionId;
  const GallerySectionSpot({
    required this.sectionId,
    required this.nextSectionId,
    required this.blend,
  });
}
