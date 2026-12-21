class RoomGif {
  const RoomGif({
    required this.id,
    required this.previewUrl,
    required this.url,
    required this.width,
    required this.height,
    this.title = '',
    this.stillUrl,
  }) : isAsset = false;

  const RoomGif.asset({required this.id, required this.title})
    : url = 'assets/room_gifs/$id.gif',
      previewUrl = 'assets/room_gifs/$id.png',
      stillUrl = 'assets/room_gifs/$id.png',
      width = 192,
      height = 120,
      isAsset = true;

  final String id;
  final String previewUrl;
  final String url;
  final int? width;
  final int? height;
  final String title;
  final String? stillUrl;
  final bool isAsset;
}
