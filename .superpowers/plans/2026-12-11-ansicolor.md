# ansicolor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** pandoc と skylighting の色を、テーマの RGB から 256 色・フルカラーで出す（`ansicolor`）。

**Architecture:** pandoc は `-t html` の `<span class="xx">` をテーマ JSON の色に当てはめ、Term::ANSIColor::Concise の `ansi_code` でシーケンスにする。skylighting は `-C` に色数を渡す。`ansicolor => 16` は今の `-t ansi`。色数は `$STYLE` と同じく `_call` が各モジュールの `$ANSICOLOR` に `local` で渡す。

**Tech Stack:** Perl 5.16、JSON::PP（core）、Term::ANSIColor::Concise、pandoc 3.14、skylighting 0.16。

**Spec:** `.superpowers/specs/2026-12-11-ansicolor-design.md`

## Global Constraints

- `perl` は `v5.16` のまま。
- 色数の値は `16`、`256`、`24bit`、または指定なし（undef）。ほかの値は `new` で croak。
- 指定なしのとき、256 色かフルカラーかは Concise の `$Term::ANSIColor::Concise::RGB24` に従う。`256` と `24bit` は `local $Term::ANSIColor::Concise::RGB24 = 0 / 1` で強制する。
- 色付けは Concise の `cached_ansi_color` を `local $Term::ANSIColor::Concise::NO_RESET_EL = 1`（行末の `\e[K` を出さない）で使い、キャッシュは `$RGB24` の真偽ごとに分けて渡す（`ansi_color` のキャッシュは `$RGB24` を見ないため）。
- デフォルトのスタイルは ajisai（`skylighting::style`）。
- 色を除いた文字は入力と同じ（`_accept` がそれを確かめ、違えば色なし）。
- `background => 0` はどの色数でも背景色を出さない（今の `_no_background` がそのまま効く）。
- テストは `COLORTERM` と `ANSICOLOR_RGB24` を消して始める（ここの環境は `COLORTERM=truecolor`）。
- cpanfile に `requires 'Term::ANSIColor::Concise', '3.07';` を足す（CPAN にあり、手元にも入っている版）。

## Review Focus

- 文字実体参照（`&lt;` `&gt;` `&amp;` `&quot;` `&#39;` と数値参照）と、タブ・行末の空白・空行・末尾の改行が、HTML から元どおりに戻ること。
- pandoc が知らない言語や、色の付かないブロックが混じっても、ほかのブロックの対応がずれないこと（`<code>` の数がブロックの数と違えば全部 undef）。
- 一つのトークンが複数行にまたがる場合（ブロックコメント、ヒアドキュメント）に、行の `<span id=…>` を外しても文字が欠けないこと。
- `$RGB24` を切り替えても、覚えておいたシーケンスが混ざらないこと。
- 組み込みスタイル名が存在しないとき（`pandoc:nosuchstyle`）は、今と同じく undef（色なし）。

---

### Task 1: `ansicolor` パラメータ

**Files:**
- Modify: `lib/Text/ANSI/Highlight.pm`（`new`、`_call`、`=item B<new>` の POD）
- Test: `t/08_ansicolor.t`（新規）

**Interfaces:**
- Produces: `$obj->{ansicolor}`（undef、`'16'`、`'256'`、`'24bit'`）、アクセサ `ansicolor`。`_call` が `local ${"$module::ANSICOLOR"} = $obj->{ansicolor}` を設定する。

- [ ] **Step 1: テストを書く** — `t/08_ansicolor.t`：`new('pandoc')->ansicolor` は undef、`new('pandoc', ansicolor => $_)->ansicolor` が `16` `256` `24bit` でその値、`ansicolor => 8` と `ansicolor => 'true'` は `eval` で死に、メッセージが `/ansicolor/`。冒頭で `delete @ENV{qw(COLORTERM ANSICOLOR_RGB24)}`（Concise を読む前、`BEGIN` の中）。
- [ ] **Step 2: 失敗を確かめる** — `prove -l t/08_ansicolor.t`。Expected: `ansicolor: unknown parameter` で FAIL。
- [ ] **Step 3: 実装** — `new` で `ansicolor` を取り出し、`/\A(?:16|256|24bit)\z/` でなければ `croak "$value: invalid ansicolor"`。`_call` で `$ANSICOLOR` も `local` にする。POD の `new` に `B<ansicolor> => 16|256|24bit` を足す。
- [ ] **Step 4: 通ることを確かめる** — `prove -l t`。Expected: PASS。
- [ ] **Step 5: コミット** — `ansicolor: the number of colors, a parameter of new`

