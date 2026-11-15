import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:{{PACKAGE}}/core/network/auth_interceptor.dart';
import 'package:{{PACKAGE}}/core/network/dio_client.dart';
import 'package:{{PACKAGE}}/core/storage/token_storage.dart';

final GetIt getIt = GetIt.instance;

/// Registers app-wide services. Cubits are not registered here: pages create
/// them with `BlocProvider(create: (_) => XCubit(getIt()))`.
void configureDependencies() {
  getIt
    ..registerLazySingleton(TokenStorage.new)
    ..registerLazySingleton(() => AuthInterceptor(storage: getIt()))
    ..registerLazySingleton<Dio>(() => createDio(authInterceptor: getIt()));

  // Feature repositories go below, one line each:
  // getIt.registerLazySingleton(() => AuthRepository(getIt()));
}
