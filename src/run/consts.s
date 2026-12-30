; made by tools/make_consts.py: the powers of ten from 0 to 38, then the constants
c_one = 39
c_m1 = 40
c_half = 41
c_ten = 42
c_log2e = 43
c_2pi = 44
c_r3 = 45
c_pi6 = 46
c_pi2 = 47
c_pi = 48
c_ln2a = 49
c_ln2b = 50
c_pi2a = 51
c_pi2b = 52
c_exp = 53
c_expn = 9
c_ln = 63
c_lnn = 6
c_sin = 70
c_sinn = 6
c_cos = 77
c_cosn = 6
c_atn = 84
c_atnn = 7
tens:
        .byte $81,$00,$00,$00,$00,$00    ; 1E0
        .byte $84,$00,$00,$00,$00,$20    ; 1E1
        .byte $87,$00,$00,$00,$00,$48    ; 1E2
        .byte $8A,$00,$00,$00,$00,$7A    ; 1E3
        .byte $8E,$00,$00,$00,$40,$1C    ; 1E4
        .byte $91,$00,$00,$00,$50,$43    ; 1E5
        .byte $94,$00,$00,$00,$24,$74    ; 1E6
        .byte $98,$00,$00,$80,$96,$18    ; 1E7
        .byte $9B,$00,$00,$20,$BC,$3E    ; 1E8
        .byte $9E,$00,$00,$28,$6B,$6E    ; 1E9
        .byte $A2,$00,$00,$F9,$02,$15    ; 1E10
        .byte $A5,$00,$40,$B7,$43,$3A    ; 1E11
        .byte $A8,$00,$10,$A5,$D4,$68    ; 1E12
        .byte $AC,$00,$2A,$E7,$84,$11    ; 1E13
        .byte $AF,$80,$F4,$20,$E6,$35    ; 1E14
        .byte $B2,$A0,$31,$A9,$5F,$63    ; 1E15
        .byte $B6,$04,$BF,$C9,$1B,$0E    ; 1E16
        .byte $B9,$C5,$2E,$BC,$A2,$31    ; 1E17
        .byte $BC,$76,$3A,$6B,$0B,$5E    ; 1E18
        .byte $C0,$89,$04,$23,$C7,$0A    ; 1E19
        .byte $C3,$AC,$C5,$EB,$78,$2D    ; 1E20
        .byte $C6,$17,$B7,$26,$D7,$58    ; 1E21
        .byte $CA,$6E,$32,$78,$86,$07    ; 1E22
        .byte $CD,$09,$3F,$16,$68,$29    ; 1E23
        .byte $D0,$CD,$CE,$1B,$C2,$53    ; 1E24
        .byte $D4,$40,$61,$51,$59,$04    ; 1E25
        .byte $D7,$90,$B9,$A5,$6F,$25    ; 1E26
        .byte $DA,$F4,$27,$8F,$CB,$4E    ; 1E27
        .byte $DE,$F9,$78,$39,$3F,$01    ; 1E28
        .byte $E1,$37,$D7,$07,$8F,$21    ; 1E29
        .byte $E4,$04,$CD,$C9,$F2,$49    ; 1E30
        .byte $E7,$45,$40,$7C,$6F,$7C    ; 1E31
        .byte $EB,$2B,$A8,$AD,$C5,$1D    ; 1E32
        .byte $EE,$35,$12,$19,$37,$45    ; 1E33
        .byte $F1,$C2,$56,$DF,$84,$76    ; 1E34
        .byte $F5,$39,$96,$0B,$13,$1A    ; 1E35
        .byte $F8,$C9,$7B,$CE,$97,$40    ; 1E36
        .byte $FB,$BB,$1A,$C2,$BD,$70    ; 1E37
        .byte $FF,$B4,$50,$99,$76,$16    ; 1E38
        .byte $81,$00,$00,$00,$00,$00    ; one
        .byte $81,$00,$00,$00,$00,$80    ; m1
        .byte $80,$00,$00,$00,$00,$00    ; half
        .byte $84,$00,$00,$00,$00,$20    ; ten
        .byte $81,$5C,$29,$3B,$AA,$38    ; log2e
        .byte $80,$4E,$6E,$83,$F9,$22    ; 2pi
        .byte $81,$C2,$42,$D7,$B3,$5D    ; r3
        .byte $80,$6C,$C1,$91,$0A,$06    ; pi6
        .byte $81,$21,$A2,$DA,$0F,$49    ; pi2
        .byte $82,$21,$A2,$DA,$0F,$49    ; pi
        .byte $80,$00,$F4,$17,$72,$31    ; ln2a
        .byte $62,$F2,$6A,$DE,$73,$74    ; ln2b
        .byte $81,$00,$80,$DA,$0F,$49    ; pi2a
        .byte $67,$D3,$08,$A3,$85,$08    ; pi2b
        .byte $6E,$DF,$42,$C6,$70,$39    ; exp
        .byte $71,$50,$B9,$53,$BF,$50    ; exp
        .byte $74,$49,$2C,$CA,$0C,$50    ; exp
        .byte $77,$16,$8F,$15,$0B,$36    ; exp
        .byte $7A,$EE,$91,$88,$88,$08    ; exp
        .byte $7C,$84,$C4,$AA,$AA,$2A    ; exp
        .byte $7E,$A8,$AA,$AA,$AA,$2A    ; exp
        .byte $7F,$F4,$FF,$FF,$FF,$7F    ; exp
        .byte $81,$00,$00,$00,$00,$00    ; exp
        .byte $81,$00,$00,$00,$00,$00    ; exp
        .byte $7E,$2E,$6C,$F0,$BB,$2C    ; ln
        .byte $7E,$89,$5A,$F1,$8A,$39    ; ln
        .byte $7E,$33,$F9,$99,$91,$63    ; ln
        .byte $7F,$D1,$00,$20,$49,$12    ; ln
        .byte $7F,$AB,$D2,$CC,$CC,$4C    ; ln
        .byte $80,$A9,$AA,$AA,$AA,$2A    ; ln
        .byte $82,$00,$00,$00,$00,$00    ; ln
        .byte $60,$E5,$0A,$C9,$C2,$2E    ; sin
        .byte $67,$6F,$D3,$18,$2F,$D7    ; sin
        .byte $6E,$62,$94,$1A,$EF,$38    ; sin
        .byte $74,$D0,$CD,$00,$0D,$D0    ; sin
        .byte $7A,$88,$88,$88,$88,$08    ; sin
        .byte $7E,$AB,$AA,$AA,$AA,$AA    ; sin
        .byte $81,$00,$00,$00,$00,$00    ; sin
        .byte $64,$0F,$EB,$9D,$C4,$0D    ; cos
        .byte $6B,$66,$17,$9D,$EF,$93    ; cos
        .byte $71,$5E,$F7,$FB,$0C,$50    ; cos
        .byte $77,$DA,$B1,$60,$0B,$B6    ; cos
        .byte $7C,$A7,$AA,$AA,$AA,$2A    ; cos
        .byte $80,$00,$00,$00,$00,$80    ; cos
        .byte $81,$00,$00,$00,$00,$00    ; cos
        .byte $7C,$07,$1F,$C8,$12,$D5    ; atn
        .byte $7D,$43,$C5,$42,$32,$1A    ; atn
        .byte $7D,$FD,$A9,$9C,$FB,$B9    ; atn
        .byte $7D,$ED,$4E,$86,$8C,$63    ; atn
        .byte $7E,$FA,$9D,$20,$49,$92    ; atn
        .byte $7E,$B9,$C3,$CC,$CC,$4C    ; atn
        .byte $7F,$A7,$AA,$AA,$AA,$AA    ; atn
        .byte $81,$00,$00,$00,$00,$00    ; atn
far_end:
