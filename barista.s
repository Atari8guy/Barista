; =====================================================================
;  BARISTA  -  Atari 8-bit, 16K, 6502 assembly (ca65)
;  Move between stations with the joystick, FIRE to use a station.
;  CUP -> add ingredients in the order shown -> SERVE.
;  Score = orders served. 3 lives: a wrong order or a timed-out
;  ticket costs one.
;
;  Memory: code/data $2000-$2BFF, display list + screen $2C00,
;          charset $3000 (1K), player/missile $3400-$37FF.
;  Everything sits below $3800, so it runs on a 16K machine.
; =====================================================================

; ---------------------------------------------------------------- OS / HW
RTCLOK2 = $14
ATRACT  = $4D
SDMCTL  = $022F
SDLSTL  = $0230
GPRIOR  = $026F
STICK0  = $0278
STRIG0  = $0284
PCOLR0  = $02C0
COLOR0  = $02C4
CHBAS   = $02F4
HPOSP0  = $D000
SIZEP0  = $D008
SIZEM   = $D00C
GRACTL  = $D01D
AUDF1   = $D200
AUDC1   = $D201
AUDCTL  = $D208
RANDOM  = $D20A
SKCTL   = $D20F
PMBASE  = $D407

CHSET   = $3000
PMB     = $3400
PM_P0   = PMB+$200
PM_P1   = PMB+$280
PM_P2   = PMB+$300
PM_P3   = PMB+$380

PMY     = 70            ; double-line row of the barista's head
CUP_Y   = PMY+8         ; carried cup, at hand height
X0      = 56            ; horizontal position at the CUP station
XSTEP   = 32            ; distance between stations (colour clocks)
TICK    = 12            ; frames per ticket-timer unit

; ---------------------------------------------------------------- sounds
SFX_CUP    = 0
SFX_TOSS   = 1
SFX_POUR   = 2
SFX_GOOD   = 3
SFX_BAD    = 4
SFX_DING   = 5
SFX_EXPIRE = 6
SFX_ERR    = 7
SFX_OVER   = 8

; ---------------------------------------------------------------- zero page
.segment "ZEROPAGE"
ptr:        .res 2
tmp:        .res 1
tmp2:       .res 1
cnt:        .res 1
slot:       .res 1
slot2:      .res 1
waitc:      .res 1
vars_start:
pos:        .res 1      ; station 0..4
cur_x:      .res 1
tgt_x:      .res 1
anim_cnt:   .res 1
want_frame: .res 1
cur_frame:  .res 1
fire_last:  .res 1
fire_pend:  .res 1
hold:       .res 1      ; 1 = carrying a cup
cuplen:     .res 1
cup:        .res 5      ; 1=espresso 2=milk 3=syrup
score_lo:   .res 1      ; BCD
score_hi:   .res 1
served:     .res 1      ; binary, drives difficulty
lives:      .res 1
tick_cnt:   .res 1
spawn_t:    .res 1
msg_t:      .res 1
best:       .res 1
besttime:   .res 1
tk_len:     .res 4      ; 0 = empty slot
tk_time:    .res 4      ; ticks left
tk_ing:     .res 20     ; 5 per slot
sfx_t:      .res 1
sfx_f:      .res 1
sfx_d:      .res 1
sfx_c:      .res 1
vars_end:

.segment "CODE"

; =====================================================================
start:
        cld
        lda #0
        sta SDMCTL              ; screen off while we set up
        jsr wait_frame
        jsr wait_frame

        ldx #0                  ; ROM chars 0-63 (text) into our set
@cc:    lda $E000,x
        sta CHSET,x
        lda $E100,x
        sta CHSET+$100,x
        inx
        bne @cc
        ldx #7                  ; heart replaces '$'
@ht:    lda heart,x
        sta CHSET+4*8,x
        dex
        bpl @ht
        lda #>CHSET
        sta CHBAS

        ldx #4
@col:   lda pf_colors,x
        sta COLOR0,x
        dex
        bpl @col
        ldx #3
@pc:    lda pm_colors,x
        sta PCOLR0,x
        dex
        bpl @pc

        lda #0
        sta AUDCTL
        lda #3
        sta SKCTL

        lda #0                  ; clear player/missile memory
        tax
@pm:    sta PMB+$100,x
        sta PMB+$200,x
        sta PMB+$300,x
        inx
        bne @pm
        ldx #CUP_SPR_LEN-1
