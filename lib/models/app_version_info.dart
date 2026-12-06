/// Represents centralized application version metadata stored in Firestore
/// (`app_config/version`).
class AppVersionInfo {
  final String latestVersion;
  final int latestBuildNumber;
  final String minRequiredVersion;
  final bool isMandatory;
  final List<String> releaseNotes;
  final String apkDownloadUrl;

  const AppVersionInfo({
    required this.latestVersion,
    required this.latestBuildNumber,
    required this.minRequiredVersion,
    required this.isMandatory,
    required this.releaseNotes,
    required this.apkDownloadUrl,
  });

  factory AppVersionInfo.fromMap(Map<String, dynamic> map) {
    final rawNotes = map['releaseNotes'];
    final notes = rawNotes is Iterable
        ? rawNotes.map((e) => e.toString()).toList()
        : const <String>[];

    return AppVersionInfo(
      latestVersion: (map['latestVersion'] as String?) ?? '1.0.0',
      latestBuildNumber: (map['latestBuildNumber'] as num?)?.toInt() ?? 1,
      minRequiredVersion: (map['minRequiredVersion'] as String?) ?? '1.0.0',
      isMandatory: (map['isMandatory'] as bool?) ?? false,
      releaseNotes: notes,
      apkDownloadUrl: (map['apkDownloadUrl'] as String?) ?? '',
    );
  }

  /// Compares two semantic version strings (e.g. `1.1.0` vs `1.0.0`).
  /// Returns > 0 if [a] > [b], < 0 if [a] < [b], and 0 if equal.
  static int compareSemanticVersions(String a, String b) {
    final partsA = a.split('+').first.split('.').map((p) => int.tryParse(p) ?? 0).toList();
    final partsB = b.split('+').first.split('.').map((p) => int.tryParse(p) ?? 0).toList();
    final maxLen = partsA.length > partsB.length ? partsA.length : partsB.length;

    for (var i = 0; i < maxLen; i++) {
      final va = i < partsA.length ? partsA[i] : 0;
      final vb = i < partsB.length ? partsB[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  bool isNewerThan(String currentVersion, int currentBuildNumber) {
    final cmp = compareSemanticVersions(latestVersion, currentVersion);
    if (cmp > 0) return true;
    if (cmp == 0 && latestBuildNumber > currentBuildNumber) return true;
    return false;
  }

  bool isBelowMinimum(String currentVersion) {
    return compareSemanticVersions(currentVersion, minRequiredVersion) < 0;
  }
}
