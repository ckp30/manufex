enum ProductionBoxStatus {
  inProduction,
  inTransit,
  completed;

  String get storageValue => switch (this) {
    ProductionBoxStatus.inProduction => 'In-Production',
    ProductionBoxStatus.inTransit => 'In-Transit',
    ProductionBoxStatus.completed => 'Completed',
  };

  static ProductionBoxStatus fromStorage(String value) {
    return switch (value) {
      'In-Production' => ProductionBoxStatus.inProduction,
      'In-Transit' => ProductionBoxStatus.inTransit,
      'Completed' => ProductionBoxStatus.completed,
      _ => throw FormatException('Unknown production box status: $value'),
    };
  }
}
