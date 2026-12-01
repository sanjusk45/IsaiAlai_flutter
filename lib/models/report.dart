enum ReportStatus { open, resolved, dismissed }

class UserReport {
  final String id;
  final String songId;
  final String songTitle;
  final String reportedBy;
  final String type;
  final String message;
  final DateTime createdAt;
  final ReportStatus status;

  const UserReport({
    required this.id,
    required this.songId,
    required this.songTitle,
    required this.reportedBy,
    required this.type,
    required this.message,
    required this.createdAt,
    this.status = ReportStatus.open,
  });

  UserReport copyWith({ReportStatus? status}) {
    return UserReport(
      id: id,
      songId: songId,
      songTitle: songTitle,
      reportedBy: reportedBy,
      type: type,
      message: message,
      createdAt: createdAt,
      status: status ?? this.status,
    );
  }
}

enum ScanResult { passed, flagged, failed }

class ScanLog {
  final String id;
  final String songTitle;
  final String scanType;
  final ScanResult result;
  final String detail;
  final DateTime scannedAt;

  const ScanLog({
    required this.id,
    required this.songTitle,
    required this.scanType,
    required this.result,
    required this.detail,
    required this.scannedAt,
  });
}
