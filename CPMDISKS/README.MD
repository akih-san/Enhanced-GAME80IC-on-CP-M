DRIVEJ.DSKは、CP/Mのディスクイメージファイルです。<br>
<br>
セクター長 128バイト<br>
128セクター／１トラック<br>
トラック数 255<br>
ブロックサイズ 2048<br>
スキュー 0<br>
<br>

    ;
    ;       disk parameter block for harddisk
    ;
    HDBLK:
        DEFW    128     ;sectors per track
        DEFB    4       ;block shift factor
        DEFB    15      ;block mask
        DEFB    0       ;extent mask
        DEFW    2039    ;disk size-1
        DEFW    1023    ;directory max
        DEFB    255     ;alloc 0
        DEFB    255     ;alloc 1
        DEFW    0       ;check size
        DEFW    0       ;track offset

    ディスクの内容は、[RunCPM/cpm/D/0](RunCPM/cpm/D/0)になります。

![](/photo/IMG_20261218_155644806.jpg)
![](/photo/IMG_20261220_162813894.jpg)
<br>
動作確認は、[SuperMEZ80-SPI](https://github.com/hanyazou/SuperMEZ80-SPI)、および、[EMUZ80PIC_SD](https://github.com/akih-san/EMUZ80PIC_SD/tree/main)のSBCで動作確認しました。
<br><br>
[hanyazou](https://github.com/hanyazou)さんの[SuperMEZ80-SPI](https://github.com/hanyazou/SuperMEZ80-SPI)については、[SuperMEZ80](https://github.com/hanyazou/SuperMEZ80)からご覧になったほうがよいでしょう。詳しく説明されています。
