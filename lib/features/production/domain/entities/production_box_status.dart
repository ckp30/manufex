enum ProductionBoxStatus {
  inProduction,
  inTransit,
  completed,

  /// QC quarantine — warehouse must not receive.
  locked,

  /// QC passed — available for finished-goods putaway.
  qcPassed;

  String get storageValue => switch (this) {
    ProductionBoxStatus.inProduction => 'In-Production',
    ProductionBoxStatus.inTransit => 'In-Transit',
    ProductionBoxStatus.completed => 'Completed',
    ProductionBoxStatus.locked => 'Locked',
    ProductionBoxStatus.qcPassed => 'QC-Passed',
  };

  bool get isReceivableByWarehouse =>
      this == ProductionBoxStatus.inTransit ||
      this == ProductionBoxStatus.qcPassed;

  static ProductionBoxStatus fromStorage(String value) {
    return switch (value) {
      'In-Production' => ProductionBoxStatus.inProduction,
      'In-Transit' => ProductionBoxStatus.inTransit,
      'Completed' => ProductionBoxStatus.completed,
      'Locked' => ProductionBoxStatus.locked,
      'QC-Passed' => ProductionBoxStatus.qcPassed,
      _ => throw FormatException('Unknown production box status: $value'),
    };
  }
}
