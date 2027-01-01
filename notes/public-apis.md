# 横取りの洗い出しと、公開の仕組みだけへの直し

2027-01-02、Linux (x86_64、4 core) のクラウド機で確かめた記録。Macと実機では動かしていない。
基準は main `6638ad3`、PicoRuby `bfe79ff`、ract 1.1.0、CRuby 4.1.0。
picoruby-ractorは main `6ef2acf` と `no-overrides` `2764279` の両方。

## 1. 洗い出し

RubyはPrism(mainの34 fileとRact本体の16 file)、Cはclangの構文木(`uses_self.c` の1 file)で読んだ。
binaryは `nm` とcompilerの依存記録で、classは `require 'ract'` の前後の全methodの比較で確かめた。

| 種類 | 有無 |
|---|---|
| 本体のsourceやheaderの書き換え、patch | 無し |
| linkerの `--wrap` | 無し |
| mruby、PicoRuby、picoruby-ractorと同じ名前の関数やmacroの差し替え | 無し(`OPCODE` は `mruby/ops.h` が読む側に定義を求めるmacro) |
| 非公開header(`mruby/internal.h`)の関数や構造体 | 無し |
| 本体のclassやgemの設定への書き込み | **3件**(下の1〜3) |
| 公開headerの知識の写し | **1件**(下の4) |

| # | mainでの場所 | していた事 | 理由 | ただ無くすと困る事 | 直した後 |
|---|---|---|---|---|---|
| 1 | `mrbgem.rake:29` | mrubyの4つのgemの設定objectに `ractor_safe?` を生やす | RactがRactorの中で `Binding`、finalizer、`WeakKeyMap` を使う | `go` の中の `go`、channel、contextが動かない | build configの `g.ractor gems:`(picoruby-ractorの文書にある設定)。足りないとbuildが止まり、書く行を示す |
| 2 | `mrblib/before/numeric.rb:3` | `Numeric#real?` を足す | Ractが時間切れの秒数に聞く | `Ract.context(timeout:)` が全て `NoMethodError` | `mrblib/after/context.rb`。Ractの中だけで済ませる |
| 3 | `uses_self.c:78` | `Proc#uses_self?` を足す | blockがselfを使うかを知る | 要らないselfまでcopyし、copyできないselfで `go` が失敗する | 自分のmodule `ProcSelf.used_by?` |
| 4 | `uses_self.c:9` | 命令の幅の表を自分で持つ | bytecodeを読み進める | mrubyが幅を変えると読み違える | `mruby/opcode.h` の `FETCH_*` |

対象の3つの外、Ractに対する物は残る。Ractは無改造で、次はどれも `module Ract` の中だけに効く。

| 場所 | 中身 | 残す理由 |
|---|---|---|
| `mrblib/after/isolate.rb` | `Ract::Isolate` の前に立つ(`call`、`swap`、`blocked_by`) | CRubyのcompilerを使う所など。Ractに差し込み口が無い |
| `mrblib/after/context.rb` | `Ract::Context#check_timeout` の前に立つ | 上の2。Ractの非公開methodが1つ増えた |
| `mrblib/before/thread.rb` | `Ract::Thread` と `Ract::Mutex` | Ractorの中にThreadとMutexが無い |
| `ract/global`(Ract自身のcode) | `Object` と `Module` へのinclude | 利用者が明示して求めた時だけ。CRubyと同じ |

`uses_self.c` は `RProc` と `mrb_irep` のfieldと命令の番号を読む。公開headerにあるが、mrubyを上げる時は確かめる。

## 2. 直し方の比較

案は `no-overrides` と組んで試した。

| 問題 | 案 | 結果 | 判定 |
|---|---|---|---|
| 1 | build configの `g.ractor gems:` | 全て合格。利用者は4つの名前を書く | **採用** |
| 1 | 自分のmrbgem.rakeから同じ設定を呼ぶ | 効かない。picoruby-ractorが先に設定を読み終えている | 没 |
| 1 | 自分のgemのCから4つのgemの `*_gem_init` を呼ぶ | 全て合格。ただしheaderに宣言の無い関数で、そのgemにRubyのcodeが増えると欠ける | 没 |
| 1 | `lazy_init` と公開の `mrb_gem_init_by_name` | 起動で落ちる(`uninitialized constant Binding`)。本体のgemの設定も変わる | 没 |
| 2 | Ractの確認の前に立つ | 全て合格。本体のclassに触らない | **採用** |
| 2 | `Numeric` に足す(mainのまま) | 合格するが、全programのclassが変わる | 没 |
| 3 | 自分のmoduleに置く | 全て合格 | **採用** |
| 3 | 調べずにselfをいつもcopyする | 検査が2件不合格。大きいselfを使わない `go` が15.9→51.2 ms | 没 |
| 4 | `FETCH_*` | 全て合格 | **採用** |

## 3. 検査

