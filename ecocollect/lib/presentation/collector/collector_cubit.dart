import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/collector_profile_repository.dart';
import '../../data/models/collector_profile.dart';

/// Aktif görevli profili; onboarding ve ayarlarda kullanılır.
class CollectorCubit extends Cubit<CollectorCubitState> {
  CollectorCubit(this._repo) : super(const CollectorCubitState());

  final CollectorProfileRepository _repo;

  Future<void> load() async {
    final profile = await _repo.getActive();
    if (isClosed) {
      return;
    }
    emit(CollectorCubitState(profile: profile, loading: false));
  }

  Future<void> create({
    required String fullName,
    required String collectionPoint,
  }) async {
    final profile = await _repo.create(
      fullName: fullName,
      collectionPoint: collectionPoint,
    );
    if (isClosed) {
      return;
    }
    emit(CollectorCubitState(profile: profile, loading: false));
  }

  Future<void> update({
    required String fullName,
    required String collectionPoint,
  }) async {
    final existing = state.profile;
    if (existing == null) {
      return;
    }
    existing
      ..fullName = fullName.trim()
      ..collectionPoint = collectionPoint.trim();
    await _repo.update(existing);
    if (isClosed) {
      return;
    }
    emit(CollectorCubitState(profile: existing, loading: false));
  }
}

class CollectorCubitState {
  const CollectorCubitState({this.profile, this.loading = true});

  final CollectorProfile? profile;
  final bool loading;

  CollectorCubitState copyWith({CollectorProfile? profile, bool? loading}) =>
      CollectorCubitState(
        profile: profile ?? this.profile,
        loading: loading ?? this.loading,
      );
}
