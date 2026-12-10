# pandoc の色を 256 色・フルカラーで出す（ansicolor）

## 目的

pandoc の `-t ansi` は、テーマの RGB を端末の 16 色に丸める
（skylighting の `ansiColorLevel` がデフォルトの `ANSI16Color` のままで、
変えるオプションがない）。そのため色が寂しくなったり、オリーブ色が
黄色（33）になったりする。テーマの色を、端末に合わせて 256 色か
フルカラーで出したい。

## 決めたこと

- pandoc には `-t html` で出させ、`<span class="xx">` の略号
  （`kw` `dt` `st` `at` `pp` …、テーマの 29 種類と一対一）を、
  テーマ JSON の `text-color` `background-color` `bold` `italic`
  `underline` に当てはめる。テーマ JSON は、同梱のもの（ajisai）、
  ファイル、組み込みのスタイル（`pandoc --print-highlight-style=NAME`）
  から読む。
- 色のシーケンスは Term::ANSIColor::Concise が作る
  （`#rrggbb/#rrggbb` と `D` `I` `U`）。256 色かフルカラーかは
  Concise が決める（`$RGB24`、`ANSICOLOR_RGB24`、`COLORTERM`）。
- 色数の指定は greple に合わせて `ansicolor`：
  `new(..., ansicolor => 16 | 256 | '24bit')`、
  `ansihighlight --ansicolor=16|256|24bit`。
  - 指定なし：HTML と Concise。256 色かフルカラーかは Concise に任せる。
  - `256` `24bit`：HTML と Concise。`$RGB24` を `local` で決めて強制。
  - `16`：今の `-t ansi` のまま（残す）。
- デフォルトのスタイルは、どの色数でも ajisai。
- skylighting コマンドは、自分で 256 色・フルカラーを出せる
  （`-C auto|16|256|true`、デフォルトは auto）ので、HTML は使わず
  `-C` を渡す：`16` `256` `24bit` は `-C 16` `-C 256` `-C true`、
  指定なしは Concise の `$RGB24` に合わせて `-C true` か `-C 256`。
  手元にコマンドがないので、テストは渡す引数を確かめる。

## 目標外

- sourcehighlight は変えない。

## 制約

- `markdown` メソッドも、地の文を言語 `markdown` のコードとして
  `highlight` に渡しているので、pandoc.pm の `highlight` を変えれば
  全部に効く。
- 色を除いた文字は入力と同じであること（空白、空行、タブ、`&lt;`
  `&amp;` `&quot;` などの文字実体参照を戻す）。
- `background => 0` は、HTML の出し方でも背景色を出さない。
- Term::ANSIColor::Concise を cpanfile に加える。

## 実装する人に任せること（私の判断）

- テーマ全体の `background-color`（tango の `#f8f8f8`）は、`-t ansi`
  と同じく各トークンの背景に使う。トークンの `background-color` が
  あればそちらを使う。
- 地の文字（span の外）は、テーマ全体の `text-color` があればその色、
  なければ色なし。
- 組み込みスタイルの JSON は、スタイルごとに一度だけ pandoc に
  出させて覚えておく。