@cup:   lda cup_spr,x
        sta PM_P2+CUP_Y,x
        dex
        bpl @cup
        lda #>PMB
        sta PMBASE
        lda #1                  ; barista layers double width
        sta SIZEP0
        sta SIZEP0+1
        sta SIZEP0+3
        lda #0                  ; cup single width
        sta SIZEP0+2
        sta SIZEM
        ldx #7
@hp:    sta HPOSP0,x            ; all players/missiles off screen
        dex
        bpl @hp
        lda #1                  ; players in front of playfield
        sta GPRIOR
        lda #3
        sta GRACTL

        jsr draw_static
        lda #<dlist
        sta SDLSTL
        lda #>dlist
        sta SDLSTL+1
        lda #$2E                ; normal width, PM DMA (2-line), DL DMA
        sta SDMCTL

; ---------------------------------------------------------------- title
title:
        jsr reset_game
        lda #MSG_START
        jsr show_msg_perm
@w:     jsr wait_frame
        jsr sfx_update
        jsr fire_edge
        beq @w
        jsr clear_msg
        lda #SFX_CUP
        jsr sfx_play

; ---------------------------------------------------------------- game
game_loop:
        jsr wait_frame
        jsr sfx_update
        jsr msg_update
        jsr move_player
        jsr fire_edge
        beq @nf
        lda #1
        sta fire_pend
@nf:    jsr do_fire
        jsr update_tickets
        jsr update_spawn
        jsr draw_player
        lda lives
        bne game_loop

; ---------------------------------------------------------------- game over
        lda #0
        sta hold
        jsr draw_player
        lda #MSG_OVER
        jsr show_msg_perm
        ldy #19                 ; two more lines under the message
@beg:   lda txt_msg_beg1,y
        sta msg_row2,y
        lda txt_msg_beg2,y
        sta msg_row3,y
        dey
        bpl @beg
        lda #SFX_OVER
        jsr sfx_play
        lda #90                 ; short pause so a held button won't skip
        sta waitc
@d:     jsr wait_frame
        jsr sfx_update
        dec waitc
        bne @d
@w2:    jsr wait_frame
        jsr sfx_update
        jsr fire_edge
        beq @w2
        jsr reset_game
        jsr clear_msg
        ldy #19
        lda #0
@clr:   sta msg_row2,y
        sta msg_row3,y
        dey
        bpl @clr
        jmp game_loop

; =====================================================================
; reset_game - clear all game variables and redraw the dynamic parts
; =====================================================================
reset_game:
        lda #0
        ldx #vars_end-vars_start-1
@c:     sta vars_start,x
        dex
        bpl @c
        lda #3
        sta lives
        lda #X0
        sta cur_x
        sta tgt_x
        lda #TICK
        sta tick_cnt
        lda #40
        sta spawn_t
        lda #0                  ; treat FIRE as held: needs a fresh press
        sta fire_last
        lda #$FF
        sta cur_frame
        lda #0
        jsr draw_ticket
        lda #1
        jsr draw_ticket
        lda #2
        jsr draw_ticket
        lda #3
        jsr draw_ticket
        jsr draw_hold
        jsr draw_status
        jmp draw_player

; =====================================================================
; wait_frame - wait for the next vertical blank
; =====================================================================
wait_frame:
        lda RTCLOK2
@w:     cmp RTCLOK2
        beq @w
        lda #0
        sta ATRACT
        rts

; fire_edge - A=1 (Z clear) only on the frame FIRE goes down
fire_edge:
        ldx fire_last
        lda STRIG0
        sta fire_last
        bne @no                 ; not pressed now
        cpx #0
        beq @no                 ; was already down
        lda #1
        rts
@no:    lda #0
        rts

; =====================================================================
; move_player - joystick left/right, glide between stations
; =====================================================================
move_player:
        lda cur_x
        cmp tgt_x
        bne mp_move             ; still walking
        lda STICK0
        and #8
        bne @notr
        lda pos
        cmp #4
        bcs mp_still
        inc pos
        lda tgt_x
        clc
        adc #XSTEP
        sta tgt_x
        jmp mp_move
@notr:  lda STICK0
        and #4
        bne mp_still
        lda pos
        beq mp_still
        dec pos
        lda tgt_x
        sec
        sbc #XSTEP
        sta tgt_x
mp_move:
        lda cur_x
        cmp tgt_x
        beq mp_still
        bcc @right
        sec
        sbc #4
        sta cur_x
        jmp @anim
@right: clc
        adc #4
        sta cur_x
@anim:  inc anim_cnt
        lda anim_cnt
        lsr
        lsr
        and #1
        sta want_frame
        rts
mp_still:
        lda #0
        sta want_frame
        rts

