import 'package:bb_app/v2/data/deals_repository.dart';
import 'package:bb_app/v2/data/sample_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DealsRepository falls back to SampleData when Supabase is not ready',
      () async {
    // SupabaseService.init() has never been called in test env, so
    // isReady is false and the repo should serve local sample data.
    final repo = DealsRepository();
    final deals = await repo.fetchDeals();
    expect(deals, isNotEmpty);
    expect(deals.length, SampleData.deals.length);
    // Should be the actual sample data instances (no transformation).
    expect(deals.first.id, SampleData.deals.first.id);
  });
}
