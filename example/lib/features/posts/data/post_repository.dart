import 'package:simplex_flutter/simplex_base.dart';
import 'package:simplex_flutter/simplex_typedefs.dart';

import 'post_model.dart';
import 'post_remote_source.dart';

class PostRepository extends SimplexBaseRepository {
  final PostRemoteSource _source;

  PostRepository(this._source);

  EitherResponse<List<PostModel>> getPosts({
    required int page,
    String? search,
  }) => processApiCall<List<PostModel>, List<PostModel>>(
    call: _source.getPosts(page: page, search: search),
    onSuccess: (data) => data,
  );

  EitherResponse<PostModel> createPost({
    required String title,
    required String body,
  }) => processApiCall<PostModel, PostModel>(
    call: _source.createPost(title: title, body: body),
    onSuccess: (d) => d,
  );
}
