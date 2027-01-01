; fat32_ours.s: what the library leaves to whoever uses it, and the list of jumps through which devices/card.pas calls it.  Ours, not the library's.
.include "lib.inc"
.include "sdcard.inc"

.import fat32_init, fat32_alloc_context, fat32_free_context, fat32_set_context, fat32_open, fat32_close, fat32_read, fat32_seek, fat32_get_offset
.import fat32_open_dir, fat32_read_dirent, fat32_find_dirent, fat32_get_free_space, fat32_create, fat32_write, fat32_delete, fat32_rename, fat32_mkdir
.import fat32_get_vollabel, fat32_rmdir, fat32_set_time, sync_sector_buffer
.export fat32_size, fat32_dirent, fat32_errno, fat32_readonly, skip_mask

.segment "API"
	jmp start                       ; 0: the card, and the library.  C: it is there
	jmp fat32_alloc_context         ; 3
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
	bra room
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
