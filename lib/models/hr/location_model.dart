class UserLocation {
  final String name;
  final double lat;
  final double lng;
  final String status;
  final bool qrEnabled;
  final double? radius;

  UserLocation({
    required this.name,
    required this.lat,
    required this.lng,
    required this.status,
    required this.qrEnabled,
    this.radius,
  });

  static double? _parseRadius(Map<String, dynamic> json) {
    final dynamic raw = json['radius'] ?? json['radiusMeters'] ?? json['range'];
    if (raw is num && raw > 0) return raw.toDouble();
    if (raw is String) {
      final parsed = double.tryParse(raw.trim());
      if (parsed != null && parsed > 0) return parsed;
    }
    return null;
  }

  factory UserLocation.fromJson(Map<String, dynamic> json) {
    return UserLocation(
      name: json['name'] ?? '',
      lat: (json['lat'] ?? 0).toDouble(),
      lng: (json['lng'] ?? 0).toDouble(),
      status: json['status'] ?? '',
      qrEnabled: json['qrEnabled'] == false,
      radius: _parseRadius(json),
    );
  }

  Map<String, dynamic> toJson() {
    final m = <String, dynamic>{
      'name': name,
      'lat': lat,
      'lng': lng,
      'status': status,
      'qrEnabled': qrEnabled,
      if (radius != null) 'radius': radius,
    };
    return m;
  }
}

