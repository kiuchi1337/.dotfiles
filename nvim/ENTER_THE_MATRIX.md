# Matrix Code Rain for NeoVim

Diese Anleitung gehört zu:

- `matrix.lua` (75 % Half-width Katakana, 15 % Großbuchstaben, 10 % Zahlen)
- `matrix_ascii.lua` (90 % Großbuchstaben, 10 % Zahlen)

Beide Dateien verwenden dieselbe Animationslogik. Ändere die Werte im `local cfg = { ... }`-Block am Anfang der jeweiligen Datei. Nach dem Speichern Neovim neu starten.

## 1. Alle Parameter im `cfg`-Block

| Parameter | Standard | Bedeutung | Anpassung |
|---|---:|---|---|
| `fps` | `30` | Zielbildrate. Die Bewegung wird pro Frame berechnet. | Höher = häufiger aktualisiert, aber auch höhere effektive Fallgeschwindigkeit bei gleicher `speed`. |
| `black_start_ms` | `180` | Dauer des vollständig schwarzen Starts in Millisekunden. | `0` = ohne Pause; `300` = längere Pause. |
| `rain_duration` | `3500` | Dauer der Regenphase in Millisekunden. | `5000` = längerer Regen. |
| `dissolve_duration` | `1500` | Dauer des Organic Dissolve in Millisekunden. | `2000` = langsamerer Abschluss. |
| `number_chance` | `0.10` | Wahrscheinlichkeit für Ziffern `0–9`. | `0.05` = 5 %. |
| `letter_chance` | `0.15` | **Nur Katakana-Version:** Wahrscheinlichkeit für `A–Z`. | `0.20` = 20 %. |
| `glyph_change_chance` | `0.012` | Wechselwahrscheinlichkeit eines älteren Zeichens **pro Frame**. | Kleiner = ruhiger. |
| `head_mutation_chance` | `0.035` | Wechselwahrscheinlichkeit eines jungen Zeichens **pro Frame**. | Kleiner = stabilere Zeichenköpfe. |
| `head_brightness_frames` | `5` | Anzahl Frames, in denen ein junges Zeichen bei entsprechender Zufallsauswahl zusätzlich aufgehellt wird. | `3` = kürzer; `8` = länger. |
| `persistence_frames` | `100` | Basislebensdauer einer Zeichenzelle in Frames, vor Multiplikatoren. | Höher = längere Nachleuchtspuren. |
| `slow_speed` | `{ 0.08, 0.15 }` | Bereich der langsamen Grundgeschwindigkeit in **Zeilen pro Frame**. | `{ 0.05, 0.12 }` = langsamer. |
| `medium_speed` | `{ 0.25, 0.40 }` | Bereich der mittleren Grundgeschwindigkeit. | `{ 0.20, 0.35 }` = ruhiger. |
| `fast_speed` | `{ 0.55, 0.80 }` | Bereich der schnellen Grundgeschwindigkeit. | `{ 0.45, 0.65 }` = weniger schnelle Ausreißer. |
| `slow_share` | `0.30` | Anteil langsamer Streams. | `0.40` = 40 %. |
| `fast_share` | `0.15` | Anteil schneller Streams. | `0.10` = 10 %. |
| `acceleration_strength` | `0.10` | Maximaler relativer Abstand der Zielgeschwindigkeit von der Basis (±10 %). | `0` = keine Schwankung. |
| `acceleration_smoothing` | `0.025` | Annäherungsfaktor pro Frame an die neue Zielgeschwindigkeit. | Kleiner = sanfter/langsamer. |
| `acceleration_change_chance` | `0.012` | Wahrscheinlichkeit pro Frame, eine neue Zielgeschwindigkeit zu wählen. | Kleiner = seltenere Anpassung. |
| `spawn_delay_max` | `65` | Maximale Startverzögerung eines Streams in Frames. | `100` = stärker gestaffelter Beginn. |
| `respawn_delay_max` | `80` | Maximale Pause beim Neustart eines Streams in Frames. | `120` = längere Pausen. |
| `gap_chance` | `0.045` | Wahrscheinlichkeit, eine neu durchlaufene Zelle **dauerhaft auszulassen**. | `0` = keine Lücken; `0.08` = mehr Lücken. |

### Wichtige Zusammenhänge

- **Mittlerer Anteil:** `1 - slow_share - fast_share`, derzeit `0.55` (55 %). Die Summe der beiden eingestellten Anteile darf nicht über `1` liegen.
- **Katakana-Anteil:** `1 - number_chance - letter_chance`, derzeit `0.75` (75 %). Auch diese beiden Anteile dürfen zusammen nicht über `1` liegen.
- **ASCII-Version:** `letter_chance` existiert dort nicht; alle nichtnumerischen Zeichen sind Großbuchstaben.
- **Effektive Geschwindigkeit:** `speed` wird mit dem `factor` der Tiefenebene multipliziert. Zusätzlich wirken die sanfte Beschleunigung und beim Dissolve die Abbremsung.
- **Spurlänge:** Hängt nicht nur von `persistence_frames` ab, sondern auch von Geschwindigkeit, Tiefenebene und Stream-Typ. Höhere Geschwindigkeiten erzeugen bei gleicher Lebensdauer tendenziell längere räumliche Spuren.
- **FPS:** Geschwindigkeiten und Lebensdauer sind framebasiert. Wer `fps` ändert, verändert daher mehr als nur die Bildrate.

## 2. Tiefenebenen anpassen

Im `M.start()`-Abschnitt steht:

```lua
local layers = {
  { depth = 0, density = 0.36, factor = 0.28, lifetime = 0.55 },
  { depth = 1, density = 0.68, factor = 0.55, lifetime = 0.75 },
  { depth = 2, density = 0.56, factor = 1.00, lifetime = 1.00 },
  { depth = 3, density = 0.19, factor = 1.35, lifetime = 1.20 },
}
```

