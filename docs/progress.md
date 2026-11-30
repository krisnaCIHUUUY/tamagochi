# Progress — TamaFlutter v1

Rencana: `docs/superpowers/plans/2026-11-19-tamaflutter-v1.md` · Keputusan: `docs/keputusan-teknis.md` · Branch: `develop`

| Fase | Task | Status | Commit |
| --- | --- | --- | --- |
| 0 | 1. Dependensi, scaffold, buang template counter | ✅ Selesai, diverifikasi user | `0ec5f48` |
| 1 | 2. Clock + FakeClock | ✅ Selesai, diverifikasi user | `2a66921` |
| 1 | 3. Enum, GameRules, SleepSchedule, CareStyle, PetState | ✅ Selesai, diverifikasi user | `6c7607b` |
| 1 | 4. SleepSchedule.isAsleepAt | ✅ Selesai, diverifikasi user | `ae35c53` |
| 1 | 5. `simulate` inti | ✅ Selesai, diverifikasi user | `b80c7ca` |
| 1 | 6. Kotoran + lampu + transisi bangun | ✅ Selesai, diverifikasi user | `66caf1e` |
| 1 | 7. Aturan sakit | ✅ Selesai, diverifikasi user | `50b3a72` |
| 1 | 8. Murung, liburan, batas offline | ✅ Selesai, diverifikasi user | `c64189e` |
| 1 | 9. `applyAction`: Makan, Camilan, Main | ✅ Selesai, diverifikasi user | `1f594a7` |
| 1 | 10. Bersihkan, Obat, Lampu, kedekatan, `pickUp` | ✅ Selesai, diverifikasi user | `021126b` |
| 1 | 11. Tahap hidup + gaya perawatan | ✅ Selesai, diverifikasi user | `03b4c97` |
| 1 | 12. Evolusi | ✅ Selesai, diverifikasi user | `c0b8b3b` |
| 1 | 13. Mood + aksi yang dibutuhkan | ✅ Selesai, diverifikasi user | `084057a` |
| 1 | 14. Determinisme + benchmark (gerbang Fase 1) | ✅ Selesai, di-commit user | `d9cccd3` |
| 2 | 15. Envelope simpanan + migrasi | ✅ Selesai, diverifikasi user | `80917c6` |
| 2 | 16. `PetRepositoryImpl` (tulis atomik) | ✅ Selesai, diverifikasi user | `322d86e` |
| 2 | 17. `PetViewState` + `PetEvent` | ✅ Selesai, menunggu verifikasi user | `13aac34` |
| 2 | 18. `PetBloc` | ✅ Selesai, menunggu verifikasi user | — |
| 2 | 19. DI + lifecycle + wiring | Belum | — |
| 3 | 20–25. UI statis, painter, debug clock | Belum | — |
| 4 | 26–29. Animasi, evolusi, verifikasi HP | Belum | — |

## Task 1 — Fondasi proyek (2026-11-19)

- Paket PRD terpasang: `flutter_bloc`, `freezed_annotation`, `json_annotation`, `get_it`, `path_provider`, `google_fonts ^9.0.0` (D2); dev: `build_runner`, `freezed`, `json_serializable`, `bloc_test`, `mocktail`, `fake_async`.
- Template counter dihapus; `lib/app.dart` berisi `TamaApp` minimal; `lib/main.dart` menjalankannya.
- `test/widget_test.dart` → test `app boots` (RED dulu, lalu GREEN).
- Font dibundel di `assets/fonts/`: `Fredoka-SemiBold`, `Lexend-Regular`, `Lexend-SemiBold` + `*-OFL.txt`; lisensi didaftarkan di `main()` (D1).
- Verifikasi: `flutter analyze` bersih, `flutter test` 1/1 lulus, `build_runner` OK, font ada di `build/flutter_assets`.
- Catatan terbuka: pendaftaran lisensi di `main()` belum dites; `allowRuntimeFetching = false` dikerjakan di Task 20.

## Task 2 — Clock + FakeClock (2026-11-19)

