# picoruby-ractの作り

> **対象**: このgemを直す人。使うだけなら[README](../README.md)で足ります

書いてあるのは、このページと同じコミットのコードと、ract 1.1.0、PicoRuby `bfe79ff`のことです。どれかが変われば変わります。

## 部品

```
使う人のプログラム
  picoruby-ract            require 'ract' で入る
    （ractのgem）            本体。ビルドのときに取ってくる。1文字も変えない
    mrblib/ract/isolate.rb   本体の同じ名前のファイルに代わる物
    mrblib/ract/thread.rb    Ractorの中のThreadとMutexの代わり
    mrblib/numeric.rb        PicoRubyにない Numeric#real?
  picoruby-ract-global     require 'ract/global' で入る（gems/）
  picoruby-proc-self       Proc#uses_self?（gems/）。ractを知らない、独立したgem
picoruby-ractor            Ractor。ractのための物は何も入れない
```

ractは、`Ractor.new`、`Ractor::Port`、`Ractor.shareable_proc`、`Ractor.make_shareable`など、CRuby 4.1のRactorの言葉だけでほとんどが書かれています。picoruby-ractorに同じ言葉があるので、本体の多くはそのまま動きます。このgemが持つのは、Ractorの言葉の外にある物だけです。

## 守っていること

1. **ractの本体は持たず、変えない。** 直したい所があれば、同じ名前のファイルを`mrblib/ract/`に置きます。`mrbgem.rake`が、`ract.rb`の`require`の順にファイルを並べ、`mrblib/`に同じ名前があればそちらを入れます。後から上書きする書き方はしません。
2. **使わないプログラムに影響しない。** `lazy_init`にしてあり、`require 'ract'`するまで何も初期化しません。外のクラスに足すのは`Numeric#real?`だけで、PicoRubyに入れば何もしません。
3. **使う人の書き方はCRubyのractと同じにする。** 違いが残る所はREADMEに書きます。
4. **使う側の設定は2行のまま保つ。** 要るgemは`mrbgem.rake`の依存に書き、ractは自分で取ってきます。

## それぞれの理由

**ractを`gem fetch`で取る理由。** ractのgemはCRuby 4.1以上のための物で、`gem install`やBundlerは、ビルドに使う古いCRubyでは断ります。`gem fetch`は、版の条件を見ずにgemのファイルだけを取ります（RubyGems 3.5で確かめました）。`ract_gem.rb`が、版とSHA256を決めておき、違えば止まります。中身を出し終えてから名前を付けるので、途中で止めたビルドの書きかけは使われません。置き場は、PicoRubyがほかのgemを取ってきて置くのと同じ`build/repos/ビルドの名前/`で、`rake clean`では消えず、`rake deep_clean`で消えます。

ファイルの一覧と順番は`ract.rb`から読むので、`mrbgem.rake`を読む時点で本体が要ります。取るのは最初の1回だけです。

**Isolateを置き換える理由。** `go`のブロックに、変数と`self`の写しを渡す所です。元のファイルは、ブロックが`self`を使うかを`RubyVM::InstructionSequence`の命令列から調べ、エラー文を正規表現で読みます。1つ目はCRubyにしかなく、2つ目はRactorの中で使えません。そこで、`Proc#uses_self?`と、文字列のメソッドに替えました。ほかの流れは元と同じです。

`swap`は、変数の中身を少しの間だけ写しに入れ替えます。その間にほかのThreadが読むと写しが見えるので、`without_others`が自分の`Task`の優先度を上げて、交代を止めます。`Thread#priority=`を使わないのは、メインのThreadでは`Task`に伝わらないからです。優先度を戻しただけではほかの`Task`に順番が回らないので、最後に`Thread.pass`を呼びます。

**ThreadとMutexの代わりがある理由。** ractは、`defer`の置き場などに`Thread.current[]`を使い、`Ract::Task`は鍵を1つ持ちます。picoruby-ractorのRactorの中には、どちらもありません。`Ract::Thread`と`Ract::Mutex`を置くと、`module Ract`の中に書かれたコードは、外の同じ名前より先にこちらを見つけます。メインでは本物を渡します。`private_constant`なので、使う人のコードからは見えません。

**`Proc#uses_self?`が別のgemである理由。** バイトコードを読むCが要り、ractと関係なく使えるからです。命令を足したり変えたりしたmrubyに上げたら、`self`に触る命令の一覧（`uses_self.c`の`switch`）を見直します。

**`ract/global`が別のgemである理由。** PicoRubyのgemは、中のRubyが一度に全部入ります。`Object`への`include`は`require 'ract/global'`まで待つ必要があるので、分けました。中身は本体の`ract/global.rb`と同じ2行です。

**`ractor_safe?`を外から付ける理由。** ractはRactorの中でも`Binding`、ファイナライザ、`ObjectSpace::WeakKeyMap`を使います。picoruby-ractorは、確かめたgemだけをRactorの中に入れます。`mrbgem.rake`の`build_settings`で印を付けている4つは、書き換わる`static`変数がないことをソースで確かめました。PicoRubyを上げたら確かめ直します。picoruby-ractorの`safe_gems`に入れば、この印は要りません。

## 直した後

picoruby-ractorとPicoRubyを隣に置いて、このリポジトリの中で動かします。

```sh
rake test                                  # 変わった所をビルドし、テストする
rake compat CRUBY=/path/to/ruby-4.1        # 同じプログラムをCRubyでも動かし、出力を比べる
rake asan                                  # Cを変えた後
```

`rake compat`に`RACT=/path/to/ract`（ractの作業ツリー）を足すと、ractの文書にある出力つきの例も動かします。この版では、53本中5本が違います。原因は次のとおりです。

| 例 | 原因 |
|---|---|
| `README.md:16` | このビルドに`mruby-bigint`がない。PicoRubyの`build_config/default.rb`では同じになる |
| `chans.md:118` | `timeout`ライブラリがない |
| `contexts.md:145` | パイプを読む間、ほかのThreadも止まる |
| `contexts.md:168` | `trap('TERM')`が効かない（PicoRubyの側） |
| `errors.md:13` | `Integer("ten")`の例外の文が違う |

## ractの新しい版に上げる

1. `gem fetch ract --version 新しい版`で取り、`gem unpack`で中身を出す。
2. 今の版と`diff -r`で比べる。`lib/ract/isolate.rb`の変更は`mrblib/ract/isolate.rb`に写す。`lib/ract/global.rb`の変更は`gems/picoruby-ract-global`に写す。
3. `Thread`、`Mutex`、`RubyVM`、正規表現を使う所が増えていないかを探す。

   ```sh
   grep -rnE 'Thread|Mutex|RubyVM|=~|match|\[/' ract-新しい版/lib
   ```

4. `ract_gem.rb`の`VERSION`と`SHA256`を替える。SHA256は`sha256sum ract-新しい版.gem`で出し、ractのGitHubのリリースにある同じ名前のファイルとも一致することを確かめる。
5. `rake test`と`rake compat`を流す。文書にある版の番号と、`sig/ract.rbs`を直す。
