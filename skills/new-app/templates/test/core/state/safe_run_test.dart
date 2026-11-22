import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{PACKAGE}}/core/state/safe_run.dart';

class _TestCubit extends Cubit<String> with SafeRun<String> {
  _TestCubit() : super('initial');

  Future<void> loadOk() => safeRun(
    '[_TestCubit.loadOk]',
    onError: (failure) => 'failure',
    () async {
      emit('loading');
      emit('done');
    },
  );

  Future<void> loadThenThrow() => safeRun(
    '[_TestCubit.loadThenThrow]',
    onError: (failure) => 'failure',
    () async {
      emit('loading');
      throw StateError('boom');
    },
  );

  Future<void> waitThenThrow(Future<void> gate) => safeRun(
    '[_TestCubit.waitThenThrow]',
    onError: (failure) => 'failure',
    () async {
      await gate;
      throw StateError('boom');
    },
  );
}

void main() {
  group('SafeRun', () {
    blocTest<_TestCubit, String>(
      'emits the body states when nothing throws',
      build: _TestCubit.new,
      act: (cubit) => cubit.loadOk(),
      expect: () => ['loading', 'done'],
    );

    blocTest<_TestCubit, String>(
      'emits the failure state when the body throws',
      build: _TestCubit.new,
      act: (cubit) => cubit.loadThenThrow(),
      expect: () => ['loading', 'failure'],
    );

    test('does not emit after the cubit is closed', () async {
      final cubit = _TestCubit();
      final gate = Completer<void>();
      final run = cubit.waitThenThrow(gate.future);

      await cubit.close();
      gate.complete();
      await run;

      expect(cubit.state, 'initial');
    });
  });
}
