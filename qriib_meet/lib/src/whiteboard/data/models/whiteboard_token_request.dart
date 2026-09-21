class WhiteboardTokenRequest {
  final String roomId;
  final String identity;
  final String name;
  final String color;
  final bool canEdit;
  final String theme;
  final String lang;

  WhiteboardTokenRequest({
    required this.roomId,
    required this.identity,
    required this.name,
    required this.color,
    required this.canEdit,
    required this.theme,
    required this.lang,
  });

  Map<String, dynamic> toJson() {
    return {
      'roomId': roomId,
      'identity': identity,
      'name': name,
      'color': color,
      'canEdit': canEdit,
      'theme': theme,
      'lang': lang,
    };
  }
}
