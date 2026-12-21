import 'package:simplex_flutter/simplex_base.dart';
import 'package:simplex_flutter/simplex_forms.dart';

import 'login_state.dart';

class LoginCubit extends SimplexCubit<LoginState> {
  LoginCubit() : super(LoginState.initial());

  void onEmailChanged(String val) {
    emit(state.copyWith(email: state.email.update(value: val)));
  }

  void onPasswordChanged(String val) {
    emit(state.copyWith(password: state.password.update(value: val)));
  }

  Future<void> submit() async {
    final validatedEmail = state.email.validate([
      (String val) => val.contains('@') ? null : 'Enter a valid email address',
    ]);
    final validatedPassword = state.password.validate([
      (String val) =>
          val.length >= 6 ? null : 'Password must be at least 6 characters',
    ]);

    final updatedState = state.copyWith(
      email: validatedEmail,
      password: validatedPassword,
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
        status: BlocStatus.success(message: 'Login successful'),
      ),
    );
  }
}
