import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/route_guards.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';

class UnauthorizedPage extends StatelessWidget {
  const UnauthorizedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.accessDenied)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              final home = state is AuthAuthenticated
                  ? homePathFor(state.user.role)
                  : null;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 48),
                  const SizedBox(height: 16),
                  Text(text.roleCannotOpen, textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  if (home != null)
                    FilledButton(
                      onPressed: () => context.go(home),
                      child: Text(text.goToMyArea),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
