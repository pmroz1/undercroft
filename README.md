# Undercroft

Grywalny prototyp fantasy w Godocie 4.6.1, napisany w GDScript. Krótka kampania składa się z pięciu pięter, 14 sal i 18 przeciwników. Gra korzysta z perspektywy pierwszoosobowej, klawiatury i myszy. Cały interfejs jest po polsku.

![Kamienna Przełęcz](docs/miasto.png)

## Uruchomienie

- **Windows x64** — uruchom `build/Undercroft.exe`. Gra ma wbudowane zasoby. Do uruchomienia wersji EXE nie potrzeba edytora ani Pythona.
- **Edycja** — w tym katalogu uruchom `Edytor.cmd` lub zaimportuj `project.godot` do [Godota 4.6.1](https://godotengine.org/download/archive/4.6.1-stable/). Uruchom projekt przez **F5**. Edytor pokaże szkielet sceny, ponieważ skrypty tworzą świat, modele i menu w czasie działania.
- **Kopia samych źródeł** — katalogi `.tools/`, `.godot/` i wynik eksportu są lokalne. Po przeniesieniu źródeł otwórz projekt w Godocie, żeby zaimportować zasoby i odbudować listę klas.

## Pierwsza wyprawa

Idź prosto do turkusowej bramy, naciśnij **E** i wybierz Krypty pokutników. Namierz pierwszego strażnika klawiszem **Q**. Turkusowy łuk wskazuje twój kierunek, złoty pokazuje osłanianą stronę przeciwnika, a czerwony odlicza czas do jego uderzenia. Spróbuj wcisnąć prawy przycisk myszy, gdy czerwony łuk jest prawie pełny. Puść przycisk i uderz podczas ogłuszenia.

![Pojedynek w kryptach](docs/pojedynek.png)

| Sterowanie | Działanie |
| --- | --- |
| WASD, Shift, mysz | Ruch, sprint i obrót kamery |
| Q | Namierz przeciwnika lub wyłącz namierzenie |
| 1, 2, 3 lub kółko myszy | Zmień kierunek ataku i obrony na lewy, górny lub prawy |
| LPM | Krótkie kliknięcie wyprowadza zwykły cios. Przytrzymaj około pół sekundy, by przełamać gardę, jeśli masz dość wytrzymałości |
| PPM | Przytrzymaj po właściwej stronie, żeby zablokować. Wciśnij tuż przed trafieniem, żeby sparować zwykły cios z przodu. W trakcie przygotowania ataku anuluje go |
| Spacja | Unik w kierunku ruchu lub w tył. Przy czerwonym wykrzykniku unikaj lub wyjdź poza zasięg |
| F | Wypij miksturę. Trafienie przerywa picie |
| E, R | Użyj obiektu przed sobą, wróć do miasta poza walką |
| Tab, H | Ekwipunek, przewodnik |
| Esc, F11 | Pauza i ustawienia, pełny ekran |

Pokonaj cały patrol i otwórz relikwiarz na końcu piętra. Odblokujesz następne piętro w bramie. Kontynuując zejście, dostajesz wyższą rangę łupu i dodatkowe złoto. Powrót przerywa tę premię. W mieście odpocznij w gospodzie po lewej i odwiedź kuźnię po prawej. Zasoby odnawia też ratunek po śmierci, który kosztuje 30% złota zaokrąglone w górę.

Od początku masz trzy bronie. **Świt** nadaje się do szybkich kontr, **Żar kuźni** silniej ogłusza ciężkim ciosem, a **Sopel** pozwala atakować z dystansu. Pancerz zmienia ochronę, mobilność i koszt uniku. Talizman wspiera parady, wytrzymałość lub odzyskiwanie zdrowia. Lepsze wersje przedmiotów automatycznie zastępują słabsze, również na postaci. Maksymalna ranga to +6. Jeśli nie ma już ulepszeń w danej puli, skrzynia wypłaca podwójne złoto.

## Zapis

Gra zapisuje stan przy zmianach ekwipunku, odpoczynku, zdobywaniu pięter, przejściach i normalnym wyjściu. Po ponownym uruchomieniu pojawiasz się w mieście. Profil zachowuje zdrowie, mikstury, sprzęt, złoto, skróty i ustawienia. Otwarta komnata, pozycje przeciwników i premia za kolejne zejścia są tymczasowe.

Zapis to `user://expedition.json`, z poprzednią wersją w `expedition.json.bak`. W systemie Windows oba pliki znajdziesz w `%APPDATA%\Godot\app_userdata\Undercroft\`. Testy korzystają z osobnych plików.

## Rozbudowa projektu

| Obszar | Odpowiedzialność |
| --- | --- |
| `scenes/main.tscn`, `src/expedition.gd` | Przejścia, pauza, obsługa sygnałów i połączenie świata z interfejsem |
| `scenes/explorer.tscn`, `src/actors/` | Ruch, stany walki, namierzenie, zachowania i okna czasowe przeciwników |
| `data/gear/*.tres`, `src/core/gear.gd` | Dane przedmiotów edytowalne w Inspektorze |
| `src/core/profile.gd`, `save_store.gd` | Wyliczanie statystyk, nagrody i wersjonowany zapis z plikiem tymczasowym |
| `src/core/depths.gd` | Lista pięter, składy patroli, statystyki i kolory przeciwników |
| `src/world/` | Budowa miasta, modułowych sal, punktów interakcji, dekoracji i kolizji |
| `src/art/` | Modele, animowane segmenty postaci, niebo i portal |
| `src/ui/` | HUD, menu i opisy sterowania |
| `assets/sound/`, `src/core/soundscape.gd` | Dźwięki i odtwarzanie. Skrypt `python tools/synthesize.py` odtwarza oryginalne pliki WAV z użyciem biblioteki standardowej |

### Jak dodać przedmiot

1. Skopiuj plik z `data/gear/` i ustaw w Inspektorze unikalne, stabilne `id`, nazwę, gniazdo i parametry. Istniejące identyfikatory są częścią zapisu.
2. Dopisz `preload` do `Profile.ITEMS`. Przedmiot trafi do losowania i kuźni. Dodaj go do `STARTING_GEAR`, jeśli ma być dostępny od początku.
3. Dla nowego rodzaju broni rozszerz `Gear.Form`, `Armory.weapon()` i animację w `Explorer._pose()`. Wariant istniejącej broni wymaga tylko danych.
4. Sprawdź prezentację w plecaku. Obecne menu zaprojektowano na dziewięć przedmiotów.

### Jak dodać piętro

W `Depths.FLOORS` dodaj wpis z nazwą, kolorem i listą patroli. Każda wewnętrzna tablica oznacza jedną salę, przewidzianą na jednego lub dwóch wrogów. Ich klucze muszą odpowiadać `Depths.FOES`. Zachowaj finał z dzwonnikiem na końcu listy. Nowe dekoracje dodaj w `Landmarks.dress()`, a obiekty blokujące ruch w `Level`. Po zmianie kolejności pięter uwzględnij migrację numeru zdobytego piętra w zapisie.

Układ bazowy jest liniowy i powtarzalny. Obecna AI korzysta z bezpośredniej widoczności i środków przejść między salami. Przy rozwidlonych korytarzach warto przejść na nawigację po siatce. Modele i ich animacje są proceduralne, bez zależności od zewnętrznych paczek.

## Testy i eksport

W PowerShellu w katalogu projektu. W świeżej kopii można zamiast ścieżki lokalnej podać pełną ścieżkę do konsolowego wydania Godota.

```powershell
$godot = '.\.tools\engine\Godot_v4.6.1-stable_win64_console.exe'
& $godot --headless --editor --quit
& $godot --headless --fixed-fps 60 --script tests/run.gd
& $godot --headless --fixed-fps 60 --script tests/campaign.gd
```

Pierwszy zestaw obejmuje reguły, sterowanie, kolizje, interfejs, śmierć i odzyskiwanie zapisu. Drugi przechodzi kampanię z ustalonym losowaniem, sterując postacią zdarzeniami myszy i klawiatury. W mieście wywołuje akcje menu. Nie zastępuje testów balansu z ludźmi.

Projekt ma preset Windows x64 z wbudowanym PCK. Do ponownego eksportu z edytora zainstaluj szablony zgodne z wersją silnika. W tym katalogu testowy profil Godota pod `.tools/runtime` ma już szablon wydania Windows. Poniższe polecenia wykorzystują go tylko w bieżącym procesie.

```powershell
$previous = $env:APPDATA
try {
    $env:APPDATA = "$PWD\.tools\runtime"
    & $godot --headless --export-release "Windows Desktop"
    & $godot --headless --script tools/licenses.gd
} finally {
    $env:APPDATA = $previous
}
```

Dołączaj `build/Godot-LICENSES.txt` do dystrybuowanej gry. Plik powstaje z informacji o licencjach wbudowanych w silnik. Skrypty GDScript sformatowano przy użyciu gdtoolkit 4.5.0 z limitem 100 znaków. Narzędzia Pythona nie są wymagane do gry ani edycji w Godocie.
