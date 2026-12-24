import 'package:bb_app/v2/data/deals_repository.dart';
import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/models.dart';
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

  final row = <String, dynamic>{
    'id': 'remote',
    'name': 'Remote Soup',
    'store_id': 'arbor_grill',
    'price': 3,
    'regular_price': '4.00',
    'badges': ['bestValue', 'unknown'],
  };

  test('maps a database row, including badges and regular price', () {
    final deal = DealsRepository.dealFromRow(row)!;
    expect(deal.store.id, 'arbor_grill');
    expect(deal.savingsPct, closeTo(25, 0.001));
    expect(deal.badges, [DealBadge.bestValue]);
  });

  test('rejects rows with an unknown store or invalid price', () {
    expect(DealsRepository.dealFromRow({...row, 'store_id': 'nope'}), isNull);
    expect(DealsRepository.dealFromRow({...row, 'price': 0}), isNull);
    expect(DealsRepository.dealFromRow({...row, 'price': null}), isNull);
  });

  test('Home and Deals show what the repository returns', () async {
    final remote = DealsRepository.dealFromRow(row)!;
    final state = BBAppState(deals: _FakeRepository([remote]));
    await state.primeLoad();
    expect(state.visibleDeals, [remote]);
    expect(state.bestDealToday, remote);
    expect(state.otherDeals, isEmpty);
    state.setQuery('pizza');
    expect(state.visibleDeals, isEmpty);
  });
}

class _FakeRepository extends DealsRepository {
  _FakeRepository(this.deals);
  final List<Deal> deals;

  @override
  Future<List<Deal>> fetchDeals() async => deals;
}