; =====================================================================
; draw_player - update sprite shapes (if frame changed) and positions
; =====================================================================
draw_player:
        lda want_frame
        cmp cur_frame
        beq @pos
        sta cur_frame
        tax
        lda frame_off,x
        tax
        ldy #0
@c:     lda spr_p0,x
        sta PM_P0+PMY,y
        lda spr_p1,x
        sta PM_P1+PMY,y
        lda spr_p3,x
        sta PM_P3+PMY,y
        inx
        iny
        cpy #17
        bne @c
@pos:   lda cur_x
        sta HPOSP0
        sta HPOSP0+1
        sta HPOSP0+3
        lda hold
        beq @nocup
        lda cur_x
        clc
        adc #14
        sta HPOSP0+2
        rts
@nocup: sta HPOSP0+2            ; A = 0
        rts

; =====================================================================
; do_fire - act on a buffered FIRE press once the barista has arrived
; =====================================================================
do_fire:
        lda fire_pend
        beq df_rts
        lda cur_x
        cmp tgt_x
        bne df_rts
        lda #0
        sta fire_pend
        lda pos
        beq act_cup
        cmp #4
        beq act_serve
        tax                     ; 1..3 = ingredient
        lda hold
        bne @h
        lda #MSG_NOCUP
        jsr show_msg
        lda #SFX_ERR
        jmp sfx_play
@h:     ldy cuplen
        cpy #5
        bcc @add
        lda #MSG_FULL
        jsr show_msg
        lda #SFX_ERR
        jmp sfx_play
@add:   txa
        sta cup,y
        inc cuplen
        lda cup_colors,x
        sta PCOLR0+2
        jsr draw_hold
        lda #SFX_POUR
        jmp sfx_play
df_rts: rts

act_cup:
        lda hold
        bne @toss
        lda #1
        sta hold
        lda #0
        sta cuplen
        lda cup_colors
        sta PCOLR0+2
        jsr draw_hold
        lda #SFX_CUP
        jmp sfx_play
@toss:  lda #0
        sta hold
        sta cuplen
        jsr draw_hold
        lda #MSG_TOSS
        jsr show_msg
        lda #SFX_TOSS
        jmp sfx_play

act_serve:
        lda hold
        beq df_rts
        lda cuplen
        bne @chk
        lda #MSG_EMPTY
        jsr show_msg
        lda #SFX_ERR
        jmp sfx_play
@chk:   lda #$FF                ; find matching ticket with least time
        sta best
        sta besttime
        ldx #0
@lp:    lda tk_len,x
        cmp cuplen
        bne @next
        stx tmp
        lda mul5,x
        tay
        ldx #0
@cmp:   lda tk_ing,y
        cmp cup,x
        bne @nomatch
        iny
        inx
        cpx cuplen
        bne @cmp
        ldx tmp
        lda tk_time,x
        cmp besttime
        bcs @next
        sta besttime
        stx best
        jmp @next
@nomatch:
        ldx tmp
@next:  inx
        cpx #4
        bne @lp

        lda #0                  ; the cup leaves your hands either way
        sta hold
        sta cuplen
        jsr draw_hold
        ldx best
        bmi @wrong
        lda #0
        sta tk_len,x
        txa
        jsr draw_ticket
        sed
        lda score_lo
        clc
        adc #1
        sta score_lo
        lda score_hi
        adc #0
        sta score_hi
        cld
        inc served
        bne @ok
        dec served              ; cap at 255
@ok:    jsr draw_status
        lda #MSG_GOOD
        jsr show_msg
        lda #SFX_GOOD
        jmp sfx_play
@wrong: jsr lose_life
        lda #MSG_WRONG
        jsr show_msg
        lda #SFX_BAD
        jmp sfx_play

lose_life:
        lda lives
        beq @z
        dec lives
@z:     jmp draw_status

; =====================================================================
; update_tickets - every TICK frames count down each ticket
; =====================================================================
update_tickets:
        dec tick_cnt
        bne @r
        lda #TICK
        sta tick_cnt
        ldx #0
@lp:    stx slot
        lda tk_len,x
        beq @next
        dec tk_time,x
        bne @draw
        lda #0                  ; timed out
        sta tk_len,x
        jsr lose_life
        lda #MSG_EXPIRED
        jsr show_msg
        lda #SFX_EXPIRE
        jsr sfx_play
@draw:  lda slot
        jsr draw_ticket
@next:  ldx slot
        inx
        cpx #4
        bne @lp
@r:     rts