### Task 2: テーマ JSON をトークンごとの色指定にする

**Files:**
- Modify: `lib/Text/ANSI/Highlight/skylighting.pm`
- Test: `t/08_ansicolor.t`

**Interfaces:**
- Consumes: `skylighting::style($name)`（既存）。
- Produces: `Text::ANSI::Highlight::skylighting::theme_spec($style)` → `{ default => SPEC|undef, background => '#rrggbb'|undef, kw => SPEC, dt => SPEC, … }`、または取れないとき undef。SPEC は Concise の色指定（`#a020a0`、`#4070a0/#f8f8f8`、末尾に `D` `I` `U`）、色も属性もないトークンは undef。キーは HTML の略号。`$style` はファイルなら読み、名前なら `pandoc --print-highlight-style=NAME` の出力を読む。結果はスタイルごとに覚える。
- 略号とテーマの名前の対応（29）：`kw Keyword dt DataType dv DecVal bn BaseN fl Float ch Char st String co Comment ot Other al Alert fu Function er Error wa Warning cn Constant sc SpecialChar vs VerbatimString ss SpecialString im Import va Variable cf ControlFlow op Operator bu BuiltIn ex Extension pp Preprocessor at Attribute do Documentation an Annotation cv CommentVar in Information`
- 背景：トークンの `background-color`、なければテーマ全体の `background-color`。

- [ ] **Step 1: テストを書く** — ajisai：`at` は `#a020a0`、`pp` は `#a020a0`、`co` は `#60a0b0I`（斜体）、`kw` は `#007020D`。tango：`background` が `#f8f8f8`、`kw` が `/#f8f8f8` を含む。`theme_spec('nosuchstyle')` は undef。対応表の 29 個がすべて ajisai の JSON の `text-styles` にあること。
- [ ] **Step 2: 失敗を確かめる** — Expected: `Undefined subroutine …theme_spec`。
- [ ] **Step 3: 実装** — JSON::PP で読む。
- [ ] **Step 4: 通ることを確かめる** — `prove -l t`。
- [ ] **Step 5: コミット** — `The colors of a theme for each token`

### Task 3: pandoc を HTML で動かして色を付ける

**Files:**
- Modify: `lib/Text/ANSI/Highlight/pandoc.pm`
- Test: `t/08_ansicolor.t`、既存テストの直し

**Interfaces:**
- Consumes: `$ANSICOLOR`（Task 1）、`theme_spec`（Task 2）。
- Produces: `pandoc::highlight(@code)` の戻り値は今と同じ（ブロックごとの色付き文字、または undef）。`$ANSICOLOR` が `16` なら今の `-t ansi` の処理そのまま。

