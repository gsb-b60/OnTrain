import 'package:ontrain/model/error.dart';

/// Outcome of a repository call.
///
/// A `null` payload is not a failure. Repositories legitimately return
/// [Result.success] with `null` for `void` writes (`update`, `delete`, RPCs
/// that return nothing) and for optional lookups ("no row for this booking").
/// Success is therefore decided by [error] alone; requiring a non-null payload
/// made every `Result<void>` take the error branch.
class Result<T> {
  final T? data;
  final RepoError? error;

  Result({this.data, this.error});

  Result.success(this.data) : error = null;
  Result.failure(this.error) : data = null;

  bool get isSuccess => error == null;
  bool get isError => error != null;
}
