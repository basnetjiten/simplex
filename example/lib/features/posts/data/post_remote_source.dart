import 'package:simplex_flutter/simplex_base.dart';

import 'post_model.dart';

class PostRemoteSource extends SimplexRestRemoteSource {
  PostRemoteSource(super.dio);

  Future<List<PostModel>> getPosts({required int page, String? search}) async {
    return executeRestApiCall<List<PostModel>>(
      request: (dio) => dio.get(
        '/posts',
        queryParameters: {
          '_page': page,
          '_limit': 10,
          if (search != null && search.isNotEmpty) 'q': search,
        },
      ),
      onResponse: (data) => (data as List)
          .map((e) => PostModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<PostModel> createPost({
    required String title,
    required String body,
  }) async {
    return executeRestApiCall<PostModel>(
      request: (dio) =>
          dio.post('/posts', data: {'title': title, 'body': body, 'userId': 1}),
      onResponse: (data) => PostModel.fromJson(data as Map<String, dynamic>),
    );
  }
}
