import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logefacile/features/locataire/discovery/search/data/sources/search_history_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('history is isolated between guest and authenticated accounts', () async {
    await SearchHistoryStore.add('Himbi', userScope: '12');
    await SearchHistoryStore.add('Katindo', userScope: '25');
    await SearchHistoryStore.add('Mugunga');

    expect(await SearchHistoryStore.load(userScope: '12'), ['Himbi']);
    expect(await SearchHistoryStore.load(userScope: '25'), ['Katindo']);
    expect(await SearchHistoryStore.load(), ['Mugunga']);
  });

  test('history trims input, deduplicates case-insensitively and keeps newest first', () async {
    await SearchHistoryStore.add('  Himbi   ', userScope: '12');
    await SearchHistoryStore.add('Katindo', userScope: '12');
    await SearchHistoryStore.add('himbi', userScope: '12');

    expect(await SearchHistoryStore.load(userScope: '12'), ['himbi', 'Katindo']);
  });

  test('history is limited to ten entries and supports scoped removal and clearing', () async {
    for (var index = 0; index < 12; index++) {
      await SearchHistoryStore.add('Quartier $index', userScope: '12');
    }

    final history = await SearchHistoryStore.load(userScope: '12');
    expect(history, hasLength(10));
    expect(history.first, 'Quartier 11');
    expect(history.last, 'Quartier 2');

    final afterRemoval = await SearchHistoryStore.remove(
      'Quartier 11',
      userScope: '12',
    );
    expect(afterRemoval, hasLength(9));

    await SearchHistoryStore.clear(userScope: '12');
    expect(await SearchHistoryStore.load(userScope: '12'), isEmpty);
  });
}
