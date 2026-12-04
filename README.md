# Under construction

# Enhanced GAME80IC on CP/M
We have enhanced the functionality of GAME80IC so that BDOS CALL can be called from the GAME program.

# はじめに
<br>
GAME80ICは、GAME80インタプリタとGAME80コンパイラを一つにまとめたものです。<br>

[EMUZ80-MON Rev.B03](https://github.com/akih-san/EMUZ80-MON/tree/main/Rev.B03) で初めて公開しました。
その後、[GAME and VTL for CP/M](https://github.com/akih-san/GAME-and-VTL-for-CP-M/tree/main)で
CP/M上で動くGAME80ICを公開しました。<br>
<br>
今回、GAME80ICに、以下の機能拡張を追加し、Ver.04としました。<br>

  - GAME80IC起動時に、プログラムファイル、またはバイナリファイルをロードする機能
  - 起動後に、コマンドでプログラムファイル、またはバイナリファイルをロード、セーブする機能
  - プログラムで、CP/MのBDOS CALLを呼び出す機能
<br><br>
※Ver.04からは、Z80のコードを使っているので、8080、8085では動作しません。
<br><br>

# 1. GAME（GAME言語）とは？

### 概要

    1978年に大西博氏によって『月刊アスキー』誌上で発表された、Tiny BASICをベースにした
    記号化プログラミング言語です（General Algorithmic Micro Expressions の略）。

    当初はモトローラ6800用として登場しましたが、1979年1月号の『GAME80』（8080系用）を皮切りに、
    Z80（『GAME-Z80』）、6502（『GAME65』）など、当時の主要なあらゆるCPUへと次々に移植されました。

### 特徴

    ・予約語（GOTOやPRINTなど）を「#」「?」などの1文字の記号に置き換えることで、
      メモリ消費を極限まで抑えつつ高速に動作する。

    ・メモリの直接操作が可能で、８ビット、１６ビット単位のポインタ的な　使い方が出来る。
      （PEEK、POKEより柔軟性が高い操作が出来る）。
      
    ・GAMEから機械語の呼び出しが出来る。メモリ操作と相まってGAMEと機械語のI/Fを簡単に
      取ることが出来る。
      当時のパソコンのシステム領域に直接アクセスすることが出来たので、アクションゲームや
      システムプログラムを作るのに最適でした。

### GAME80、GAME80コンパイラについて

    GAME80は、高岡洋一さんによってTK-80BS用に作成されたもので、ASCII誌の1979年1月号に掲載されました。
    ソースコードは公開されていないみたいです。

    GAME80コンパイラは、日本のソフトウェアエンジニア・実業家の中島聡さんが、高校生の頃に作成しました。
    （月刊アスキー1979年9月号）に掲載

    https://gihyo.jp/lifestyle/serial/01/software_is_beautiful/0033
    https://github.com/snakajima/game-compiler

    エンジニア・プログラマのJun Mizutani氏のソフトウェア公開サイトで詳しく解説されています。
    https://www.mztn.org/rvtl/game80.html

# 2. GAME80の文法

GAME言語の文法ですが、Jun Mizutani氏の[GAME86 Compiler](https://www.mztn.org/game86/)から引用させてもらいました。
私なりに理解した内容を、補足で追加してあります。

|要素      |表記           |補足                                                      |
|----------|---------------|----------------------------------------------------------|
|  行番号  |  1 〜 32767   |                                                          |
|10進定数  |-32768 〜 32767|32768～65535を指定できるが、内部的に負の数として扱われる<br>(例）<br>10 ;=65535<10 "pinpon" #=-1<br>20 "BuBuu"<br><br>#=1pinpon     |
|16進定数  |$0000 〜 $FFFF |                                                          |
|文字定数  | "文字"        |(例）<br>10 T="A" $=T<br><br>#=1<br>A                   |
| 変数名   |A 〜 Z         |冗長形（ABC等）は先頭1文字が有効<br>ABCは、Aと同義           |
| 定数     |10進定数<br>16進定数<br>文字定数  |                                         |
| 変数     |変数名<br>1バイト配列<br>2バイト配列    |                                    |
| 1バイト配列| 変数名:式 )   |変数の値 + 式の値 のアドレスの内容(8 bit)を値とする<br>(例）<br>10 P=$3000<br>20 I=0,9 P:I)=0 @=I+1<br><br>#=1<br>$3000～$3009番地のメモリ内容を０にクリアする     |                      
