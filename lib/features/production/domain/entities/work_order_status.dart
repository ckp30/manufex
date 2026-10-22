enum WorkOrderStatus {
  open,
  inProgress,
  closed;

  String get storageValue => switch (this) {
    WorkOrderStatus.open => 'open',
    WorkOrderStatus.inProgress => 'in_progress',
    WorkOrderStatus.closed => 'closed',
  };
}
