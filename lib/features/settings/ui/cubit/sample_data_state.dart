import 'package:equatable/equatable.dart';

enum SampleDataStatus { initial, loading, loaded, empty, error }

extension SampleDataStatusX on SampleDataStatus {
  bool get isInitial => this == SampleDataStatus.initial;
  bool get isLoading => this == SampleDataStatus.loading;
  bool get isLoaded => this == SampleDataStatus.loaded;
  bool get isEmpty => this == SampleDataStatus.empty;
  bool get isError => this == SampleDataStatus.error;
}

class SampleDataState extends Equatable {
  const SampleDataState({this.status = SampleDataStatus.initial});

  final SampleDataStatus status;

  @override
  List<Object?> get props => [status];
}
