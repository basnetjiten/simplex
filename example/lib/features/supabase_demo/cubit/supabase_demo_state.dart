import 'package:simplex_flutter/simplex_forms.dart';

class SupabaseDemoState {
  final BlocStatus createStatus;

  const SupabaseDemoState({this.createStatus = const BlocStatus.initial()});

  SupabaseDemoState copyWith({BlocStatus? createStatus}) {
    return SupabaseDemoState(createStatus: createStatus ?? this.createStatus);
  }
}