; =====================================================================
; update_spawn - add new orders; they get longer, faster and shorter-lived
; =====================================================================
update_spawn:
        lda tk_len              ; nothing waiting? hurry the next one
        ora tk_len+1
        ora tk_len+2
        ora tk_len+3
        bne @dec
        lda spawn_t
        cmp #30
        bcc @dec
        lda #30
        sta spawn_t
@dec:   dec spawn_t
        bne @r
        ldx #0
@f:     lda tk_len,x
        beq @found
        inx
        cpx #4
        bne @f
        lda #20                 ; queue full, try again shortly
        sta spawn_t
@r:     rts

@found: stx slot
        ; max length = 2 + served/6, capped at 5
        lda served
        ldy #2
@div:   sec
        sbc #6
        bcc @dd
        iny
        cpy #5
        bne @div
@dd:    sty tmp
        lda RANDOM              ; length is max or max-1
        and #1
        sta tmp2
        lda tmp
        sec
        sbc tmp2
        ldx slot
        sta tk_len,x
        sta cnt
        lda mul5,x
        tay
@ing:   lda RANDOM
        and #3
        beq @ing
        sta tk_ing,y
        iny
        dec cnt
        bne @ing

        ; life in ticks = 128 - 3*served, min 48 (25.6s down to 9.6s)
        lda served
        cmp #27
        bcc @l1
        lda #48
        bne @l2
@l1:    sta tmp
        asl
        adc tmp
        sta tmp
        lda #128
        sec
        sbc tmp
        cmp #48
        bcs @l2
        lda #48
@l2:    ldx slot
        sta tk_time,x

        ; next order in 250 - 5*served frames, min 80
        lda served
        cmp #34
        bcc @i1
        lda #80
        bne @i2
@i1:    sta tmp
        asl
        asl
        adc tmp
        sta tmp
        lda #250
        sec
        sbc tmp
        cmp #80
        bcs @i2
        lda #80
@i2:    sta spawn_t
        lda slot
        jsr draw_ticket
        lda #SFX_DING
        jmp sfx_play

; =====================================================================
; draw_ticket - A = slot 0..3
; =====================================================================
draw_ticket:
        tax
        stx slot2
        lda trow_lo,x
        sta ptr
        lda trow_hi,x
        sta ptr+1
        ldy #39
        lda #0
@cl:    sta (ptr),y
        dey
        bpl @cl
        lda tk_len,x
        beq @r
        sta cnt
        ldy #1
        lda #T_TICKET
        sta (ptr),y
        lda mul5,x
        tax
        ldy #3
@b:     lda tk_ing,x
        stx tmp
        tax
        lda blob_tile,x
        sta (ptr),y
        ldx tmp
        inx
        iny
        iny
        dec cnt
        bne @b
        ldx slot2               ; time bar, 1..16 blocks
        lda tk_time,x
        clc
        adc #7
        lsr
        lsr
        lsr
        sta cnt
        ldx #T_BAR
        cmp #5
        bcs @g
        ldx #T_BAR|$80          ; red when nearly out of time
@g:     txa
        ldy #14
@bar:   sta (ptr),y
        iny
        dec cnt
        bne @bar
@r:     rts

; draw_hold - the cup you are carrying
draw_hold:
        ldy #39
        lda #0
@cl:    sta hold_row,y
        dey
        bpl @cl
        lda hold
        beq @r
        lda #T_CUPL
        sta hold_row+1
        lda #T_CUPR
        sta hold_row+2
        ldx #0
        ldy #4
@b:     cpx cuplen
        beq @r
        lda cup,x
        stx tmp
        tax
        lda blob_tile,x
        sta hold_row,y
        ldx tmp
        inx
        iny
        iny
        bne @b
@r:     rts

; draw_status - score digits and hearts
draw_status:
        lda score_hi
        and #$0F
        ora #$10
        sta status_row+7
        lda score_lo
        lsr
        lsr
        lsr
        lsr
        ora #$10
        sta status_row+8
        lda score_lo
        and #$0F
        ora #$10
        sta status_row+9
        ldx #0
@h:     lda #0
        cpx lives
        bcs @s
        lda #$C4                ; red heart
@s:     sta status_row+17,x
        inx
        cpx #3
        bne @h
        rts

; =====================================================================
; messages
; =====================================================================
show_msg:                       ; A = message, clears itself after a while
        ldx #100
        stx msg_t
show_msg_nt:
        tax
        lda msg_lo,x
        sta ptr
        lda msg_hi,x
        sta ptr+1
        ldy #19
@c:     lda (ptr),y
        sta msg_row,y
        dey
        bpl @c
        rts
show_msg_perm:                  ; stays until replaced
        ldx #0
        stx msg_t
        jmp show_msg_nt

