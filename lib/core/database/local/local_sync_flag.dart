/// Device-only sync flag stored on [LocalProductionBox].
/// Remote rows do not have this column.
abstract final class LocalSyncFlag {
  static const unsynced = 0;
  static const synced = 1;
}

/// Allowed values of `production_boxes.status`.
abstract final class LocalBoxStatus {
  static const inTransit = 'In-Transit';
  static const completed = 'Completed';

  static const values = <String>{inTransit, completed};
}
