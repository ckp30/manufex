enum SyncStatus {
  pending,
  syncing,
  synced,
  failed;

  bool get needsPush => this == pending || this == failed;
}
