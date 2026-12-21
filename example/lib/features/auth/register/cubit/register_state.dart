import 'package:simplex_flutter/simplex_forms.dart';

class RegisterState with FormMixin {
  final Field<String> name;
  final Field<String> email;
  final Field<String> password;
  final Field<String> confirmPassword;
  final BlocStatus status;

  const RegisterState({
    required this.name,
    required this.email,
    required this.password,
    required this.confirmPassword,
    required this.status,
  });

  factory RegisterState.initial() => RegisterState(
    name: Field(value: ''),
    email: Field(value: ''),
    password: Field(value: ''),
    confirmPassword: Field(value: ''),
    status: BlocStatus.initial(),
  );

  @override
  List<Field<dynamic>> get fields => [name, email, password, confirmPassword];

  RegisterState copyWith({
    Field<String>? name,
    Field<String>? email,
    Field<String>? password,
    Field<String>? confirmPassword,
    BlocStatus? status,
  }) => RegisterState(
    name: name ?? this.name,
    email: email ?? this.email,
    password: password ?? this.password,
    confirmPassword: confirmPassword ?? this.confirmPassword,
    status: status ?? this.status,
  );
}
