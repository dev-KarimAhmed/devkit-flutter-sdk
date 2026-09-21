class WhiteboardConfigUpdateRequest {
  final String roomId;
  final String? identity;
  final WhiteboardConfig config;

  WhiteboardConfigUpdateRequest({
    required this.roomId,
    this.identity,
    required this.config,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'roomId': roomId,
      'config': config.toJson(),
    };
    if (identity != null) {
      json['identity'] = identity;
    }
    return json;
  }
}

class WhiteboardConfig {
  final bool? canEdit;
  final String? theme;
  final String? lang;
  final String? name;
  final String? color;

  WhiteboardConfig({
    this.canEdit,
    this.theme,
    this.lang,
    this.name,
    this.color,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (canEdit != null) json['canEdit'] = canEdit;
    if (theme != null) json['theme'] = theme;
    if (lang != null) json['lang'] = lang;
    if (name != null) json['name'] = name;
    if (color != null) json['color'] = color;
    return json;
  }
}
