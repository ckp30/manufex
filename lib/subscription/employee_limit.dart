/// True when another employee may be registered on [limit].
///
/// A null [limit] means the plan does not cap employees.
bool employeeSlotOpen({required int registered, required int? limit}) {
  if (registered < 0) return false;
  if (limit == null) return true;
  return registered < limit;
}
