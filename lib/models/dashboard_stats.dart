class DashboardStats {
  final int totalUsers;
  final int totalSongs;
  final int streamsToday;
  final int streamsThisMonth;
  final double storageUsedMb;
  final double storageQuotaMb;

  const DashboardStats({
    required this.totalUsers,
    required this.totalSongs,
    required this.streamsToday,
    required this.streamsThisMonth,
    required this.storageUsedMb,
    required this.storageQuotaMb,
  });
}
