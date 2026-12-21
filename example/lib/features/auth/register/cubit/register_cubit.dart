import 'package:simplex_flutter/simplex_base.dart';
import 'package:simplex_flutter/simplex_forms.dart';

import 'register_state.dart';

class RegisterCubit extends SimplexCubit<RegisterState> {
  RegisterCubit() : super(RegisterState.initial());

  void onNameChanged(String val) {
    emit(state.copyWith(name: state.name.update(value: val)));
  }

  void onEmailChanged(String val) {
    emit(state.copyWith(email: state.email.update(value: val)));
  }

  void onPasswordChanged(String val) {
    emit(state.copyWith(password: state.password.update(value: val)));
  }

  void onConfirmPasswordChanged(String val) {
    emit(
      state.copyWith(confirmPassword: state.confirmPassword.update(value: val)),
    );
  }

  Future<void> submit() async {
    final validatedName = state.name.validate([
      (String val) => val.trim().isNotEmpty ? null : 'Name is required',
    ]);
    final validatedEmail = state.email.validate([
      (String val) => val.contains('@') ? null : 'Enter a valid email address',
    ]);
    final validatedPassword = state.password.validate([
      (String val) =>
          val.length >= 6 ? null : 'Password must be at least 6 characters',
    ]);
    final validatedConfirm = state.confirmPassword.validate([
      (val) => (val == state.password.value) ? null : 'Passwords do not match',
    ]);

    final updatedState = state.copyWith(
      name: validatedName,
      email: validatedEmail,
      password: validatedPassword,
      confirmPassword: validatedConfirm,
    );

    emit(updatedState);

    if (!updatedState.isValid) {
      emit(updatedState.copyWith(status: BlocStatus.invalid()));
      return;
    }

    emit(updatedState.copyWith(status: BlocStatus.loading()));

    // Mock API call — always succeeds after delay
    await Future<void>.delayed(const Duration(milliseconds: 1500));

    emit(
      updatedState.copyWith(
        status: BlocStatus.success(message: 'Registration successful'),
      ),
    );
  }
}
