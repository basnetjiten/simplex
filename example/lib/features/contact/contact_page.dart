import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:simplex/simplex_forms.dart';
import 'package:simplex/simplex_ui.dart';

import 'cubit/contact_cubit.dart';
import 'cubit/contact_state.dart';

class ContactPage extends StatelessWidget {
  const ContactPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ContactCubit(),
      child: const _ContactBody(),
    );
  }
}

class _ContactBody extends StatelessWidget {
  const _ContactBody();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BlocConsumer<ContactCubit, ContactState>(
      listener: (context, state) {
        state.status.maybeWhen(
          error: (error) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(error ?? 'Something went wrong'),
                backgroundColor: colorScheme.error,
              ),
            );
          },
          orElse: () {},
        );
      },
      builder: (context, state) {
        final cubit = context.read<ContactCubit>();
        final isLoading = state.status.maybeWhen(
          loading: () => true,
          orElse: () => false,
        );
        final isSuccess = state.status.maybeWhen(
          success: (_) => true,
          orElse: () => false,
        );

        return Scaffold(
          appBar: AppBar(title: const Text('Contact Us'), centerTitle: true),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Text(
                  'Get in Touch',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Demonstrates SimplexFormField + Field<T> + FormMixin + BlocStatus',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 28),

                // Success card
                if (isSuccess) ...[
                  _SuccessCard(onReset: cubit.reset),
                  const SizedBox(height: 20),
                ],

                // Form fields (hide when success)
                if (!isSuccess) ...[
                  // Full Name
                  SimplexFormField(
                    labelText: 'Full Name',
                    hintText: 'Enter your full name',
                    prefixIcon: const Icon(Icons.person_outlined),
                    keyboardType: TextInputType.name,
                    errorText: state.name.hasError
                        ? state.name.errorMessage
                        : null,
                    onChanged: cubit.onNameChanged,
                  ),
                  const SizedBox(height: 16),

                  // Email
                  SimplexFormField(
                    labelText: 'Email',
                    hintText: 'Enter your email address',
                    prefixIcon: const Icon(Icons.email_outlined),
                    keyboardType: TextInputType.emailAddress,
                    errorText: state.email.hasError
                        ? state.email.errorMessage
                        : null,
                    onChanged: cubit.onEmailChanged,
                  ),
                  const SizedBox(height: 16),

                  // Subject
                  SimplexFormField(
                    labelText: 'Subject',
                    hintText: 'What is this about?',
                    prefixIcon: const Icon(Icons.subject_outlined),
                    errorText: state.subject.hasError
                        ? state.subject.errorMessage
                        : null,
                    onChanged: cubit.onSubjectChanged,
                  ),
                  const SizedBox(height: 16),

                  // Message
                  SimplexFormField(
                    labelText: 'Message',
                    hintText: 'Your message…',
                    prefixIcon: const Icon(Icons.message_outlined),
                    maxLines: 5,
                    minLines: 4,
                    keyboardType: TextInputType.multiline,
                    alignLabelWithHint: true,
                    errorText: state.message.hasError
                        ? state.message.errorMessage
                        : null,
                    onChanged: cubit.onMessageChanged,
                  ),
                  const SizedBox(height: 28),

                  // Send button
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : cubit.submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Send Message',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Validation state summary
                  _ValidationSummary(state: state),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SuccessCard extends StatelessWidget {
  final VoidCallback onReset;
  const _SuccessCard({required this.onReset});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Column(
        children: [
          const Text('🎉', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 12),
          Text(
            'Message sent!',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.green.shade800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "We'll get back to you as soon as possible.",
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.green.shade700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: onReset,
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: colorScheme.primary),
            ),
            child: const Text('Send another message'),
          ),
        ],
      ),
    );
  }
}

class _ValidationSummary extends StatelessWidget {
  final ContactState state;
  const _ValidationSummary({required this.state});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final fields = [
      (label: 'Full Name', field: state.name),
      (label: 'Email', field: state.email),
      (label: 'Subject', field: state.subject),
      (label: 'Message', field: state.message),
    ];

    // Only show summary if any field has been touched (has value or error)
    final anyTouched = fields.any(
      (f) => f.field.value.isNotEmpty || f.field.hasError,
    );
    if (!anyTouched) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Validation Status',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ...fields.map(
            (f) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Icon(
                    f.field.isFieldValid
                        ? Icons.check_circle
                        : f.field.hasError
                        ? Icons.cancel
                        : Icons.radio_button_unchecked,
                    size: 18,
                    color: f.field.isFieldValid
                        ? Colors.green
                        : f.field.hasError
                        ? colorScheme.error
                        : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    f.label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: f.field.isFieldValid
                          ? Colors.green.shade700
                          : f.field.hasError
                          ? colorScheme.error
                          : colorScheme.onSurfaceVariant,
                      fontWeight: f.field.isFieldValid ? FontWeight.w600 : null,
                    ),
                  ),
                  if (f.field.hasError) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '— ${f.field.errorMessage}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.error,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