- `lib/core/clock/clock.dart`: `abstract class Clock { DateTime now(); }` (ADR-2).
- `lib/core/clock/system_clock.dart`: `SystemClock` (const) → `DateTime.now()`.
- `test/helpers/fake_clock.dart`: `FakeClock(DateTime start)` dengan `now()`, `advance(Duration)`, `set(DateTime)`.
- `test/core/clock/fake_clock_test.dart`: `advance moves now forward` (RED dulu, lalu GREEN).
- Verifikasi: `flutter test` 2/2 lulus, `flutter analyze` bersih, `dart format` dijalankan.

## Task 3 — Entitas domain + GameRules (2026-11-19)

- Enum di file terpisah (D3): `life_stage.dart`, `mood.dart`, `care_action.dart`, `pet_character.dart` di `features/pet/domain/entities/`.
- `rules/game_rules.dart`: semua angka PRD + K1–K12 (D4) sebagai `static const`.
- Entitas freezed + JSON: `SleepSchedule` (default 21→7), `CareStyle` (5 penghitung), `PetState` (field sesuai rencana, `PetState.newEgg(now)`, extension `ageYears(now)`). `PetState` memakai `explicitToJson` agar objek bersarang ikut ter-serialisasi.
- Fixture `test/helpers/pet_state_fixtures.dart`: `fixtureNow` (2026-01-05 10.00) dan `awakePet({fullness, happiness, stage = child})`.
- Test `pet_state_test.dart`: `newEgg has defaults`, `json round-trip keeps every field`, `ageYears counts whole real days since birth` (RED dulu, lalu GREEN).
- Verifikasi: `flutter test` 5/5 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.
- Ditunda: extension `isAsleepAt(now)` dikerjakan di Task 4 (butuh `SleepSchedule.isAsleepAt`); fixture `childPet` tidak dibuat karena `awakePet()` sudah tahap Anak.

## Task 4 — SleepSchedule.isAsleepAt (2026-11-20)

- `SleepSchedule.isAsleepAt(t)` memakai `t.toLocal().hour`; mendukung jadwal yang melewati tengah malam (21→7) maupun tidak (13→15). Ditambah `const SleepSchedule._()` (syarat freezed untuk method).
- Extension `PetStateAge` diganti nama menjadi `PetStateTime` dan mendapat `isAsleepAt(now)` (tunda dari Task 3).
- Test `sleep_schedule_test.dart`: 5 batas jadwal default, 2 batas jadwal 13→15, `isAsleepAt uses local time` (Review Focus 3), dan `PetState.isAsleepAt` (RED dulu, lalu GREEN).
- Verifikasi: `flutter test` 14/14 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 5 — `simulate` inti (2026-11-20, Mode belajar: implementasi ditulis user)

- `simulation/simulate.dart`: loop per menit (K2), langkah terakhir boleh < 1 menit sehingga `lastUpdated == to`. Variabel lokal di dalam loop, `copyWith` sekali di akhir (persiapan benchmark Task 14).
- Aturan: jam mundur → `state` dikembalikan apa adanya; meter turun hanya saat bangun; pengali tahap (telur 0, bayi 2×, lainnya 1×); clamp 0–100; telur menetas setelah `eggDuration`, `stageStartedAt` dimajukan tepat 5 menit.
- Parameter `offline` sudah ada di signature, baru dipakai di Task 8 (K1).
- Test `simulate_test.dart` (8): awake 2 jam, rentang tidur penuh, jam mundur (`same`), melewati jam tidur, bayi 2×, telur menetas, langkah parsial 90 detik, clamp 0 (RED dulu, lalu GREEN).
- Review: early-return `onVacation` dihapus (bertentangan dengan K10, dikerjakan di Task 8), stub fungsi task lain dihapus, import diganti relatif.
- Verifikasi: `flutter test` 22/22 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 6 — Kotoran, lampu, transisi bangun (2026-11-20, Mode belajar: ditulis Claude lalu dijelaskan)

