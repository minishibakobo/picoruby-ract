# 横取りの洗い出しと、公開の仕組みだけの作り

picoruby-ractが、PicoRuby、mruby、picoruby-ractorの公開でない所に手を出していないかの記録。作りの説明は
[design.md](../docs/design.md) にある。

- 直す前の版は `6638ad3`、直した版は `14cbc80`。PicoRuby `bfe79ff`、ract 1.1.0。
- picoruby-ractorは `6ef2acf` と `2764279` の両方と組んで、Linux (x86_64) で確かめた。Macと実機では動かしていない。

## 1. 洗い出し

直す前のRubyの全fileとRact本体はPrism、Cの全file(`uses_self.c`)はclangの構文木で読んだ。
binaryは `nm` とcompilerの依存記録で、classは `require 'ract'` の前後の全methodの比較で確かめた。

| 種類 | 有無 |
|---|---|
| 本体のsourceやheaderの書き換え、patch | 無し |
| linkerの `--wrap` | 無し |
| mruby、PicoRuby、picoruby-ractorと同じ名前の関数やmacroの差し替え | 無し(`OPCODE` は `mruby/ops.h` が読む側に定義を求めるmacro) |
| 非公開header(`mruby/internal.h`)の関数や構造体 | 無し |
| 本体のclassやgemの設定への書き込み | **3件**(下の1〜3) |
| 公開headerの知識の写し | **1件**(下の4) |

| # | `6638ad3` での場所 | していた事 | 理由 | ただ無くすと困る事 | 直した後 |
|---|---|---|---|---|---|
| 1 | `mrbgem.rake:29` | mrubyの4つのgemの設定objectに `ractor_safe?` を生やす | RactがRactorの中で `Binding`、finalizer、`WeakKeyMap` を使う | `go` の中の `go`、channel、contextが動かない | build configの `g.ractor gems:`(picoruby-ractorの文書にある設定)。足りないとbuildが止まり、書く行を示す |
| 2 | `mrblib/before/numeric.rb:3` | `Numeric#real?` を足す | Ractが時間切れの秒数に聞く | `Ract.context(timeout:)` が全て `NoMethodError` | `mrblib/after/context.rb`。Ractの中だけで済ませる |
| 3 | `uses_self.c:78` | `Proc#uses_self?` を足す | blockがselfを使うかを知る | 要らないselfまでcopyし、copyできないselfで `go` が失敗する | 自分のmodule `ProcSelf.used_by?` |
| 4 | `uses_self.c:9` | 命令の幅の表を自分で持つ | bytecodeを読み進める | mrubyが幅を変えると読み違える | `mruby/opcode.h` の `FETCH_*` |

対象の3つの外、Ractに対する物は残る。Ractは無改造で、次は、最後の `ract/global` を除いて `module Ract` の中だけに効く。

| 場所 | 中身 | 残す理由 |
|---|---|---|
| `mrblib/after/isolate.rb` | `Ract::Isolate` の前に立つ(`call`、`swap`、`blocked_by`) | CRubyのcompilerを使う所など。Ractに差し込み口が無い |
| `mrblib/after/context.rb` | `Ract::Context#check_timeout` の前に立つ | 上の2。Ractの非公開methodなので、Ractを上げる時は確かめる |
| `mrblib/before/thread.rb` | `Ract::Thread` と `Ract::Mutex` | Ractorの中にThreadとMutexが無い |
| `mrblib/board/process.rb` と `mrblib/board/scope.rb` | `Ract::Process`、`Ract::SystemExit`、`Ract::Scope.warn`。基板のbuildだけ | 基板にprocessとmruby-exit、mruby-ioが無い |
| `ract/global`(Ract自身のcode) | `Object` と `Module` へのinclude | 利用者が明示して求めた時だけ。CRubyと同じ |

`uses_self.c` は `RProc` と `mrb_irep` のfieldと命令の番号を読む。公開headerにあるが、mrubyを上げる時は確かめる。

## 2. 直し方の比較

案はpicoruby-ractor `2764279` と組んで試した。「全て合格」は `rake test` の結果。

| 問題 | 案 | 結果 | 判定 |
|---|---|---|---|
| 1 | build configの `g.ractor gems:` | 全て合格。利用者は4つの名前を書く | **採用** |
| 1 | 自分のmrbgem.rakeから同じ設定を呼ぶ | 効かない。picoruby-ractorが先に設定を読み終えている | 没 |
| 1 | 自分のgemのCから4つのgemの `*_gem_init` を呼ぶ | 全て合格。ただしheaderに宣言の無い関数で、そのgemにRubyのcodeが増えると欠ける | 没 |
| 1 | `lazy_init` と公開の `mrb_gem_init_by_name` | 起動で落ちる(`uninitialized constant Binding`)。本体のgemの設定も変わる | 没 |
| 2 | Ractの確認の前に立つ | 全て合格。本体のclassに触らない | **採用** |
| 2 | `Numeric` に足す(`6638ad3` のまま) | 合格するが、全programのclassが変わる | 没 |
| 3 | 自分のmoduleに置く | 全て合格 | **採用** |
| 3 | 調べずにselfをいつもcopyする | 検査に落ちる。selfを使わない `go` も、selfが大きいほど遅くなる | 没 |
| 4 | `FETCH_*` | 全て合格 | **採用** |

## 3. 確かめ方

- `rake test`、`rake asan`、`rake compat`。`compat` でCRubyと違う例と理由は [design.md](../docs/design.md#after-a-change) にある。
- `test/outside_test.rb`: `require 'ract'` が外のclassを変えない事。わざと置き換えたmethodも捕まえる。
- `test/untouched.rb`: build後のPicoRubyとmrubyが無改造である事。
- picoruby-ractorの `test/untouched.rb` は、picoruby-ractor自身の手出しを見る。`6ef2acf` はmrubyのheaderを差し替えるので落ち、
  `2764279` では合格する。

速さとRAMは `bench/compare.rb` に、比べるbuildを `名前=picoruby` の形で並べて測る。buildを順に入れ替えて回し、中央値を出す。

```sh
ruby bench/compare.rb 9 old=/path/to/old/picoruby new=/path/to/new/picoruby
```

RAMの最大は、GCが回る時機だけで大きく変わる。1つの荷で差が出ても、codeの差とは限らない。荷の大きさを変え、Ractと関係の無いobjectを
数を変えて足して時機をずらし、分布で比べる。

## 4. 使う人への影響

- build configのpicoruby-ractorの行に、4つのgemの名前が要る([README](../README.md#add-it-to-your-own-build))。無いとbuildが止まる。
  picoruby-ractorの `safe_gems` に4つが入れば要らなくなり、こちらの変更も要らない。
- `Proc#uses_self?` は無い。`ProcSelf.used_by?(block)` を使う。
