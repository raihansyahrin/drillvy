import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/sample_data_seeder.dart';
import 'sample_data_state.dart';

class SampleDataCubit extends Cubit<SampleDataState> {
  SampleDataCubit(this._seeder) : super(const SampleDataState());

  final SampleDataSeeder _seeder;

  Future<void> seed() async {
    if (state.status.isLoading) return;
    emit(const SampleDataState(status: SampleDataStatus.loading));
    try {
      await _seeder.seed();
      emit(const SampleDataState(status: SampleDataStatus.loaded));
    } catch (_) {
      emit(const SampleDataState(status: SampleDataStatus.error));
    }
  }

  Future<void> remove() async {
    if (state.status.isLoading) return;
    emit(const SampleDataState(status: SampleDataStatus.loading));
    try {
      await _seeder.removeAll();
      emit(const SampleDataState(status: SampleDataStatus.loaded));
    } catch (_) {
      emit(const SampleDataState(status: SampleDataStatus.error));
    }
  }
}
