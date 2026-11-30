import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/clock/clock.dart';
import '../../domain/entities/pet_state.dart';
import '../../domain/repositories/pet_repository.dart';
import '../../domain/simulation/apply_action.dart';
import '../../domain/simulation/mood_resolver.dart';
import '../../domain/simulation/simulate.dart';
import 'pet_event.dart';
import 'pet_view_state.dart';

/// Menjembatani domain murni dengan penyimpanan dan ticker.
///
/// Urutan tiap event sengaja: hitung state baru dari [state] secara sinkron,
/// `emit`, baru `await repository.save()`. Dengan begitu dua event yang datang
/// beruntun sama-sama membaca state terbaru (Review Focus 1).
class PetBloc extends Bloc<PetEvent, PetViewState> {
  PetBloc({
    required this._repository,
    required this._clock,
    this._tickInterval = const Duration(minutes: 1),
  }) : super(const PetViewState()) {
    on<PetStarted>(_onStarted);
    on<PetTicked>(_onTicked);
    on<PetResumed>(_onResumed);
    on<PetPaused>(_onPaused);
    on<CareActionPressed>(_onCareActionPressed);
    on<PickUpPressed>(_onPickUpPressed);
    on<RevealSeen>(_onRevealSeen);
  }

  final PetRepository _repository;
  final Clock _clock;
  final Duration _tickInterval;
  StreamSubscription<void>? _ticker;

  @override
  Future<void> close() {
    _ticker?.cancel();
    _ticker = null;
    return super.close();
  }

  Future<void> _onStarted(PetStarted event, Emitter<PetViewState> emit) async {
    final now = _clock.now();
    final saved = await _repository.load();
    final pet = saved == null
        ? PetState.newEgg(now)
        : simulate(saved, from: saved.lastUpdated, to: now, offline: true);

    _startTicker();
    // Emit dulu supaya event berikutnya membaca state ini, simpan menyusul.
    emit(_view(pet, now));
    await _repository.save(pet);
  }

  Future<void> _onTicked(PetTicked event, Emitter<PetViewState> emit) async {
    final pet = state.pet;
    if (pet == null) return;

    final now = _clock.now();
    final next = simulate(pet, from: pet.lastUpdated, to: now);
    emit(_view(next, now));
    await _repository.save(next);
  }

  Future<void> _onResumed(PetResumed event, Emitter<PetViewState> emit) async {
    final pet = state.pet;
    if (pet == null) return;

    final now = _clock.now();
    // K1: kembali dari latar belakang diperlakukan seperti membuka app.
    final next = simulate(pet, from: pet.lastUpdated, to: now, offline: true);
    _startTicker();
    emit(_view(next, now));
    await _repository.save(next);
  }

  Future<void> _onPaused(PetPaused event, Emitter<PetViewState> emit) async {
    _ticker?.cancel();
    _ticker = null;

    final pet = state.pet;
    if (pet == null) return;
    // Tanpa simulate: catch-up offline terjadi saat resume.
    await _repository.save(pet);
  }

  Future<void> _onCareActionPressed(
    CareActionPressed event,
    Emitter<PetViewState> emit,
  ) async {
    final pet = state.pet;
    if (pet == null) return;

    final now = _clock.now();
    final simulated = simulate(pet, from: pet.lastUpdated, to: now);
    final result = applyAction(simulated, event.action, now);

    emit(
      _view(
        result.state,
        now,
        reaction: PetReaction(
          action: event.action,
          accepted: result.accepted,
          seq: (state.reaction?.seq ?? 0) + 1,
        ),
      ),
    );
    if (result.accepted) await _repository.save(result.state);
  }

  Future<void> _onPickUpPressed(
    PickUpPressed event,
    Emitter<PetViewState> emit,
  ) async {
    final pet = state.pet;
    if (pet == null) return;

    final now = _clock.now();
    final next = pickUp(simulate(pet, from: pet.lastUpdated, to: now), now);
    emit(_view(next, now));
    await _repository.save(next);
  }

  Future<void> _onRevealSeen(
    RevealSeen event,
    Emitter<PetViewState> emit,
  ) async {
    final pet = state.pet;
    if (pet == null) return;

    final next = pet.copyWith(pendingReveal: false);
    emit(_view(next, _clock.now()));
    await _repository.save(next);
  }

  PetViewState _view(PetState pet, DateTime now, {PetReaction? reaction}) {
    return PetViewState(
      pet: pet,
      mood: resolveMood(pet, now),
      needed: neededActions(pet, now),
      reaction: reaction,
    );
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Stream<void>.periodic(_tickInterval).listen((_) {
      add(const PetTicked());
    });
  }
}
