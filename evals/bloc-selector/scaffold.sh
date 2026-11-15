#!/usr/bin/env bash
set -euo pipefail
bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../_shared/scaffold_app.sh"

mkdir -p lib/features/login/cubit lib/features/login/view
cat > lib/features/login/cubit/login_cubit.dart <<'DART'
import 'package:bloc/bloc.dart';

part 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit() : super(const LoginInitial());

  Future<void> submit() async {
    emit(const LoginLoading());
    await Future<void>.delayed(const Duration(seconds: 1));
    if (!isClosed) emit(const LoginSuccess());
  }
}
DART
cat > lib/features/login/cubit/login_state.dart <<'DART'
part of 'login_cubit.dart';

sealed class LoginState {
  const LoginState();
}

final class LoginInitial extends LoginState {
  const LoginInitial();
}

final class LoginLoading extends LoginState {
  const LoginLoading();
}

final class LoginSuccess extends LoginState {
  const LoginSuccess();
}
DART
cat > lib/features/login/view/login_view.dart <<'DART'
import 'package:app/features/login/cubit/login_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LoginView extends StatelessWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: FilledButton(
          key: const Key('login_submit'),
          onPressed: () => context.read<LoginCubit>().submit(),
          child: const Text('Sign in'),
        ),
      ),
    );
  }
}
DART
git add -A
git -c user.email=eval@fledge.test -c user.name=eval commit -qm "feat(login): view"
