import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';

Future<void> showProfileSheet(BuildContext context, User user) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      final text = AppStrings.of(context);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Text(user.initials)),
              title: Text(user.name),
              subtitle: Text('${user.username} · ${text.roleName(user.role)}'),
              trailing: IconButton(
                tooltip: text.settings,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  context.push(AppRoutes.settings);
                },
                icon: const Icon(Icons.settings_outlined),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                context.read<AuthBloc>().add(const AuthLogoutRequested());
              },
              icon: const Icon(Icons.logout),
              label: Text(text.logOut),
            ),
          ],
        ),
      );
    },
  );
}

class ProfileAppBarAction extends StatelessWidget {
  const ProfileAppBarAction({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is! AuthAuthenticated) {
          return const SizedBox.shrink();
        }
        return IconButton(
          tooltip: AppStrings.of(context).profile,
          onPressed: () => showProfileSheet(context, state.user),
          icon: CircleAvatar(radius: 16, child: Text(state.user.initials)),
        );
      },
    );
  }
}
