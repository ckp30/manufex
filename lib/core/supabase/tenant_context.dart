/// Resolves the signed-in employee's [subscription_account_id] for floor sync.
///
/// Prefer injecting the id at push time rather than storing it on every Hive
/// model. Cache lasts for the process until [clear] (logout) or a failed
/// resolve.
class TenantContext {
  TenantContext({
    required bool Function() hasSession,
    required Future<String?> Function() resolveAccountId,
  }) : _hasSession = hasSession,
       _resolveAccountId = resolveAccountId;

  final bool Function() _hasSession;
  final Future<String?> Function() _resolveAccountId;

  String? _cached;

  bool get hasSession => _hasSession();

  void clear() => _cached = null;

  /// Returns the tenant id when a JWT session exists and the RPC succeeds.
  Future<String?> accountId({bool forceRefresh = false}) async {
    if (!hasSession) {
      _cached = null;
      return null;
    }
    if (!forceRefresh && _cached != null && _cached!.isNotEmpty) {
      return _cached;
    }
    final resolved = await _resolveAccountId();
    final trimmed = resolved?.trim();
    _cached = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    return _cached;
  }

  /// Adds [subscription_account_id] for PostgREST upserts under tenant RLS.
  Map<String, dynamic> stamp(Map<String, dynamic> row, String accountId) {
    return {...row, 'subscription_account_id': accountId};
  }
}