- 覚えた色が混ざらないこと：同じオブジェクトで `24bit`、`256`、`24bit` の順に呼んで、それぞれ `38;2;`、`38;5;`、`38;2;`。
- [ ] **Step 1: テストを書く** — `ansicolor => '24bit'`、ajisai：YAML の `name: install tools` の値に `\e[38;2;160;32;160m`、C の `#include` に同じ色、コメントに `38;2;96;160;176` と `3`。`ansicolor => 256`：`38;5;` があり `38;2;` がない。`ansicolor => 16`：`38;` がなく、今の出力と同じ（`pandoc:ajisai` の `-t ansi` 版の期待値を、変更前に実行して固定しておく）。指定なし：`local $Term::ANSIColor::Concise::RGB24 = 1` で `38;2;`、`0` で `38;5;`。文字が元どおり：`<` `>` `&` `"` `'`、タブ、行末の空白、空行、`/* a\n b */` の複数行コメント、末尾の改行あり・なし。言語の違うブロック三つ（c、yaml、知らない言語 `nosuch` を挟む）を一度に渡して、順番どおり。tango と `background => 0`：`48;2;` が出ない。`pandoc:nosuchstyle` は undef。
- [ ] **Step 2: 失敗を確かめる** — Expected: `38;2;` が出ずに FAIL。
- [ ] **Step 3: 実装** — `run` に出力形式を渡せるようにし、HTML では `--syntax-highlighting` を付けない（色はテーマから取る。スタイルが無いときは `theme_spec` が undef なので、全部 undef を返す）。HTML から `<code[^>]*>(.*?)</code>` を順に取り出す（数がブロックと違えば全部 undef）。行の `<span id="cb\d+-\d+">`、`<a …></a>`、行末の `</span>` を外し、`<span class="(\w+)">(.*?)</span>` を、文字実体参照を戻した TEXT に `cached_ansi_color($CACHE{$RGB24 ? 1 : 0} //= {}, SPEC, TEXT)` で色を付けたものにする。span の外は `default` があればその色にする。
- [ ] **Step 4: 通ることを確かめる** — `prove -l t`。既存のテストが 16 色の出力を前提に失敗したら、そのテストに `ansicolor => 16` を付けるか、期待を色数によらない形に直す。どちらにしたかと理由をコミットメッセージに書く。
- [ ] **Step 5: 速さを測る** — scratchpad の `many.md`（50 ブロック）で `ansihighlight -w pandoc` を 3 回。Expected: 今の 0.11 秒から大きく外れない（目安 0.3 秒以内）。結果を報告に書く。
- [ ] **Step 6: コミット** — `pandoc in 256 or 24bit colors, by its HTML and the colors of the theme`

### Task 4: skylighting に `-C` を渡す

**Files:**
- Modify: `lib/Text/ANSI/Highlight/skylighting.pm`
- Test: `t/08_ansicolor.t`

**Interfaces:**
- Consumes: `$ANSICOLOR`。
- Produces: `@COMMAND` から `-C 16` を外し、`color_option()` → `('-C', '16' | '256' | 'true')`。指定なしは `$Term::ANSIColor::Concise::RGB24 ? 'true' : '256'`。

- [ ] **Step 1: テストを書く** — skylighting がなければ skip。`ansicolor => '24bit'` で `38;2;160;32;160`、`256` で `38;5;`、`16` で `38;` なし、指定なしは `$RGB24` に従う。文字が元どおり。
- [ ] **Step 2: 失敗を確かめる**。
- [ ] **Step 3: 実装**。`clean` が 256 色・フルカラーの出力でも文字を変えないことを確かめ、必要なら直す。
- [ ] **Step 4: 通ることを確かめる** — `prove -l t`。
- [ ] **Step 5: コミット** — `skylighting in 256 or 24bit colors, by -C`

### Task 5: コマンド、文書、依存

**Files:**
- Modify: `script/ansihighlight`、`lib/Text/ANSI/Highlight.pm`（POD：HIGHLIGHTERS の「16 colors」、STYLES の ajisai の説明）、`cpanfile`、`README.md`・`META.json`（`minil build`）
- Test: `t/03_command.t` か `t/08_ansicolor.t`

- [ ] **Step 1: テストを書く** — `ansihighlight -w pandoc --ansicolor=24bit FILE` に `38;2;`、`--ansicolor=16` に `38;` なし、`--ansicolor=8` は終了コード 2。
- [ ] **Step 2: 失敗を確かめる**。
- [ ] **Step 3: 実装** — `'ansicolor=s'` を足し、`new` に渡す。usage と POD に `--ansicolor=16|256|24bit` を書く（greple と同じ名前、指定なしは Concise に従う、`COLORTERM`）。モジュールの POD：pandoc と skylighting は 256 色（`COLORTERM=truecolor` ならフルカラー）、16 色は `ansicolor => 16`。ajisai は 16 色のときに黄色を避けるためのもの、という説明を直す。cpanfile に Concise を足し、`minil build`。
- [ ] **Step 4: 通ることを確かめる** — `prove -l t`、`podchecker lib/Text/ANSI/Highlight.pm script/ansihighlight`。
- [ ] **Step 5: コミット** — `ansihighlight --ansicolor, and the manual`
