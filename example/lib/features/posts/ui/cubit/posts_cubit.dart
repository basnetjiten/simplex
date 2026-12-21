import 'package:simplex_flutter/simplex_base.dart';
import 'package:simplex_flutter/simplex_forms.dart';

import '../../data/post_model.dart';
import '../../data/post_repository.dart';
import 'posts_state.dart';

class PostsCubit extends SimplexCubit<PostsState> {
  final PostRepository _repository;

  PostsCubit(this._repository) : super(const PostsState());

  Future<void> createPost({required String title, required String body}) async {
    emit(state.copyWith(createStatus: const BlocStatus.loading()));

    await handleAPICall<PostModel>(
      call: _repository.createPost(title: title, body: body),
      onSuccess: (post) => state.copyWith(
        createStatus: BlocStatus.success(
          message: 'Post "${post.title}" created!',
        ),
      ),
      onFailure: (error) => state.copyWith(
        createStatus: BlocStatus.error(error: error),
        errorMessage: error,
      ),
    );
  }

  void resetCreateStatus() {
    emit(state.copyWith(createStatus: const BlocStatus.initial()));
  }
}
