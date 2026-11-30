import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tamagochi/core/clock/clock.dart';
import 'package:tamagochi/features/pet/domain/entities/care_action.dart';
import 'package:tamagochi/features/pet/domain/entities/life_stage.dart';
import 'package:tamagochi/features/pet/domain/entities/mood.dart';
import 'package:tamagochi/features/pet/domain/entities/pet_state.dart';
import 'package:tamagochi/features/pet/domain/repositories/pet_repository.dart';
import 'package:tamagochi/features/pet/presentation/bloc/pet_bloc.dart';
import 'package:tamagochi/features/pet/presentation/bloc/pet_event.dart';
import 'package:tamagochi/features/pet/presentation/bloc/pet_view_state.dart';

import '../../../helpers/fake_clock.dart';
import '../../../helpers/pet_state_fixtures.dart';

class MockPetRepository extends Mock implements PetRepository {}

/// Jam yang mengikuti waktu `fakeAsync`, jadi ticker dan `simulate` sinkron.
class _FakeAsyncClock implements Clock {
  _FakeAsyncClock(this._async, this._start);

  final FakeAsync _async;
  final DateTime _start;

  @override
  DateTime now() => _start.add(_async.elapsed);
}

void main() {
  late MockPetRepository repository;
  late FakeClock clock;
  late PetBloc bloc;

  setUpAll(() => registerFallbackValue(awakePet()));

  setUp(() {
    repository = MockPetRepository();
    clock = FakeClock(fixtureNow);
    when(() => repository.load()).thenAnswer((_) async => null);
    when(() => repository.save(any())).thenAnswer((_) async {});
    bloc = PetBloc(repository: repository, clock: clock);
  });

  tearDown(() async {
    if (!bloc.isClosed) await bloc.close();
  });

  blocTest<PetBloc, PetViewState>(
    'started with no save creates egg and saves it',
    build: () => bloc,
    act: (bloc) => bloc.add(const PetStarted()),
    expect: () => [
      isA<PetViewState>()
          .having((s) => s.pet!.stage, 'stage', LifeStage.egg)
          .having((s) => s.pet!.lastUpdated, 'lastUpdated', fixtureNow)
          .having((s) => s.mood, 'mood', Mood.neutral),
    ],
    verify: (_) {
      verify(
        () => repository.save(
          any(
            that: isA<PetState>().having(
              (p) => p.stage,
              'stage',
              LifeStage.egg,
            ),
          ),
        ),
      ).called(1);
    },
  );

  blocTest<PetBloc, PetViewState>(
    'started with save simulates offline to now',
    setUp: () {
      when(() => repository.load()).thenAnswer(
        (_) async => awakePet().copyWith(
          bornAt: fixtureNow.subtract(const Duration(days: 3)),
          lastUpdated: fixtureNow.subtract(const Duration(days: 3)),
          lastCareAt: fixtureNow,
        ),
      );
    },
    build: () => bloc,
    act: (bloc) => bloc.add(const PetStarted()),
    expect: () => [
      isA<PetViewState>()
          .having((s) => s.pet!.lastUpdated, 'lastUpdated', fixtureNow)
          .having((s) => s.pet!.fullness, 'fullness', 10)
          .having((s) => s.pet!.happiness, 'happiness', 10),
    ],
    verify: (_) => verify(() => repository.save(any())).called(1),
  );

  blocTest<PetBloc, PetViewState>(
    'feed pressed simulates first then applies',
    build: () => bloc,
    seed: () => PetViewState(pet: awakePet()),
    act: (bloc) async {
      clock.advance(const Duration(hours: 2));
      bloc.add(const CareActionPressed(CareAction.feed));
    },
    expect: () => [
      isA<PetViewState>()
          .having((s) => s.pet!.fullness, 'fullness', closeTo(94, 0.001))
          .having(
            (s) => s.pet!.lastUpdated,
            'lastUpdated',
            fixtureNow.add(const Duration(hours: 2)),
          )
          .having((s) => s.reaction!.action, 'action', CareAction.feed)
          .having((s) => s.reaction!.accepted, 'accepted', isTrue)
          .having((s) => s.reaction!.seq, 'seq', 1),
    ],
  );

  blocTest<PetBloc, PetViewState>(
    'rejected action emits reaction accepted=false and does not save',
    build: () => bloc,
    seed: () => PetViewState(pet: awakePet(fullness: 100)),
    act: (bloc) => bloc.add(const CareActionPressed(CareAction.feed)),
    expect: () => [
      isA<PetViewState>()
          .having((s) => s.reaction!.accepted, 'accepted', isFalse)
          .having((s) => s.reaction!.seq, 'seq', 1)
          .having((s) => s.pet!.fullness, 'fullness', 100),
    ],
    verify: (_) => verifyNever(() => repository.save(any())),
  );

  blocTest<PetBloc, PetViewState>(
    'two rapid actions both applied',
    build: () => bloc,
    seed: () => PetViewState(pet: awakePet(fullness: 50, happiness: 50)),
    act: (bloc) {
      bloc.add(const CareActionPressed(CareAction.snack));
      bloc.add(const CareActionPressed(CareAction.snack));
    },
    expect: () => [
      isA<PetViewState>(),
      isA<PetViewState>()
          .having((s) => s.pet!.happiness, 'happiness', closeTo(80, 0.001))
          .having((s) => s.pet!.fullness, 'fullness', closeTo(70, 0.001))
          .having((s) => s.reaction!.seq, 'seq', 2),
    ],
    verify: (_) => verify(() => repository.save(any())).called(2),
  );

  test('ticker fires every 60s while resumed, stops after paused', () {
    fakeAsync((async) {
      // Dibuat di dalam zona fakeAsync: timer dan stream ikut dikendalikan.
      final bloc = PetBloc(
        repository: repository,
        clock: _FakeAsyncClock(async, fixtureNow),
      );
      final emissions = <PetViewState>[];
      bloc.stream.listen(emissions.add);

      bloc.add(const PetStarted());
      async.flushMicrotasks();
      expect(emissions, hasLength(1));
      expect(async.periodicTimerCount, 1);

      async.elapse(const Duration(minutes: 3));
      async.flushMicrotasks();
      expect(emissions, hasLength(4));

      bloc.add(const PetPaused());
      async.flushMicrotasks();
      expect(async.periodicTimerCount, 0);

      async.elapse(const Duration(minutes: 3));
      async.flushMicrotasks();
      expect(emissions, hasLength(4));
    }, initialTime: fixtureNow);
  });

  test('close cancels ticker', () {
    fakeAsync((async) {
      // Dibuat di dalam zona fakeAsync: timer dan stream ikut dikendalikan.
      final bloc = PetBloc(
        repository: repository,
        clock: _FakeAsyncClock(async, fixtureNow),
      );
      final emissions = <PetViewState>[];
      bloc.stream.listen(emissions.add);

      bloc.add(const PetStarted());
      async.flushMicrotasks();
      expect(async.periodicTimerCount, 1);

      unawaited(bloc.close());
      async.flushMicrotasks();
      expect(bloc.isClosed, isTrue);
      expect(async.periodicTimerCount, 0);

      async.elapse(const Duration(minutes: 3));
      async.flushMicrotasks();
      expect(emissions, hasLength(1));
    }, initialTime: fixtureNow);
  });

  blocTest<PetBloc, PetViewState>(
    'paused saves state',
    build: () => bloc,
    seed: () => PetViewState(pet: awakePet()),
    act: (bloc) => bloc.add(const PetPaused()),
    expect: () => <PetViewState>[],
    verify: (_) => verify(() => repository.save(any())).called(1),
  );

  blocTest<PetBloc, PetViewState>(
    'pickUp clears vacation and saves',
    build: () => bloc,
    seed: () => PetViewState(pet: awakePet().copyWith(onVacation: true)),
    act: (bloc) => bloc.add(const PickUpPressed()),
    expect: () => [
      isA<PetViewState>()
          .having((s) => s.pet!.onVacation, 'onVacation', isFalse)
          .having((s) => s.pet!.fullness, 'fullness', 50)
          .having((s) => s.pet!.happiness, 'happiness', 50),
    ],
    verify: (_) => verify(() => repository.save(any())).called(1),
  );

  blocTest<PetBloc, PetViewState>(
    'revealSeen clears pendingReveal',
    build: () => bloc,
    seed: () => PetViewState(pet: awakePet().copyWith(pendingReveal: true)),
    act: (bloc) => bloc.add(const RevealSeen()),
    expect: () => [
      isA<PetViewState>().having(
        (s) => s.pet!.pendingReveal,
        'pendingReveal',
        isFalse,
      ),
    ],
  );
}
