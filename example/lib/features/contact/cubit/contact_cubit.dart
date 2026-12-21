import 'package:simplex_flutter/simplex_base.dart';
import 'package:simplex_flutter/simplex_forms.dart';

import 'contact_state.dart';

class ContactCubit extends SimplexCubit<ContactState> {
  ContactCubit() : super(ContactState.initial());

  void onNameChanged(String val) {
    emit(state.copyWith(name: state.name.update(value: val)));
  }

  void onEmailChanged(String val) {
    emit(state.copyWith(email: state.email.update(value: val)));
  }

  void onSubjectChanged(String val) {
    emit(state.copyWith(subject: state.subject.update(value: val)));
  }

  void onMessageChanged(String val) {
    emit(state.copyWith(message: state.message.update(value: val)));
  }

  Future<void> submit() async {
    // Validate all fields
    final validatedName = state.name.validate([
      (val) => (val.trim().isNotEmpty) ? null : 'Full name is required',
    ]);
    final validatedEmail = state.email.validate([
      (val) => val.contains('@') && val.contains('.')
          ? null
          : 'Enter a valid email address',
    ]);
    final validatedSubject = state.subject.validate([
      (val) => val.trim().isNotEmpty ? null : 'Subject is required',
    ]);
    final validatedMessage = state.message.validate([
      (val) => val.trim().length >= 10
          ? null
          : 'Message must be at least 10 characters',
    ]);

    final updatedState = state.copyWith(
      name: validatedName,
      email: validatedEmail,
      subject: validatedSubject,
      message: validatedMessage,
    );

    emit(updatedState);

    if (!updatedState.isValid) {
      emit(updatedState.copyWith(status: BlocStatus.invalid()));
      return;
    }

    emit(updatedState.copyWith(status: BlocStatus.loading()));

    // Mock API call
    await Future<void>.delayed(const Duration(milliseconds: 1500));

    emit(
      state.copyWith(
        status: BlocStatus.success(message: 'Message sent successfully!'),
      ),
    );
  }

  void reset() {
    emit(ContactState.initial());
  }
}
