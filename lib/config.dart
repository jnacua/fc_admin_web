class AppConfig {
  // ✅ The Base URL (Required for Sockets)
  static const String baseUrl = "https://fcapp-backend.onrender.com";

  // ✅ The API URL (Required for standard HTTP requests)
  static const String apiUrl = "$baseUrl/api";

  static String getCleanImageUrl(String? rawPath) {
    if (rawPath == null || rawPath.isEmpty) return "";

    if (rawPath.startsWith('http')) return rawPath;

    String cleanPath = rawPath.replaceAll('\\', '/');
    if (cleanPath.startsWith('/')) {
      cleanPath = cleanPath.substring(1);
    }

    // Uses the base URL for images
    return "$baseUrl/$cleanPath";
  }
}
