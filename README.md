# Under construction

# Enhanced-GAME80IC-on-CP-M
We have enhanced the functionality of GAME80IC so that BDOS CALL can be called from the GAME program.




1. GAME（GAME言語）とは？

（概要） 

    1978年に大西博氏によって『月刊アスキー』誌上で発表された、Tiny BASICをベースにした
    記号化プログラミング言語です（General Algorithmic Micro Expressions の略）。

    当初はモトローラ6800用として登場しましたが、1979年1月号の『GAME80』（8080系用）を皮切りに、
    Z80（『GAME-Z80』）、6502（『GAME65』）など、当時の主要なあらゆるCPUへと次々に移植されました。

 (特徴)

    ・予約語（GOTOやPRINTなど）を「#」「?」などの1文字の記号に置き換えることで、
      メモリ消費を極限まで抑えつつ高速に動作する。

    ・メモリの直接操作が可能で、８ビット、１６ビット単位のポインタ的な　使い方が出来る。
      （PEEK、POKEより柔軟性が高い操作が出来る）。
      
    ・GAMEから機械語の呼び出しが出来る。メモリ操作と相まってGAMEと機械語のI/Fを簡単に
      取ることが出来る。
      当時のパソコンのシステム領域に直接アクセスすることが出来たので、アクションゲームや
      システムプログラムを作るのに最適だったようです。

＜GAME80、GAME80コンパイラについて＞

GAME80は、高岡洋一さんによってTK-80BS用に作成されたもので、ASCII誌の1979年1月号に掲載されました。
ソースコードは公開されていないみたいです。

GAME80コンパイラは、日本のソフトウェアエンジニア・実業家の中島聡さんが、高校生の頃に作成しました。
（月刊アスキー1979年9月号）に掲載

https://gihyo.jp/lifestyle/serial/01/software_is_beautiful/0033
https://github.com/snakajima/game-compiler

エンジニア・プログラマのJun Mizutani氏のソフトウェア公開サイトで詳しく解説されています。
https://www.mztn.org/rvtl/game80.html

＜GAME80文法＞
GAME言語の文法ですが、https://www.mztn.org/game86/から引用させてもらいました。
私なりに理解した内容を、補足で追加してあります。

