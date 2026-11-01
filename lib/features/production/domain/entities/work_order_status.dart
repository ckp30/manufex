enum WorkOrderStatus {
  /// Legacy floor status. Treated as [released] for start/scan rules.
  open,
  inProgress,
  closed,

  /// Waiting for PPIC planning / MRP.
  pendingPlanning,

  /// Released to the production floor; operator may start the WO.
  released;

  String get storageValue => switch (this) {
    WorkOrderStatus.open => 'open',
    WorkOrderStatus.inProgress => 'in_progress',
    WorkOrderStatus.closed => 'closed',
    WorkOrderStatus.pendingPlanning => 'pending_planning',
    WorkOrderStatus.released => 'released',
  };

  /// True when the floor may start or continue scanning.
  bool get isFloorReady =>
      this == WorkOrderStatus.released ||
      this == WorkOrderStatus.open ||
      this == WorkOrderStatus.inProgress;

  /// True when Start WO is allowed (not yet in progress).
  bool get canStart =>
      this == WorkOrderStatus.released || this == WorkOrderStatus.open;

  static WorkOrderStatus fromStorage(String? value) {
    return switch (value) {
      'in_progress' => WorkOrderStatus.inProgress,
      'closed' => WorkOrderStatus.closed,
      'pending_planning' => WorkOrderStatus.pendingPlanning,
      'released' => WorkOrderStatus.released,
      'open' => WorkOrderStatus.open,
      _ => WorkOrderStatus.open,
    };
  }
}
