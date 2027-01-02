; fat32_ours.s: what the library leaves to whoever uses it, and the list of jumps through which devices/card.pas calls it.  Ours, not the library's.
.include "lib.inc"
.include "sdcard.inc"

.import fat32_init, fat32_alloc_context, fat32_free_context, fat32_set_context, fat32_open, fat32_close, fat32_read, fat32_seek, fat32_get_offset
.import fat32_open_dir, fat32_read_dirent, fat32_find_dirent, fat32_get_free_space, fat32_create, fat32_write, fat32_delete, fat32_rename, fat32_mkdir
.import fat32_get_vollabel, fat32_rmdir, fat32_set_time, sync_sector_buffer
.import load_sector_buffer, cur_context, contexts, context_idx
.export fat32_size, fat32_dirent, fat32_errno, fat32_readonly, skip_mask

.segment "API"
	jmp start                       ; 0: the card, and the library.  C: it is there
	jmp take                        ; 3
	jmp fat32_free_context          ; 6
	jmp fat32_set_context           ; 9
	jmp fat32_open                  ; 12
	jmp fat32_close                 ; 15
	jmp fat32_read                  ; 18
	jmp fat32_seek                  ; 21
	jmp fat32_get_offset            ; 24
	jmp fat32_open_dir              ; 27
	jmp fat32_read_dirent           ; 30
	jmp fat32_find_dirent           ; 33
	jmp fat32_get_free_space        ; 36
	jmp create                      ; 39
	jmp write                       ; 42
	jmp fat32_delete                ; 45
	jmp rename                      ; 48
	jmp make                        ; 51
	jmp fat32_rmdir                 ; 54
	jmp fat32_set_time              ; 57
	jmp sync_sector_buffer          ; 60
	jmp sdcard_check_alive          ; 63
	.word fat32_size                ; 66: where things are
	.word fat32_dirent              ; 68
	.word fat32_errno               ; 70
	jmp fat32_get_vollabel          ; 72

.code
start:
	stz skip_mask
	stz fat32_readonly
	jsr sdcard_init
	bcc @no
	jsr fat32_init
@no:	rts


; The library says nothing about why, when there is no free cluster.  Then it is 12 here: no room
create:	jsr fat32_create
	bra room
write:	jsr fat32_write
	bra room
rename:	jsr fat32_rename
room:	bcs @done
	lda fat32_errno
	bne @done
	lda #12
	sta fat32_errno
@done:	rts

; A file's size gets into its folder when it is closed.  A program that writes its log for days would have an empty one for everybody else, and after the power went
; off.  So whoever opens something, or looks for it, first has the sizes of all files entered that somebody is writing.  A: which partition, as fat32_alloc_context has it
take:	pha
	ldx #7
@next:	phx
	txa
	cmp context_idx
	bne @other
	lda cur_context                 ; the flags are its first byte
	bra @look
@other:	asl
	asl
	asl
	asl
	asl
	tay
	lda contexts, y
@look:	and #4                          ; FLAG_DIRENT: the folder does not know yet
	beq @known
	pla
	pha
	jsr fat32_set_context
	bcc @known
	jsr enter
@known:	plx
	dex
	bpl @next
	pla
	jmp fat32_alloc_context

; The library can do it only by closing the file.  So we keep what it knows about it, and give it back
enter:	jsr sync_sector_buffer
	bcc @done
	lda fat32_bufptr
	pha
	lda fat32_bufptr + 1
	pha
	ldx #30
@keep:	lda cur_context, x
	sta kept, x
	dex
	bpl @keep
	jsr fat32_close
	ldx #30
@back:	lda kept, x
	sta cur_context, x
	dex
	bpl @back
	lda cur_context
	and #$F9                        ; neither FLAG_DIRENT nor FLAG_DIRTY
	sta cur_context
	pla
	sta fat32_bufptr + 1
	pla
	sta fat32_bufptr
	jmp load_sector_buffer
@done:	rts

; And when there is none for a new folder, the folder is there already, but it lies nowhere.  So we try first with a file of that name that has one byte
make:	lda fat32_ptr
	pha
	lda fat32_ptr + 1
	pha
	clc
	jsr create
	bcc @no
	lda #1
	sta fat32_size
	stz fat32_size + 1
	clc
	jsr write
	php
	jsr fat32_close
	pla
	lsr                             ; C of write
	pla
	sta fat32_ptr + 1
	pla
	sta fat32_ptr
	lda #0
	rol
	pha
	jsr fat32_delete
	pla
	lsr
	bcs @folder
	lda #12
	sta fat32_errno
	clc
	rts
@folder:	jsr fat32_mkdir
	jmp room
@no:	pla
	pla
	clc
	rts

.bss
fat32_size:	.dword 0
fat32_errno:	.byte 0
fat32_readonly:	.byte 0
skip_mask:	.byte 0
fat32_dirent:	.tag dirent
kept:	.res 31
