class UpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final bool hasUpdate;
  final String releaseUrl;
  final String? directDownloadUrl;
  final String releaseNotes;
  final DateTime? publishedAt;

  /// The app came from Google Play: only Play can update it (an APK from
  /// GitHub is signed with another key and would be refused).
  final bool fromPlayStore;

  UpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.hasUpdate,
    required this.releaseUrl,
    this.directDownloadUrl,
    required this.releaseNotes,
    this.publishedAt,
    this.fromPlayStore = false,
  });
}
