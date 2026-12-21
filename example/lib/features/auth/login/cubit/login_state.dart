import 'package:simplex_flutter/simplex_forms.dart';

class LoginState with FormMixin {
  final Field<String> email;
  final Field<String> password;
  final BlocStatus status;

  const LoginState({
    required this.email,
    required this.password,
    required this.status,
  });

  factory LoginState.initial() => LoginState(
    email: Field(value: ''),
    password: Field(value: ''),
    status: BlocStatus.initial(),
  );

  @override
  List<Field<dynamic>> get fields => [email, password];

  LoginState copyWith({
    Field<String>? email,
    Field<String>? password,
    BlocStatus? status,
  }) => LoginState(
    email: email ?? this.email,
    password: password ?? this.password,
    status: status ?? this.status,
  );
}