| Feld | Wirkung |
|---|---|
| `depth` | Ebenen-ID (`0` = tiefster Hintergrund, `3` = Vordergrund). Wird auch für Farbhelligkeit und Dissolve verwendet. IDs nicht ohne weitere Codeänderungen ändern. |
| `density` | Wahrscheinlichkeit, dass diese Ebene in einer Bildschirmspalte einen Stream erhält. `0.5` = ungefähr jede zweite Spalte. |
| `factor` | Geschwindigkeitsmultiplikator der Ebene. |
| `lifetime` | Multiplikator für die Nachleuchtdauer. |

Die Streams können sich in derselben Bildschirmspalte überlagern. Bei Überlagerung hat die Ebene mit der größeren `depth` Vorrang.

## 3. Stream-Typen: kurz, mittel, lang

Im Code findest du:

```lua
local kinds = { 0.65, 1.0, 1.45 }
```

Diese Werte multiplizieren die Lebensdauer eines Streams. Die Auswahl erfolgt mit ungefähr 25 % kurzen, 53 % mittleren und 22 % langen Streams.

- `0.65` = kürzere Nachleuchtdauer
- `1.0` = normale Nachleuchtdauer
- `1.45` = längere Nachleuchtdauer

## 4. Die 16 Grüntöne

Die Farbpalette befindet sich im Array `local palette = { ... }`:

```lua
local palette = {
  '#9AFFA8', '#81FB94', '#6AF486', '#55EC79',
  '#43E46C', '#31DC60', '#20D353', '#10C849',
  '#00BC40', '#00AD39', '#009D34', '#008C30',
  '#007A2B', '#006324', '#004F1D', '#003B16',
}
```

- **Erster Eintrag:** hellstes Grün.
- **Letzter Eintrag:** dunkelstes Grün.
- Die Zwischenstufen bilden den zeitabhängigen Helligkeitsverlauf.
- Die Tiefenebenen verschieben die Farbstufe in Richtung dunklerer Farben.
- Der Dissolve verschiebt sie zusätzlich nach dunkel.

Die Palette sollte genau **16 Einträge** behalten, da der Code mit Farbstufen `1` bis `16` arbeitet.

## 5. Weitere Einstellungen im Code

Diese sind keine Einträge im `cfg`-Block, können aber ebenfalls geändert werden:

| Ausdruck | Wirkung |
|---|---|
| `brightness = math.random(-1, 1)` | Feste individuelle Helligkeitsabweichung einer Zeichenzelle um bis zu eine Farbstufe. |
| `head_glow = math.random() < 0.35` | 35 % der neuen Zeichen bekommen eine kurze zusätzliche Kopfhelligkeit. |
| `fade_power = 0.7 + math.random() * 0.9` | Individuelle Verblasskurve pro Zeichen (Exponent etwa 0,7–1,6). |
| `({ [0] = 10, [1] = 6, [2] = 2, [3] = 0 })[stream.depth]` | Zusätzliche Abdunklung je Tiefenebene in Farbstufen. |
| `({ [0] = 1.13, [1] = 1.07, [2] = 1.00, [3] = 0.94 })[stream.depth]` | Leicht unterschiedliche Zerfallsraten beim Dissolve. |

**Hinweis:** Bei `fade_power` verändert ein höherer Exponent die zeitliche Helligkeitskurve. Die Farbe wird trotzdem nur aus den 16 diskreten Farbstufen gewählt.

## 6. Empfehlenswerte Presets

### Ruhiger, dichter Regen

```lua
slow_share = 0.40,
fast_share = 0.10,
acceleration_strength = 0.05,
gap_chance = 0.02,
persistence_frames = 110,
```

### Etwas dynamischer

```lua
slow_share = 0.25,
fast_share = 0.20,
acceleration_strength = 0.12,
gap_chance = 0.05,
persistence_frames = 90,
```

### Minimalistischer Regen

```lua
slow_share = 0.45,
fast_share = 0.05,
acceleration_strength = 0.03,
gap_chance = 0.08,
persistence_frames = 75,
```

Diese Presets sind Vorschläge und ersetzen jeweils nur die genannten Einträge. Alle anderen Einstellungen bleiben bestehen.

## 7. Zwischen Katakana und ASCII wechseln

In deiner `~/.config/nvim/init.lua` steht ein `VimEnter`-Autocommand. Verwende darin **nur einen** der folgenden Aufrufe:

**Katakana + Großbuchstaben + Zahlen:**

```lua
dofile(vim.fn.stdpath('config') .. '/matrix.lua').start()
```

**ASCII (Großbuchstaben + Zahlen):**

```lua
dofile(vim.fn.stdpath('config') .. '/matrix_ascii.lua').start()
```

Die ASCII-Version vermeidet die Darstellung von Half-width Katakana, behält aber dieselbe Animation.

## 8. Fehlersuche

- **Animation zu schnell:** `fast_speed` und/oder `fast_share` reduzieren. Bei Bedarf die `factor`-Werte der Ebenen prüfen.
- **Zu wenige Zeichen:** `density` der Ebenen erhöhen, `gap_chance` reduzieren oder `spawn_delay_max` verkleinern.
- **Spuren zu kurz:** `persistence_frames` erhöhen.
- **Zu viel Flackern:** `glyph_change_chance` und `head_mutation_chance` reduzieren.
- **Farben zu hell:** Erste Einträge in `palette` abdunkeln oder die Helligkeits-Offsets der Ebenen erhöhen.
- **Katakana werden falsch dargestellt:** ASCII-Fallback aktivieren.
- **Dissolve zu kurz:** `dissolve_duration` erhöhen.