msg_update:
        lda msg_t
        beq mu_r
        dec msg_t
        beq clear_msg
mu_r:   rts
clear_msg:
        ldy #19
        lda #0
@c:     sta msg_row,y
        dey
        bpl @c
        rts

; =====================================================================
; sound - one POKEY voice, pitch sweep with volume decay
; =====================================================================
sfx_play:
        tax
        lda sfx_tab_f,x
        sta sfx_f
        lda sfx_tab_d,x
        sta sfx_d
        lda sfx_tab_t,x
        sta sfx_t
        lda sfx_tab_c,x
        sta sfx_c
        rts

sfx_update:
        lda sfx_t
        bne @on
        sta AUDC1
        rts
@on:    lda sfx_f
        sta AUDF1
        lda sfx_t
        cmp #15
        bcc @v
        lda #15
@v:     ora sfx_c
        sta AUDC1
        lda sfx_f
        clc
        adc sfx_d
        sta sfx_f
        dec sfx_t
        rts

; =====================================================================
; static screen: title, labels, stations, counter, floor
; =====================================================================
draw_static:
        ldy #19
@t:     lda title_text,y
        sta title_row,y
        lda status_text,y
        sta status_row,y
        lda label_text,y
        sta label_row,y
        dey
        bpl @t

        ldx #0
@s:     stx tmp
        lda st_col,x
        tay
        txa
        asl
        asl
        asl
        tax
        lda #4
        sta cnt
@sc:    lda st_map,x
        sta st_row1,y
        lda st_map+4,x
        sta st_row2,y
        inx
        iny
        dec cnt
        bne @sc
        ldx tmp
        inx
        cpx #5
        bne @s

        ldy #39
@f:     tya
        and #1
        beq @ev
        lda #T_FLOOR
@ev:    sta floor1,y
        sta floor3,y
        eor #T_FLOOR
        sta floor2,y
        lda #T_COUNTER
        sta counter_row,y
        dey
        bpl @f
        rts

; ---------------------------------------------------------------- tables
.segment "RODATA"
;              PF0  PF1  PF2  PF3  BAK
pf_colors: .byte $0E, $26, $C6, $44, $A2
;              skin apron cup  hair
pm_colors: .byte $3C, $C4, $0E, $F2
cup_colors: .byte $0E, $26, $0C, $44   ; empty, espresso, milk, syrup
blob_tile:  .byte 0, T_BLOBE, T_BLOBM, T_BLOBS
mul5:       .byte 0, 5, 10, 15
frame_off:  .byte 0, 17
st_col:     .byte 2, 10, 18, 26, 34
trow_lo:    .byte <trow0, <trow1, <trow2, <trow3
trow_hi:    .byte >trow0, >trow1, >trow2, >trow3

;                 cup  toss pour good bad  ding exp  err  over
sfx_tab_f: .byte  $30, $60, $50, $60, $E0, $1C, $A0, $90, $60
sfx_tab_d: .byte  $FD, $08, $02, $FC, $00, $00, $03, $00, $04
sfx_tab_t: .byte    6,  10,  12,  16,  24,  14,  24,   6,  36
sfx_tab_c: .byte  $A0, $A0, $A0, $A0, $C0, $A0, $C0, $C0, $A0

.include "art.inc"

; ---------------------------------------------------------------- display list
.segment "DLIST"
dlist:
        .byte $70, $70, $70
        .byte $47
        .word title_row
        .byte $46
        .word status_row
        .byte $30, $44
        .word trow0
        .byte $10, $44
        .word trow1
        .byte $10, $44
        .word trow2
        .byte $10, $44
        .word trow3
        .byte $30, $46
        .word label_row
        .byte $00, $45
        .word st_row1
        .byte $45
        .word st_row2
        .byte $44
        .word counter_row
        .byte $44
        .word floor1
        .byte $44
        .word floor2
        .byte $44
        .word floor3
        .byte $30, $44
        .word hold_row
        .byte $30, $46
        .word msg_row
        .byte $00, $06, $06     ; msg_row2, msg_row3 follow in memory
        .byte $41
        .word dlist

title_row:   .res 20
status_row:  .res 20
trow0:       .res 40
trow1:       .res 40
trow2:       .res 40
trow3:       .res 40
label_row:   .res 20
st_row1:     .res 40
st_row2:     .res 40
counter_row: .res 40
floor1:      .res 40
floor2:      .res 40
floor3:      .res 40
hold_row:    .res 40
msg_row:     .res 20
msg_row2:    .res 20
msg_row3:    .res 20
