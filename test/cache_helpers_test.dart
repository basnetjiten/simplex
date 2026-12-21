import 'package:flutter_test/flutter_test.dart';
import 'package:simplex_flutter/simplex_helpers.dart';

class _Holder with CubitCacheMixin {}

class _NamedHolder with CubitCacheMixin {
  _NamedHolder(this.cacheKey);

  @override
  final String cacheKey;
}

void main() {
  tearDown(CubitCacheStoreHelper.clearAll);

  group('CubitCacheStoreHelper', () {
    test('get returns the stored value only for a matching type', () {
      CubitCacheStoreHelper.set('k', <int>[1, 2]);
      expect(CubitCacheStoreHelper.get<List<int>>('k'), <int>[1, 2]);
      expect(CubitCacheStoreHelper.get<String>('k'), isNull);
      expect(CubitCacheStoreHelper.get<List<int>>('missing'), isNull);
    });

    test('remove and clearAll', () {
      CubitCacheStoreHelper.set('a', 1);
      CubitCacheStoreHelper.set('b', 2);
      CubitCacheStoreHelper.remove('a');
      expect(CubitCacheStoreHelper.get<int>('a'), isNull);
      expect(CubitCacheStoreHelper.get<int>('b'), 2);

      CubitCacheStoreHelper.clearAll();
      expect(CubitCacheStoreHelper.get<int>('b'), isNull);
    });
  });

  group('CubitCacheMixin', () {
    test('uses the runtime type as the default key', () {
      expect(_Holder().cacheKey, '_HolderData');
    });

    test('store, read and clear by key', () {
      final _Holder holder = _Holder()..storeToCache<String>('cached');
      expect(holder.readFromCache<String>(), 'cached');
      expect(
        _Holder().readFromCache<String>(),
        'cached',
        reason: 'same type, same default key',
      );

      holder.clearCache();
      expect(holder.readFromCache<String>(), isNull);
    });

    test('a custom key keeps holders of the same type apart', () {
      _NamedHolder('a').storeToCache<int>(1);
      expect(_NamedHolder('a').readFromCache<int>(), 1);
      expect(_NamedHolder('b').readFromCache<int>(), isNull);
    });
  });
}
