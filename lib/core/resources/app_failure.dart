import 'package:equatable/equatable.dart';

enum FailureCode {
  database,
  sensorUnavailable,
  photoTooLarge,
  photoPermissionDenied,
  notEditable,
  notFound,
  unknown,
}

class AppFailure extends Equatable {
  const AppFailure(this.code, [this.cause]);

  final FailureCode code;
  final Object? cause;

  @override
  List<Object?> get props => [code, cause];
}