- Loop `simulate` menghitung `asleep` sekali per langkah dan mengingat `wasAsleep`; nilai awalnya diambil 1 µs sebelum `from` agar transisi tepat di `from` (mis. mulai 21.00) tetap terdeteksi.
- Lampu (K12): saat baru tertidur `lightsOnAllSleep = lightsOn`; saat baru bangun senang −10 bila lampu menyala sepanjang tidur, lalu lampu dinyalakan dan flag direset.
- Kotoran (K9): jadwal di `poopDueAt` yang sudah lewat diproses di menit bangun; jumlah dibatasi `maxPoop` (kelebihan dibuang), `firstPoopAt` diisi waktu kotoran pertama **muncul** (07.00 bila jatuh tempo saat tidur), tidak ditimpa bila sudah ada.
- `poopDueAt` disalin (`[...state.poopDueAt]`) karena list freezed tidak bisa diubah.
- Test `simulate_poop_lights_test.dart` (5): muncul 3 jam setelah makan, jatuh tempo saat tidur muncul saat bangun, batas 4, lampu menyala semalam −10, lampu mati tanpa penalti (RED dulu, lalu GREEN).
- Verifikasi: `flutter test` 27/27 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 7 — Aturan sakit (2026-11-20, Mode belajar: ditulis Claude lalu dijelaskan)

- Loop `simulate` mengisi `zeroNeedFor` (kenyang atau senang 0) dan `heavyPoopFor` (kotoran ≥ 3), dihitung setelah peluruhan + clamp di langkah yang sama.
- Sakit bila `zeroNeedFor > 60 menit` (ketat, sesuai "> 60 menit") atau `heavyPoopFor >= 2 jam` ("selama 2 jam"). Sakit karena camilan menyusul di Task 9.
- D5: timer hanya berjalan saat bangun; saat tidur berhenti tanpa reset.
- D6: saat jadi sakit kedua timer direset ke 0 dan tidak bertambah selama sakit.
- Test `simulate_sickness_test.dart` (8): 61 vs 59 menit kenyang 0, senang 0, 3 kotoran 2 jam, 2 kotoran 10 jam, reset timer, D5, D6 (RED 6/8 dulu, lalu GREEN).
- Verifikasi: `flutter test` 35/35 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 8 — Murung, liburan, batas catch-up offline (2026-11-20, Mode belajar: ditulis Claude lalu dijelaskan)

- Murung: `lowBothFor` bertambah saat kenyang **dan** senang ≤ 20, reset bila salah satu > 20; `isMoody` bila ≥ 6 jam. D7: hanya saat bangun.
- Liburan: `onVacation` bila `t − lastCareAt ≥ 48 jam` (jam dinding, termasuk tidur), dicek setelah waktu maju sehingga tepat 48 jam sudah liburan.
- K10: selama liburan seluruh blok perawatan (lampu, kotoran, peluruhan, timer sakit dan murung) dilewati; waktu, `wasAsleep`, tahap, dan menetas tetap berjalan.
- K1: bila `offline`, batas bawah meter = `min(nilai awal, 10)`; meter yang sudah < 10 tidak dinaikkan dan tidak diturunkan. Berlaku juga untuk penalti lampu.
- Test `simulate_moody_vacation_test.dart` (11): murung 6 jam vs 5j59m, reset timer, D7, liburan 48 jam vs 47j59m, liburan membekukan, tahap tetap maju, batas offline 3 hari, meter < 10, online bisa 0, PRD P0-6 30 hari (RED 7/11 dulu, lalu GREEN).
- Verifikasi: `flutter test` 46/46 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 9 — `applyAction`: Makan, Camilan, Main (2026-11-20, Mode belajar: implementasi ditulis user)

