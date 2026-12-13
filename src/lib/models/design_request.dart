class DesignRequest {
  const DesignRequest({
    required this.colour,
    required this.style,
    required this.shape,
    this.referenceImageUrl,
  });

  final String colour;
  final String style;
  final String shape;
  final String? referenceImageUrl;
}