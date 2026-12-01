# Przegląd kodu — 29 października 2026

Poprawki zapisano w `/Users/aleksandramulewicz/health_tracker_ui`. Katalog `/Users/aleksandramulewicz/Downloads/health_tracker_ui` zawierał jedynie artefakty kompilacji.

## Naprawione problemy

- Tygodniowe kalorie zawierały również wartości FLIGHTS_CLIMBED. Agregacja filtruje teraz wyłącznie ACTIVE_ENERGY_BURNED.
- Odczyty `Platform.isIOS` mogły rzucać UnsupportedError w przeglądarce. Zastąpiono je sprawdzeniem `kIsWeb` i platformy Fluttera.
- Początkowa trasa `/home` tworzyła także trasę `/`, czyli dwa ekrany bramki logowania. Aplikacja zaczyna teraz od jednej bramki.
- Bramka logowania nie wiązała ustawień z kontem. Powiązanie profilu i ustawień reaguje teraz na zmianę użytkownika, obsługuje błąd odczytu i umożliwia ponowienie.
- Starsze odczyty profilu i stanu logowania mogły nadpisywać nowszy stan po zmianie konta. Dodano kontrolę wersji operacji oraz przypisanie zapisu do właściwego identyfikatora konta.
- Odtwarzanie ustawień aplikacji i modułów kalendarza mogło kolidować z pierwszym zapisem. Operacje czekają na zakończenie inicjalizacji.
- Operacje asynchroniczne mogły wywoływać powiadomienia po `dispose`. Wspólna klasa bazowa chroni powiadomienia, a timery i subskrypcje są zwalniane przez ich właścicieli.
- Uszkodzone dane kalendarza mogły przerwać inicjalizację lub pozostawić częściowo odtworzony stan. Dane są najpierw dekodowane i weryfikowane, a interfejs pokazuje błąd odczytu. Odrzucono m.in. zerową długość cyklu.
- Liczenie dni cyklu i dni tygodnia w danych zdrowotnych uwzględnia kalendarzowe daty zamiast zakładać, że każda lokalna doba ma 24 godziny.
- Dodanie wydarzenia przed zakończeniem inicjalizacji nie gubi już zapisanych wydarzeń.
- Timer Focus Flora korzysta z czasu zakończenia sesji; opóźnione wywołania timera nie wydłużają jej. Zakończenie następuje przy osiągnięciu zera. Częściowa minuta nie jest liczona jako pełna.
- Statystyki skupienia, seria dni i odkrycia z ostatniego tygodnia wynikają z dat ukończonych sesji. Są odświeżane także po zmianie daty, z pamięcią wyniku obliczeń.
- Polecenia wydane podczas odtwarzania Focus Flora są wykonywane po jego zakończeniu, aby zachować poprzednie sesje.
- Trening mierzy czas przez Stopwatch i obsługuje pauzę oraz błąd zapisu z możliwością ponowienia.
- Logowanie i onboarding chronią przed wielokrotnym wysłaniem. Onboarding pobiera dane formularza przed operacjami asynchronicznymi i obsługuje błędy zapisu.
- Dane pogodowe są sprawdzane przed indeksowaniem tablic: struktura, typy, liczba elementów i skończone wartości liczbowe. Dodano limit czasu lokalizacji i zwalnianie klienta HTTP utworzonego przez serwis. Wstrzyknięty klient pozostaje własnością wywołującego.
- Ręczne metryki zdrowotne odrzucają ujemne i nieskończone wartości; cele muszą być dodatnie. Reset dnia usuwa także historię wypitej wody.
- Android ma teraz wymagane uprawnienie INTERNET i lokalizację przybliżoną dla pogody. macOS ma uprawnienie klienta sieciowego w obu konfiguracjach.
- README opisuje aktualny projekt i nie zaleca ponownego generowania istniejących katalogów platform.

## Weryfikacja

Środowisko: Flutter 3.47.6, Dart 3.13.5.

- `dart format --output=none --set-exit-if-changed lib test`: 33 pliki, bez wymaganych zmian.
- `flutter analyze --no-pub`: No issues found.
- `TZ=Europe/Warsaw flutter test --no-pub --coverage`: 30 testów zaliczonych; przed zmianami było 8 testów. Dodano 22 testy regresji.
- Pomiar `coverage/lcov.info`: 1689 z 7262 instrumentowanych linii, czyli 23,3%. To nie jest deklaracja pełnego pokrycia projektu.
- `flutter build web --no-pub`: sukces, także próba kompilacji Wasm wykonana przez narzędzia Fluttera.
- `flutter build ios --simulator --debug --no-pub`: sukces, `build/ios/iphonesimulator/Runner.app`.

## Granice weryfikacji i istniejące ograniczenia

Nie wykonano testów na fizycznym iPhonie ani testów integracyjnych z rzeczywistym kontem Firebase, Apple Health i systemowymi zgodami lokalizacji. Nie sprawdzano kompilacji Androida ani macOS. Pomyślne testy i kompilacja nie dowodzą braku wszystkich błędów ani poprawności każdego układu na każdym ekranie.

Konfiguracja Firebase jest dołączona dla iOS; pozostałe platformy wymagają własnej konfiguracji przed uruchomieniem logowania. Kompilacja web sprawdza budowanie aplikacji, a nie jej uruchomienie z Firebase.

Profil i ustawienia aplikacji są rozdzielone według identyfikatora konta. Kalendarz, Focus Flora i moduły kalendarza nadal korzystają z magazynu lokalnego dla urządzenia. Nie wprowadzano automatycznej migracji tych danych do kont, ponieważ istniejące rekordy nie wskazują ich właściciela. SharedPreferences nie jest magazynem szyfrowanym. Rozdzielenie tych danych i szyfrowanie wymagają osobnego projektu migracji i decyzji dotyczącej dotychczasowych danych.

Usunięcie lokalnych danych nie usuwa konta Firebase. Ta funkcja czyści SharedPreferences i wylogowuje użytkownika.

## Dokumentacja zastosowana podczas przeglądu

Zalecenia architektury potraktowano jako wskazówki dopasowane do istniejącej aplikacji, bez wymiany całego zarządzania stanem.

- [Zalecenia architektury Flutter](https://docs.flutter.dev/app-architecture/recommendations) — warstwy, odpowiedzialności, przepływ danych i testowalność.
- [Testowanie aplikacji Flutter](https://docs.flutter.dev/testing/overview) — testy jednostkowe, widgetowe i granice testów integracyjnych.
- [ChangeNotifier.dispose](https://api.flutter.dev/flutter/foundation/ChangeNotifier/dispose.html) — cykl życia i zwalnianie zasobów.
- [BuildContext.mounted](https://api.flutter.dev/flutter/widgets/BuildContext/mounted.html) — dostęp do kontekstu po operacjach asynchronicznych.
- [MaterialApp.initialRoute](https://api.flutter.dev/flutter/material/MaterialApp/initialRoute.html) — tworzenie początkowego stosu tras.
- [Flutter Web FAQ](https://docs.flutter.dev/platform-integration/web/faq) — ograniczenia dart:io i Platform.isXYZ.
- [Pobieranie danych z sieci](https://docs.flutter.dev/cookbook/networking/fetch-data) — HTTP, weryfikacja odpowiedzi i uprawnienia platform.
- [Dokumentacja geolocator](https://pub.dev/packages/geolocator) — wymagane uprawnienia lokalizacji.
