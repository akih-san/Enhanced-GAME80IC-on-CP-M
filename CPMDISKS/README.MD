DRIVEJ.DSKは、CP/Mのディスクイメージファイルです。<br>
<br>
セクター長 128バイト<br>
128セクター／１トラック<br>
トラック数 255<br>
ブロックサイズ 2048<br>
スキュー 0<br>
<br>
;<br>
;       disk parameter block for harddisk<br>
;<br>
HDBLK:<br>
    DEFW    128     ;sectors per track<br>
    DEFB    4       ;block shift factor<br>
    DEFB    15      ;block mask<br>
    DEFB    0       ;extent mask<br>
    DEFW    2039    ;disk size-1<br>
    DEFW    1023    ;directory max<br>
    DEFB    255     ;alloc 0<br>
    DEFB    255     ;alloc 1<br>
    DEFW    0       ;check size<br>
    DEFW    0       ;track offset<br>

ディスクの内容は、[RunCPM/cpm/D/0](RunCPM/cpm/D/0)になります。<br>

[EMUZ80PIC_SD](https://github.com/akih-san/EMUZ80PIC_SD/tree/main)のSBCで動作確認しました。<br>

