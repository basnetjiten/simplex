import 'package:simplex_flutter/simplex_forms.dart';

class ContactState with FormMixin {
  final Field<String> name;
  final Field<String> email;
  final Field<String> subject;
  final Field<String> message;
  final BlocStatus status;

  const ContactState({
    required this.name,
    required this.email,
    required this.subject,
    required this.message,
    required this.status,
  });

  factory ContactState.initial() => ContactState(
    name: const Field(value: ''),
    email: const Field(value: ''),
    subject: const Field(value: ''),
    message: const Field(value: ''),
    status: BlocStatus.initial(),
  );

  @override
  List<Field<dynamic>> get fields => [name, email, subject, message];

  ContactState copyWith({
    Field<String>? name,
    Field<String>? email,
    Field<String>? subject,
    Field<String>? message,
    BlocStatus? status,
  }) => ContactState(
    name: name ?? this.name,
    email: email ?? this.email,
    subject: subject ?? this.subject,
    message: message ?? this.message,
    status: status ?? this.status,
  );
}