- D8: signature ikut rencana, `ActionResult applyAction(...)` dengan `typedef ActionResult = ({PetState state, bool accepted})`; `resolveMood(state, now)` untuk Task 13. Blok "Fungsi murni" di `CLAUDE.md` disesuaikan.
- `simulation/apply_action.dart`: fungsi lokal `reject()` (state asli, `accepted: false`) dan `accept(next)` (mengisi `lastCareAt = now`).
- Makan: ditolak bila kenyang 100 atau sakit; kenyang +30 (maks 100), berat +5, jadwal kotoran `now + 3 jam`, murung dan `lowBothFor` direset.
- Main: ditolak bila tidur, sakit, atau murung; senang +20 (maks 100), berat −5 (min 10).
- Camilan: tidak pernah ditolak; senang +15, kenyang +10, berat +10; `recentSnacks` hanya menyimpan camilan dalam `GameRules.snackWindow` (1 jam, konstanta baru); > 5 → sakit dan timer sakit direset (D6).
- Bersihkan, Obat, Lampu sementara selalu ditolak (Task 10).
- Review: file dipindah dari `rules/` ke `simulation/`; `accept()` belum mengisi `lastCareAt` (ditangkap test) lalu diperbaiki; import dirapikan; `if` diberi kurung kurawal.
- Test `apply_action_test.dart` (14). Verifikasi: `flutter test` 60/60 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 10 — Bersihkan, Obat, Lampu, kedekatan, `pickUp` (2026-11-20, Mode belajar: ditulis Claude lalu dijelaskan)

- K10: semua aksi ditolak saat `onVacation` (dicek sebelum `switch`).
- Bersihkan: ditolak bila kotoran 0; kotoran 0 dan `firstPoopAt = null`.
- Obat: ditolak bila tidak sakit; dosis ke-2 menyembuhkan dan mereset `medicineDoses`.
- Lampu (K12): tidak pernah ditolak (kecuali liburan); mematikan lampu saat tidur mengosongkan `lightsOnAllSleep`.
- Kedekatan (K7): `accept(next, needed:)` menambah `bondPerNeededAction`; dibutuhkan = makan saat kenyang < 50, main saat senang < 50, bersihkan, obat, lampu dimatikan saat tidur. Camilan +0.
- `pickUp(state, now)`: hanya bila liburan (selain itu state asli); meter 50, kotoran dan jadwal kotoran dikosongkan, sehat, tidak murung, timer direset, `lastCareAt = now`.
- Test `apply_action_care_test.dart` (16), termasuk `lastCareAt` untuk semua aksi. Verifikasi: `flutter test` 76/76 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 11 — Tahap hidup + penghitung gaya perawatan (2026-11-20, Mode belajar: implementasi ditulis user)

- `simulate`: `switch (stage)` memberi durasi tahap (dewasa = `null`); bila tercapai, naik ke `LifeStage.values[index + 1]` dan `stageStartedAt` maju tepat sebesar durasi. Berjalan di luar blok liburan (K10).
- `simulate`: `neglectMinutes` (variabel lokal, `copyWith` sekali di akhir) bertambah per menit penuh sejak tahap Anak bila liburan, atau bangun dengan kenyang/senang ≤ 20 (K6). Shortcut: langkah < 1 menit tidak dihitung.
- `applyAction`: sejak tahap Anak, Main → `plays`, Camilan → `snacks`, Makan → `balancedActions` (K3), Bersihkan ≤ 1 jam sejak kotoran pertama → `timelyCleans` (K6).
- Review: nama variabel diganti ke bahasa Inggris (`neglected`, `stageDuration`), import `life_stage` dibuat relatif, komentar shortcut ditambahkan.
- Test `life_stage_test.dart` (13): batas tiap tahap ±1 menit, `stageStartedAt`, penghitung aksi, bersih tepat waktu, menit terlantar (RED 8/13 dulu, lalu GREEN).
- Verifikasi: `flutter test` 89/89 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 12 — Evolusi (2026-11-21, Mode belajar: ditulis Claude lalu dijelaskan)

