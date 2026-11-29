/// Extracts coordinates from a full Google Maps URL.
///
/// Supported shapes:
///   https://www.google.com/maps/@30.0444,31.2357,17z
///   https://www.google.com/maps/place/.../@30.0444,31.2357,17z/...
///   https://www.google.com/maps?q=30.0444,31.2357
///   https://www.google.com/maps/place/...!3d30.0444!4d31.2357
///
/// Short links (maps.app.goo.gl/...) need a network redirect and are not
/// supported; the UI asks the user to open the link and copy the full URL.
class LocationParser {
  LocationParser._();

  static ({double lat, double lng})? fromGoogleMapsLink(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    final patterns = <RegExp>[
      RegExp(r'@(-?\d{1,3}\.\d+),(-?\d{1,3}\.\d+)'),
      RegExp(r'[?&](?:q|query|ll|center)=(-?\d{1,3}\.\d+)(?:,|%2C)(-?\d{1,3}\.\d+)'),
      RegExp(r'!3d(-?\d{1,3}\.\d+)!4d(-?\d{1,3}\.\d+)'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match == null) continue;
      final lat = double.tryParse(match.group(1)!);
      final lng = double.tryParse(match.group(2)!);
      if (lat == null || lng == null) continue;
      if (lat.abs() > 90 || lng.abs() > 180) continue;
      return (lat: lat, lng: lng);
    }
    return null;
  }

  static bool isShortLink(String raw) {
    final t = raw.toLowerCase();
    return t.contains('goo.gl') || t.contains('maps.app');
  }
}
