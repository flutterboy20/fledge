import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:{{PACKAGE}}/core/debug/error_reporter.dart';
import 'package:{{PACKAGE}}/core/result/app_failure.dart';

/// Makes sure a cubit method can't leave the screen stuck on loading.
///
/// Repository calls already return a `Result`, but code around them can still
/// throw (a bad cast, a `!` on null, a plugin call). A Cubit doesn't catch
/// that: the error escapes to the global handler and the state never leaves
/// `loading`. `safeRun` catches it, reports it, and emits [onError]'s state.
///
/// ```dart
/// class ProfileCubit extends Cubit<ProfileState> with SafeRun<ProfileState> {
///   Future<void> load() => safeRun(
///     '[ProfileCubit.load]',
///     onError: ProfileState.failure,
///     () async {
///       appLog('[ProfileCubit.load] start');
///       emit(const ProfileState.loading());
///       final result = await _repository.me();
///       if (isClosed) return;
///       emit(switch (result) {
///         Success(:final value) => ProfileState.success(value),
///         Failure(:final failure) => ProfileState.failure(failure),
///       });
///     },
///   );
/// }
/// ```
mixin SafeRun<S> on Cubit<S> {
  /// Runs [body]. If it throws, reports the error as `[Class.method]` [tag]
  /// and emits `onError(UnknownFailure())`, unless the cubit is closed.
  @protected
  Future<void> safeRun(
    String tag,
    Future<void> Function() body, {
    required S Function(AppFailure failure) onError,
  }) async {
    try {
      await body();
    } on Object catch (e, s) {
      reportError(e, s, reason: '$tag threw outside a Result');
      if (!isClosed) emit(onError(const UnknownFailure()));
    }
  }
}
