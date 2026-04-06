class AppConfig {
  // Your LIVE Render URL
  static const String apiUrl = "https://fcapp-backend.onrender.com/api";

  static String getCleanImageUrl(String? rawPath) {
    if (rawPath == null || rawPath.isEmpty) return "";

    // Strips '/api' to get the root server URL for images
    String base = apiUrl.replaceAll('/api', '');

    if (rawPath.startsWith('http')) return rawPath;

    String cleanPath = rawPath.replaceAll('\\', '/');
    if (cleanPath.startsWith('/')) {
      cleanPath = cleanPath.substring(1);
    }

    return "$base/$cleanPath";
  }
}
