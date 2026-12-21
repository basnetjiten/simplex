import 'package:simplex_flutter/simplex_forms.dart';

class PostsState {
  final BlocStatus createStatus;
  final String? errorMessage;

  const PostsState({
    this.createStatus = const BlocStatus.initial(),
    this.errorMessage,
  });

  PostsState copyWith({BlocStatus? createStatus, String? errorMessage}) {
    return PostsState(
      createStatus: createStatus ?? this.createStatus,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