| 検査 | main + ractor main | 新版 + ractor main | main + no-overrides | 新版 + no-overrides |
|---|---|---|---|---|
| `rake test` | 48件合格 | 62件合格 | 48件合格 | 62件合格 |
| `rake asan` | 48件合格、報告0 | 62件合格、報告0 | 48件合格、報告0 | 62件合格、報告0 |
| `rake compat`(CRuby 4.1.0と同じ) | 68 / 73 | 69 / 74 | 68 / 73 | 69 / 74 |
| PicoRubyとmrubyのfile | 無改造 | 無改造 | 無改造 | 無改造 |
| picoruby-ractorの `test/untouched.rb`(no-overridesの物) | 指摘426、全てractor mainが作るheaderの差し替え | 同じ426 | 指摘0 | 指摘0 |

- 件数は検査の中の確認の数。新版で14増えた。
- `compat` の5件の違いはmainと同じ物で、理由は `docs/design.md` にある(bigintとtimeoutが無い、pipeの待ち、`TERM`、例外の文言)。
- 加えた検査: `test/outside_test.rb`(mainの `Numeric#real?` と、わざと置き換えたmethodを捕まえる事を確かめた)、`test/timeout_test.rb`、`test/untouched.rb`。
- READMEの手順どおりのbuild(RactをRubyGemsから取る)と、examplesの3つも動いた。

## 4. 速さとRAM

`bench/compare.rb`、6つのbuildを順に回して9回、中央値(最小–最大)。時間は1回あたり。

| | main + ractor main | 新版 + ractor main | main + no-overrides | 新版 + no-overrides |
|---|---|---|---|---|
| mainから `go` (ms) | 12.5 (12.2–16.0) | 12.7 (12.3–14.4) | 10.5 (10.2–12.2) | 10.5 (10.3–11.5) |
| `go` の中から `go` (µs) | 158 (141–206) | 168 (151–195) | 133 (125–193) | 123 (116–153) |
| 大きいselfを使う `go` (ms) | 56.9 (51.5–67.0) | 57.8 (51.9–64.7) | 52.1 (49.7–57.2) | 50.1 (48.9–60.2) |
| 大きいselfを使わない `go` (ms) | 18.4 (18.1–19.9) | 18.6 (18.1–19.4) | 15.3 (15.1–15.9) | 15.9 (15.2–18.7) |
| channel、mainの中で往復 (µs) | 105 (99–116) | 107 (101–110) | 105 (102–110) | 105 (101–120) |
| channel、`go` から `go` へ (µs) | 63.4 (61.0–70.0) | 63.8 (61.0–66.6) | 62.6 (60.0–65.6) | 61.3 (58.1–70.4) |
| context (µs) | 238 (228–281) | 233 (217–261) | 234 (222–256) | 227 (221–293) |
| RAM 最大 (MB) | 28.8 (28.3–30.2) | 32.7 (31.9–32.9) | 33.0 (32.4–33.2) | 32.9 (32.7–33.6) |
| RAM 残り (MB) | 21.0 (19.6–21.4) | 22.9 (21.3–29.9) | 25.2 (21.1–31.5) | 24.1 (21.5–27.0) |

速さの差は揺れの範囲。RAM最大はractor mainの上でだけ3.9 MB違ったので、別に調べた。
copyの前までは同じ値で、差は荷の大きさで消えたり逆になったりする。Ractと関係の無いobjectを0〜6000個足して
GCの時機だけをずらすと(41通り)、mainだけでも同じ幅で揺れ、平均は揃う。新版で増えた物ではない。

| RAM最大、平均 (最小–最大) MB | main + ractor main | 新版 + ractor main | main + no-overrides | 新版 + no-overrides |
|---|---|---|---|---|
| 16,000行のself | 24.8 (23.0–27.5) | 25.0 (23.0–27.3) | 23.3 (19.7–25.7) | 23.4 (19.7–25.8) |
| 20,000行のself | 33.0 (30.8–34.4) | 32.7 (28.1–34.3) | 31.5 (27.3–33.7) | 31.7 (27.8–33.8) |

RAM残りは1回ごとの揺れが大きく、差の有無までは言えない。

## 5. 残りと次の手順

- **使う人のbuild configが変わる。** picoruby-ractorの行に4つの名前が要る(README)。無いとbuildが止まる。
- **`Proc#uses_self?` は無くなった。** 直に使うprogramは `ProcSelf.used_by?(block)` にする。
- picoruby-ractorの `safe_gems` に4つのgemが入れば、名前を書く必要は無くなる。こちらの変更は要らない。
- Macは未確認。READMEのmacOSの行はこの変更の前の結果。

次に始める時は、PicoRubyとpicoruby-ractorを隣に置いて:

```sh
git fetch origin claude/affectionate-curie-yyg8iv && git checkout claude/affectionate-curie-yyg8iv
rake test && rake asan && rake compat CRUBY=/path/to/ruby-4.1 RACT=/path/to/a/checkout/of/ract
ROUNDS=9 rake bench
```

mergeするかは未定。