- D9: K3 membuat Si Rapi mustahil (`timelyCleans ≤ balancedActions`). `balancedActions` dihapus dari `CareStyle`, `applyAction`, dan test; skor tinggal 4 (main, camilan, bersih tepat waktu, menit terlantar ÷ 60). Si Seimbang = tidak ada yang unggul.
- D10: unggul harus ketat > 20% (PRD), jadi 12 lawan 10 → Si Seimbang.
- `simulation/evolution.dart`: `chooseCharacter(CareStyle)` mengurutkan 4 skor (record `(PetCharacter, int)`), menang bila `top > second × 1,2`.
- `simulate`: di akhir tahap Anak dan Remaja → `character = chooseCharacter(...)`, `careStyle` direset, `pendingReveal = true` (K5: evolusi kedua boleh mengganti karakter). Bayi → Anak bukan evolusi.
- Test `evolution_test.dart` (16): 8 `chooseCharacter`, 3 evolusi di `simulate`, 5 skenario PRD P0-5 (telur → dewasa, simulasi per jam + rutinitas perawatan) untuk kelima karakter.
- Verifikasi: `flutter test` 105/105 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 13 — Mood + aksi yang dibutuhkan (2026-11-21, Mode belajar: ditulis Claude lalu dijelaskan)

- `simulation/mood_resolver.dart`: `resolveMood(state, now)` (D8) dengan prioritas K11 tidur > sakit > murung > lapar (kenyang ≤ 30) > senang (senang ≥ 70) > biasa; telur selalu biasa.
- `neededActions(state, now)` (D11): aksi dibutuhkan = diterima `applyAction` **dan** menambah kedekatan (K7), urutan Obat > Lampu > Bersihkan > Makan > Main, maks. `GameRules.maxAttention` (2). `where` + `take` lazy, jadi berhenti setelah 2 ketemu.
- Test `mood_resolver_test.dart` (14): urutan prioritas mood dan batas 30/70, telur, Obat lebih dulu dan Makan tidak disarankan saat sakit, batas 2, Main, Lampu saat tidur, sehat, liburan (RED dulu, lalu GREEN).
- Verifikasi: `flutter test` 119/119 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 14 — Determinisme + benchmark, gerbang Fase 1 (2026-11-21, Mode belajar: ditulis Claude lalu dijelaskan)

- Test `simulate_benchmark_test.dart`: `same input same output (7 days)` dan `30 days offline finishes in < 50 ms`.
- Benchmark per menit gagal (~460 ms). Profiling: pembuatan `DateTime` lokal ~10 µs per kali (`.add`/`toLocal`), bukan aturan game.
- D12: `simulate` ditulis ulang **per kejadian** (pilihan user). Segmen berakhir di kejadian terdekat: tidur/bangun, kotoran, tahap, liburan, meter mencapai 0/20, timer mencapai ambang. Helper privat `_nextSleepChange`, `_reachTime`, `_stageDuration`.
- Semua 119 test lama lulus tanpa diubah; benchmark ≈ 36 ms (dingin) / 14 ms (panas).
- Coverage `lib/features/pet/domain/` 100% (204/204 baris tulisan tangan; 289/289 termasuk generated).
- `CLAUDE.md`: keputusan terbuka "per menit vs per kejadian" ditutup (D12), status fase diperbarui.
- Verifikasi: `flutter test` 121/121 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 15 — Envelope simpanan + migrasi (2026-11-24)

- `data/models/pet_save_file.dart`: `currentSchemaVersion = 1`, `encodeSave`, `decodeSave`, `migrate` (v1 = identitas, menerima seluruh envelope `{schemaVersion, pet}`).
- D13: `UtcDateTimeConverter` di `domain/entities/`, dipasang di `PetState`; semua `DateTime` disimpan UTC dan dibaca kembali sebagai waktu lokal.
- D14: versi tidak dikenal, `pet` hilang, field hilang/salah tipe, enum asing, atau tanggal rusak → `FormatException`.
- D15: `CareStyle.neglectMinutes` (int) diganti `neglectedFor` (`Duration`); shortcut pembulatan di `simulate` dihapus.
- Test baru (12): `pet_save_file_test.dart` (10), D13 di `pet_state_test.dart`, D15 (120 panggilan × 30 detik = 1 jam) di `life_stage_test.dart`. Test lama yang memakai `neglectMinutes` disesuaikan namanya.
- Verifikasi: `flutter test` 133/133 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 16 — `PetRepositoryImpl`, tulis atomik (2026-11-24)

