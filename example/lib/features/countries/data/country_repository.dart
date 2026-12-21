import 'package:simplex/simplex_base.dart';
import 'package:simplex/simplex_typedefs.dart';

import 'country_model.dart';
import 'country_remote_source.dart';

class CountryRepository extends SimplexBaseRepository {
  final CountryRemoteSource _source;

  CountryRepository(this._source);

  EitherResponse<List<CountryModel>> getCountries({String? search}) =>
      processApiCall<List<CountryModel>, List<CountryModel>>(
        call: _source.getCountries(search: search),
        onSuccess: (data) => data,
      );
}
