# Under construction

# Enhanced GAME80IC on CP/M
We have enhanced the functionality of GAME80IC so that BDOS CALL can be called from the GAME program.

https://github.com/user-attachments/assets/450c1c4d-3c97-4e06-bc24-a4a85abaea91

# はじめに
<br>
GAME80ICは、GAME80インタプリタとGAME80コンパイラを一つにまとめたものです。<br>

[EMUZ80-MON Rev.B03](https://github.com/akih-san/EMUZ80-MON/tree/main/Rev.B03) で初めて公開しました。
その後、[GAME and VTL for CP/M](https://github.com/akih-san/GAME-and-VTL-for-CP-M/tree/main)で
CP/M上で動くGAME80ICを公開しました。<br>
<br>
今回、GAME80ICに、以下の機能拡張を追加し、Ver.04としました。<br>
<br>
(1) GAME80IC起動時に、*__プログラムファイル__*、または *__バイナリファイル__* を *__ロードする機能__* <br>
(2) 起動後に、コマンドで *__プログラムファイル__*、または *__バイナリファイル__* を *__ロード、セーブする機能__* <br>
(3) プログラムで、*__CP/MのBDOS CALLを呼び出す機能__* <br>
<br>
※Ver.04からは、Z80のコードを使っているので、8080、8085では動作しません。<br>
<br>
  
# 1. GAME（GAME言語）とは？

### (1) 概要

    1978年に大西博氏によって『月刊アスキー』誌上で発表された、Tiny BASICをベースにした
    記号化プログラミング言語です（General Algorithmic Micro Expressions の略）。

    当初はモトローラ6800用として登場しましたが、1979年1月号の『GAME80』（8080系用）を皮切りに、
    Z80（『GAME-Z80』）、6502（『GAME65』）など、当時の主要なあらゆるCPUへと次々に移植されました。

### (2) 特徴

    ・予約語（GOTOやPRINTなど）を「#」「?」などの1文字の記号に置き換えることで、
      メモリ消費を極限まで抑えつつ高速に動作する。

    ・メモリの直接操作が可能で、８ビット、１６ビット単位のポインタ的な　使い方が出来る。
      （PEEK、POKEより柔軟性が高い操作が出来る）。
      
    ・GAMEから機械語の呼び出しが出来る。メモリ操作と相まってGAMEと機械語のI/Fを簡単に
      取ることが出来る。
      当時のパソコンのシステム領域に直接アクセスすることが出来たので、アクションゲームや
      システムプログラムを作るのに最適でした。

### (3) GAME80、GAME80コンパイラについて

    GAME80は、高岡洋一さんによってTK-80BS用に作成されたもので、ASCII誌の1979年1月号に掲載されました。
    ソースコードは公開されていないみたいです。

    GAME80コンパイラは、日本のソフトウェアエンジニア・実業家の中島聡さんが、高校生の頃に作成しました。
    （月刊アスキー1979年9月号）に掲載

   [言語「GAME」との出会い](https://gihyo.jp/lifestyle/serial/01/software_is_beautiful/0033)<br>
   [Game80 Compiler](https://github.com/snakajima/game-compiler)<br>

    エンジニア・プログラマのJun Mizutani氏のソフトウェア公開サイトで詳しく解説されています。

   [GAME80コンパイラ解説](https://www.mztn.org/rvtl/game80.html)<br>

### (4) GAME言語の文法

文法については、[GAME言語文法](https://github.com/akih-san/Enhanced-GAME80IC-on-CP-M/blob/main/GAME_Syntax.md)を参照。

# 2. GAME80IC

GAME80ICは、GAME80インタプリタとGAME80コンパイラを一つにまとめたものです。[EMUZ80-MON Rev.B03](https://github.com/akih-san/EMUZ80-MON/tree/main/Rev.B03) で初めて公開しました。<br>
その後、[GAME and VTL for CP/M](https://github.com/akih-san/GAME-and-VTL-for-CP-M/tree/main)で、CP/M上で動くGAME80ICを公開しました。<br>
最新版のVer.04ではファイルのロード／セーブと、プログラムでCP/MのBDOS CALLを呼び出す機能を追加しています。

## (1) GAME80ICで追加された機能

追加された機能については、[GAME80IC追加機能](https://github.com/akih-san/Enhanced-GAME80IC-on-CP-M/blob/main/game80ic_additional_features.md)を参照。
<br><br>

## (2) BDOS CALL呼び出し機能を使ったサンプルプログラム

BDOS CALLを使った[サンプルプログラム](https://github.com/akih-san/Enhanced-GAME80IC-on-CP-M/tree/main/RunCPM/cpm/D/0)として、

    (1) DIR.GAM　－　ディスク内容を表示する
    (2) LOADF.GAM　－　ファイルを指定したメモリアドレスにロードし、ダンプする
    (3) HEXWRT.GAM　－　指定したアドレスのメモリ内容をインテルHEXファイルとしてライトする
    (4) RENUM.GAM　－　指定したGAMEプログラムファイルを読み込んで、行番号をリナンバーしファイル（拡張子はREM）に書き出す。

を、用意しました。<br>
拡張子を便宜上「GAM」としていますが、GAME80ICでは拡張子を意識していません。プログラムファイルは単なるテキストファイルです。<br>
<br>

### DIR.GAM　－　ディスク内容を表示する

https://github.com/user-attachments/assets/2556d5db-e52e-4dae-80b7-3e5536b437d8

### LOADF.GAM　－　ファイルを指定したメモリアドレスにロードし、ダンプする

https://github.com/user-attachments/assets/3aaddecc-dc0f-4da4-a3d5-e545bd7cc5b5