- `domain/repositories/pet_repository.dart`: `abstract class PetRepository` (`load`, `save`).
- `data/repositories/pet_repository_impl.dart`: `save` menulis `pet.json.tmp` (`flush: true`) lalu `rename` ke `pet.json`; semua `save` antre lewat `_lastSave`, dan save yang gagal tidak memutus antrean.
- `load`: tidak ada file → `null`; isi rusak (JSON terpotong, kosong, bukan objek, UTF-8 rusak, versi baru) → di-rename ke `pet.json.corrupt` (D16) lalu `null`. Error I/O lain diteruskan ke pemanggil.
- Test `pet_repository_impl_test.dart` (13). Cek mutasi: tanpa antrean dan tanpa `catchError` test gagal.
- Verifikasi: `flutter test` 146/146 lulus, `flutter analyze` bersih, domain tanpa `package:flutter`/`dart:io`.

## Task 17 — `PetViewState` + `PetEvent` (2026-11-24)

- `presentation/bloc/pet_event.dart`: `sealed class PetEvent` dengan 7 event `final`, semua `const` (`PetStarted`, `PetTicked`, `PetResumed`, `PetPaused`, `CareActionPressed`, `PickUpPressed`, `RevealSeen`).
- `presentation/bloc/pet_view_state.dart`: freezed `PetViewState` (`pet`, `mood`, `needed`, `reaction`) dan `PetReaction` (`action`, `accepted`, `seq`), tanpa JSON.
- Event tanpa `==` (sesuai rencana, bukan freezed): di test pakai `const` atau matcher `isA` / `any(that: ...)`.
- Tanpa test sendiri (sesuai rencana); diuji lewat Task 18.
- Verifikasi: `build_runner` OK, `flutter test` 146/146 lulus, `flutter analyze` bersih.

## Task 18 — `PetBloc` (2026-11-30)

- `presentation/bloc/pet_bloc.dart`: `PetBloc({required repository, required clock, tickInterval = 60 dtk})` dengan handler untuk ketujuh event; ticker `Stream<void>.periodic` disimpan di `_ticker` (bukan di state).
- Urutan tiap handler: `simulate` → hitung hasil → `emit` sinkron → **baru** `await repository.save()`. Aksi ditolak hanya mengemit reaksi `accepted: false` dan tidak menyimpan (Review Focus 1).
- Ticker dimulai di `PetStarted`/`PetResumed`, dibatalkan di `PetPaused` dan `close()`. `PetPaused` hanya menyimpan state apa adanya; catch-up offline terjadi saat resume.
- `PetStarted`/`PetResumed` memakai `simulate(..., offline: true)` (K1); ticker memakai `offline: false`.
- `PetReaction.seq` naik dari reaksi sebelumnya, jadi animasi terpicu ulang walau aksi dan hasilnya sama.
- Test `pet_bloc_test.dart` (10): telur baru + save; simpanan 3 hari lalu (meter 10, `lastUpdated` = now); makan setelah simulasi 2 jam (kenyang 94); aksi ditolak tidak menyimpan; dua camilan beruntun (+30 senang); ticker 3 menit → 3 emit lalu diam setelah pause; `close` menyisakan 0 timer periodik; pause menyimpan; `pickUp` membersihkan liburan; `RevealSeen` membersihkan `pendingReveal`.
- Catatan test: bloc dan timer dibuat di dalam zona `fakeAsync` supaya stream/timer ikut dikendalikan, dan jam test diturunkan dari `async.elapsed` agar ticker dan `simulate` sinkron (tanpa menambah paket `clock`).
- Verifikasi: `flutter test` 156/156 lulus, `flutter analyze` bersih.
