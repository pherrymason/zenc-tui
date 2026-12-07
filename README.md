# tui

A library for full-screen terminal apps in Zen C, in immediate mode: the app
keeps its state and draws the whole screen from it every frame. The renderer
compares each frame with the previous one and writes only the cells that
changed, inside synchronized output, so there is no flicker and nothing to
clear by hand.

![A chat whose answers type themselves, with a scrolling log, meters and a twinkling sky](screenshots/chat.png)

| | |
|---|---|
| ![A team calendar on a timeline, with tentative meetings and double bookings](screenshots/calendar.png) | ![A system monitor with gradient meters, sparklines, a heat strip and a process list](screenshots/monitor.png) |

## An app

```zc
import "path/to/tui/src/tui.zc"

struct Fruits { list: TuiListState; }

impl Fruits {
    // Built from the state every frame; `key` and `view` share it.
    fn rows(self) -> Vec<TuiRow> {
        let rows = Vec<TuiRow>::new();
        rows.push(TuiRow::item("Apple", 1));
        rows.push(TuiRow::item("Banana", 2).with_suffix("2 left"));
        return rows;
    }
}

impl TuiApp for Fruits {
    fn key(self, frame: TuiFrame*, key: TuiKey) {
        let rows = self.rows();
        if self.list.handle(&rows, key) { return; }
        if key == TuiKey::Char('q') { frame.quit(); }
    }
    fn view(self, frame: TuiFrame*) {
        let rows = self.rows();
        TuiList::draw(frame, frame.area(), &rows, &self.list, true);
    }
}

fn main() {
    let app = Fruits { list: TuiListState::new() };
    Tui::run(&app);
}
```

Ctrl-C always quits. `Tui::run(&app, 30)` draws 30 frames a second; without
it a frame is drawn on each key, on resize, and when the app asks with
`frame.wake_in(ms)`.

Text built with `f"..."` must go through `frame.keep(...)` before it is
stored in a row: every `f"..."` writes into its own static buffer, so two
rows built at the same place in the code would share it. `keep` copies into
an arena that is emptied after each frame.

## Pieces

| File | What it has |
|---|---|
| `src/tui_terminal.zc` | raw mode, size, reading and writing (the only file that talks to the OS) |
| `src/tui_keys.zc` | `TuiKey` and the decoder from bytes to keys (pure, tested with tables) |
| `src/tui_text.zc` | Unicode widths, `fit`, `wrap` (no allocation of strings) |
| `src/tui_layout.zc` | `TuiRect`: `take_top/bottom/left/right`, `inset`, `center` |
| `src/tui_cells.zc` | `TuiColor`, `TuiStyle`, `TuiScreen` (the grid of cells) |
| `src/tui_renderer.zc` | the diff from one screen to the next, as bytes |
| `src/tui_theme.zc` | `TuiTheme`: the styles widgets draw with |
| `src/tui_app.zc` | `TuiApp`, `TuiFrame`, `Tui::run`, `TuiHarness` (no terminal) |
| `src/widgets/` | box, scroll area, list, text view, list with detail, dialog, tabs, toast, meter and sparkline, typewriter, timeline, transcript |

Everything that scrolls (list, text view, transcript) keeps a
`TuiScrollState`: the offset, the keys (arrows, PageUp/PageDown, Home/End),
`reveal(row)` and, with `TuiScrollState::following()`, staying at the end like
a chat until the user scrolls up. A scroll bar shows on the right only when
the content does not fit. For your own rows, `TuiScrollArea::draw` lays out
the state, draws the bar and returns the area left for the content:

```zc
let content = TuiScrollArea::draw(frame, area, count, &self.scroll);
for i in self.scroll.offset..self.scroll.end() {
    frame.screen.text(content.x, content.y + i - self.scroll.offset, names[i], frame.theme.text);
}
```

## Examples

| Example | Shows |
|---|---|
| `keys` | the keys the decoder reads |
| `fruits` | a list whose rows change on their own; the selection follows its value |
| `notebook` | tabs, list with detail, side panel, dialogs, toast |
| `calendar` | the timeline: a team's day, tentative meetings shaded, double bookings in red, a time cursor |
| `monitor` | meters with gradients, slots, sparklines, heat strip, a process list, values that glide |
| `chat` | a conversation in a scrolling log, the answer typing itself at the bottom, twinkling stars, load meter and signal line |

## Commands

```sh
make test        # every tests/*_test.zc, in parallel
make examples    # build/keys, fruits, notebook, calendar, monitor, chat
```

Tests draw apps with `TuiHarness` and compare the screen as text:

```zc
let harness = TuiHarness::new(20, 5);
harness.press(&app, TuiKey::Down);
let row = harness.draw_row(&app, 1);
assert(row.eq_str(" Banana       2 left"), "second row");
```
