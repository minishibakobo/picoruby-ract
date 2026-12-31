# picoruby-ract

> **対象**: PicoRubyのプログラムで`go`とチャネルを使いたい人。このgemを直す人は[作り](docs/design.md)へ

PicoRubyで、Goのように`go { }`と書いて、仕事を複数のコアで同時に進めるためのライブラリ（mrbgem）です。Thadeu Esteves JrさんのCRuby用のgem、[ract](https://github.com/thadeu/ract)を、そのままPicoRubyの上で動かします。

```ruby
require 'ract'

class SalesReport
  include Ract::Async

  def initialize(folder) = @folder = folder

  # 12か月分を同時に集計して、月の順に受け取る
  def by_month = Ract.all((1..12).map { |month| go { total(month) } })

  def total(month)
    File.foreach("#{@folder}/#{month}.csv").sum do |line|
      _item, quantity, price = line.split(',')
      quantity.to_i * price.to_i
    end
  end
end

p SalesReport.new("sales").by_month
```

Rubyで計算を複数のコアに分けるには`Ractor`を使います。ただし`Ractor`のブロックは外側を見られないので、使う値を全部引数で渡します。`go`では、変数の`month`も、`@folder`も、自分のメソッドの`total`も、そのまま書けます。ractが、ブロックの読む物を写して渡すからです。

覚える言葉は、まず2つです。

| 書き方 | 使う場面 | 中身 |
|---|---|---|
| `go { }` | **計算する**: 集計、変換、解析 | Ractor。複数のコアで同時に進む |
| `async def` | **待つ**: HTTPの返事、タイマー | Thread。計算は速くならないが、待ち時間が重なる |

どちらもすぐに始まり、`Ract::Task`を返します。`value`で結果を待ちます。中で起きた例外は、`value`を呼んだ所で、元のクラスのまま上がります。

このプログラムは、ractを入れたCRuby 4.1でも、同じに動きます。

**試作です。** 版の付いたリリースはなく、使い方が変わることがあります。ここに書いたことは、ract 1.1.0とPicoRuby `bfe79ff`の組み合わせを、Linux（x86_64）で確かめたものです。

## 向いていること

- **店舗別や月別のCSV、日ごとのログを、まとめて集計する。** 1つが数十ミリ秒以上かかる仕事を、いくつも同時に進める使い方です。
- **できた物から順に使う。** 画像を何枚も変換し、終わった物から保存するような処理です。
- **時間切れや中止がある。** 「5秒で集まった分だけで答える」のような処理を、`select`と`context`で書けます。

次の場合は、ほかの書き方が向きます。

| 場面 | 向く書き方 |
|---|---|
| 1件が数ミリ秒で終わる仕事が、何千件もある | 数十ミリ秒の束にまとめてから`go`に渡す。または`Ractor`を直に使う |
| 1つの係がずっと動いて、メッセージを受け続ける（WebSocketの接続など） | `Ractor`を直に使う。チャネルは、間に入る係を1つ通るぶん遅い |
| APIやデータベースを待つだけ | `async def`か、PicoRubyに元からある`Task` |

## 動く環境

| 環境 | 確かめたこと |
|---|---|
| Linux（x86_64） | テストが全部通る |
| macOS、wasm、ESP32など | 試していない |
| mruby/c版のPicoRuby（FemtoRuby） | **未対応。** 土台の[picoruby-ractor](https://github.com/minishibakobo/picoruby-ractor)が対応していないため。今後の課題です |

## 動かす

ビルドに、Git、CRuby（3.3で確かめました）、GCCを使います（Ubuntuなら`git ruby rake gcc make`）。このリポジトリ、picoruby-ractor、PicoRubyの3つを隣に並べて、ビルドします。ractは、ビルドの途中で自動で取ってきます。

```sh
git clone https://github.com/minishibakobo/picoruby-ract
git clone https://github.com/minishibakobo/picoruby-ractor
git clone https://github.com/picoruby/picoruby
cd picoruby
git checkout bfe79ff14051f0820415361abd3821a69392cfed   # 動作を確かめた版
git submodule update --init --recursive --depth 1
MRUBY_CONFIG="$PWD/../picoruby-ract/build_config/host.rb" rake all
build/ract/bin/picoruby ../picoruby-ract/examples/01_go.rb
```

`[500, 1000, 1500, …, 6000]`と出れば動いています。ほかの見本は[examples/](examples)にあります。

## 自分のビルドに入れる

PicoRubyは、組み込むgemをbuild configというRubyのファイルに書いてビルドします。`conf.gem`や`conf.gembox`が並んでいる所に、次の2行を足します。ractの取り寄せも、使うgemの追加や設定も、このgemが自分でします。

```ruby
conf.gem gemdir: "/path/to/picoruby-ractor/gems/picoruby-ractor"
conf.gem gemdir: "/path/to/picoruby-ract"
```

プログラムの先頭には`require 'ract'`と書きます。書かなければ、組み込んであっても何も起きません。`require 'ract/global'`と書くと、`include Ract::Async`なしで、どのクラスでも`go`と`async def`が使えます。

ractの本体は、このリポジトリに入っていません。最初のビルドのときに、CRubyに付いてくる`gem`コマンドがRubyGemsから1.1.0を取ってきて、PicoRubyの`build/repos/`に置きます。2回目からのビルドでは取りに行きません。

ビルドする機械からRubyGemsにつながらないときは、つながる機械で取って移し、その場所を`RACT`で渡します。

```sh
gem fetch ract --version 1.1.0 && gem unpack ract-1.1.0.gem   # ract-1.1.0/ ができる
RACT=/path/to/ract-1.1.0 MRUBY_CONFIG=... rake all
```

## ほかに書けること

| したいこと | 書き方 |
|---|---|
| 1つ始めて、後で受け取る | `task = Ract.go { … }`、`task.value` |
| 全部待って、順に受け取る | `Ract.all(tasks)`、`Ract.all(tasks, timeout: 5)` |
| 値を渡し合う | `ch = Ract.make(:chan, 10)`、`ch << 1`、`ch.take`、`ch.each { … }`、`ch.close` |
| 結果は要らず、終わりだけ待つ | `wg = Ract.make(:wait_group)`、`wg.go { … }`、`wg.wait` |
| 最初に来た物を選ぶ | `case Ract.select(a, b, after: 5)`、`in [^a, value]`、`in :timeout` |
| 時間切れや中止を伝える | `Ract.context(timeout: 5) { \|ctx\| … }`、`ctx.check`、`ctx.sleep(1)` |
| 終わりに片付ける | `go`か`async def`の中で`defer { … }` |

書き方はCRubyのractと同じです。詳しくは[ractの文書](https://github.com/thadeu/ract/blob/main/docs/README.md)（英語）を読んでください。RailsとSidekiqの章は、PicoRubyには当てはまりません。メソッドの型は[sig/ract.rbs](sig/ract.rbs)にあります。

## goの中の決まり

CRubyのractと同じ決まりです。

- 届くのは、凍結した写しです。外の配列に足そうとすると`FrozenError`になります。新しい値を返してください。
- 後で値が変わる変数は使えません（`Ract::IsolationError`）。`value = n`のように、別の変数に入れてから使います。
- 開いたファイルやソケットは渡せません。パスを渡して、中で開きます。
- `LIST = ["a"]`のように書き換えられる物が入った定数は読めません。`LIST = Ractor.make_shareable(["a"])`と書けば読めます。
- `@変数`やメソッドを使うと、オブジェクトを丸ごと写します。大きな物を抱えたクラスでは、要る値だけを先に変数へ入れます。

## CRubyと違うところ

**`go`の中で使えない物**があります。メインでは、どれもふだんどおり使えます。条件はpicoruby-ractorとPicoRubyの作りから来ていて、例はこの版でのものです。全部ではありません。

| 条件 | 例 | 代わりに |
|---|---|---|
| Threadを作る | `async def`のメソッド、`ctx.on_cancel`、`Thread.new`（`Ractor::Error`） | `go`の中でさらに`go`を使う |
| picoruby-ractorが、Ractorの中に入れていないgemを使う | `Regexp`と正規表現リテラル、`Mutex`、`Dir`（`Ractor::Error`） | `split(',')`や`index`を使う。`Dir`の一覧はメインで作って渡す |
| メインだけが持つ物を読む | `ENV`（`Ractor::IsolationError`） | 値を変数に入れてから使う |

ほかに、次の違いを確かめています。

- **メインで`go`を始めるのに、1回で約10ミリ秒かかります**（`go`の中で始めると約0.1ミリ秒。4コアの機械での目安）。何十個も始めるときは、1つの`go`の中から始めます。
- `async def`で、コマンドの出力（`` `cmd` ``、`IO.popen`）やパイプを読むと、待ち時間が重なりません。その間、ほかのThreadも止まります。HTTP、`system`、`sleep`は重なります。
- `trap`で受けられないシグナルがあります。例えば`TERM`は、`trap('TERM')`と書いても、来るとそのまま終わります。`INT`（Ctrl+C）は受けられます。
- `async def`がまだ動いているうちにプログラムが終わると、`thread killed`という例外の文が標準エラー出力に出ます。終わり方は同じです。
- `Thread.report_on_exception = false`にしても、`go`の中の例外は標準エラー出力に出ます。
- `require 'timeout'`はPicoRubyにありません。`timeout:`の引数か`context`を使います。
- 組み込みのメソッドが出す例外の文が違うことがあります（`Integer("ten")`など）。
- `require 'ract'`すると、CRubyにあってPicoRubyにない`Numeric#real?`が増えます。

## 開発

中の作りと、ractの新しい版への上げ方は[docs/design.md](docs/design.md)にあります。

## ライセンス

MITです。ビルドしたPicoRubyには[ract](https://github.com/thadeu/ract)が入ります。ractもMITで、著作権はThadeu Esteves Jrさんにあります。
