; fat32.s: made by tools/from_ca65.py out of pascalos/third_party/fat32/, which is
;
; Copyright 2020 Frank van den Hoef, Michael Steil <<mist64@mac.com>>
;
; Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met:
;
; 1. Redistributions of source code must retain the above copyright notice, this list of conditions and the following disclaimer.
;
; 2. Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following disclaimer in the documentation and/or other materials provided with the distribution.
;
; THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
;
; Changed for the K2: see CHANGES in the tool.

        .org $8000
fat32_ptr = 136
fat32_ptr2 = 138
fat32_bufptr = 140
fat32_lfn_bufptr = 142
krn_ptr1 = 144
SPI_CTRL = 56576
SPI_DATA = 56577
dirent_name = 0
dirent_attributes = 256
dirent_start = 257
dirent_size = 261
dirent_mtime_year = 265
dirent_mtime_month = 266
dirent_mtime_day = 267
dirent_mtime_hours = 268
dirent_mtime_minutes = 269
dirent_mtime_seconds = 270
FAT32_CONTEXTS = 8
FAT32_VOLUMES = 4
ERRNO_OK = 0
ERRNO_READ = 1
ERRNO_WRITE = 2
ERRNO_ILLEGAL_FILENAME = 3
ERRNO_FILE_EXISTS = 4
ERRNO_FILE_NOT_FOUND = 5
ERRNO_FILE_READ_ONLY = 6
ERRNO_DIR_NOT_EMPTY = 7
ERRNO_NO_MEDIA = 8
ERRNO_NO_FS = 9
ERRNO_FS_INCONSISTENT = 10
ERRNO_WRITE_PROTECT_ON = 11
ERRNO_OUT_OF_RESOURCES = 12
SPI_CTRL_SELECT_SDCARD = 1
SPI_CTRL_SELECT_MASK = 1
SPI_CTRL_SLOWCLK = 2
SPI_CTRL_AUTOTX = 4
SPI_CTRL_BUSY = 128
MAX_LINE_LEN = 254
FLAG_IN_USE = 1
FLAG_DIRTY = 2
FLAG_DIRENT = 4
context_flags = 0
context_start_cluster = 1
context_cluster = 5
context_lba = 9
context_cluster_sector = 13
context_bufptr = 14
context_file_size = 16
context_file_offset = 20
context_dirent_lba = 24
context_dirent_bufptr = 28
context_eof = 30
CONTEXT_SIZE = 32
fs_mounted = 0
fs_rootdir_cluster = 1
fs_sectors_per_cluster = 5
fs_cluster_shift = 6
fs_lba_partition = 7
fs_fat_size = 11
fs_lba_fat = 15
fs_lba_data = 19
fs_cluster_count = 23
fs_lba_fsinfo = 27
fs_free_clusters = 31
fs_free_cluster = 35
fs_cwd_cluster = 39
FS_SIZE = 64
        jmp start
        jmp take
        jmp fat32_free_context
        jmp fat32_set_context
        jmp fat32_open
        jmp fat32_close
        jmp fat32_read
        jmp fat32_seek
        jmp fat32_get_offset
        jmp fat32_open_dir
        jmp fat32_read_dirent
        jmp fat32_find_dirent
        jmp fat32_get_free_space
        jmp create
        jmp write
        jmp fat32_delete
        jmp rename
        jmp make
        jmp fat32_rmdir
        jmp fat32_set_time
        jmp sync_sector_buffer
        jmp sdcard_check_alive
        .word fat32_size
        .word fat32_dirent
        .word fat32_errno
        jmp fat32_get_vollabel
;;;; fat32_ours.s
; fat32_ours.s: what the library leaves to whoever uses it, and the list of jumps through which devices/card.pas calls it.  Ours, not the library's.
;-----------------------------------------------------------------------------
; lib.inc
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Registers
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Kernel variables
;-----------------------------------------------------------------------------
; Maximum number of open files
; Optionally, fat32_alloc_context / fat32_free_context can be used to manage contexts
; Maximum number of partitions
;-----------------------------------------------------------------------------
; errno
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Register bits
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Set 8-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Set 16-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Add two 16-bit variables
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Add value to 16-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Subtract two 16-bit variables
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Subtract value from 16-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Increment 16-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Decrement 16-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Compare two 16-bit variables
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Compare 16-bit variable with value
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Set 32-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Set 32-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Add two 32-bit variables
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Add immediate value to 32-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Compare two 32-bit variables
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Add 32-bit and 16-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Add 32-bit and 16-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Add 8-bit variable to 32-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Increment 32-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Decrement 32-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Subtract immediate value from 32-bit variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Subtract two 32-bit variables
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Subtract two 32-bit variables
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Perform 32-bit shift-right on variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Perform 32-bit shift-left on variable
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Copy bytes
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Clear bytes
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; sdcard.inc
; Copyright (C) 2020 Frank van den Hoef
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Functions
;-----------------------------------------------------------------------------
start:
        stz skip_mask
        stz fat32_readonly
        jsr sdcard_init
        bcc @no
        jsr fat32_init
@no:
        rts
; The library says nothing about why, when there is no free cluster.  Then it is 12 here: no room
create:
        jsr fat32_create
        bra room
write:
        jsr fat32_write
        bra room
rename:
        jsr fat32_rename
room:
        bcs @done
        lda fat32_errno
        bne @done
        lda #12
        sta fat32_errno
@done:
        rts
; A file's size gets into its folder when it is closed.  A program that writes its log for days would have an empty one for everybody else, and after the power went
; off.  So whoever opens something, or looks for it, first has the sizes of all files entered that somebody is writing.  A: which partition, as fat32_alloc_context has it
take:
        pha
        ldx #7
@next:
        phx
        txa
        cmp context_idx
        bne @other
        lda cur_context
        bra @look
@other:
        asl
        asl
        asl
        asl
        asl
        tay
        lda contexts, y
@look:
        and #4
        beq @known
        pla
        pha
        jsr fat32_set_context
        bcc @known
        jsr enter
@known:
        plx
        dex
        bpl @next
        pla
        jmp fat32_alloc_context
; The library can do it only by closing the file.  So we keep what it knows about it, and give it back
enter:
        jsr sync_sector_buffer
        bcc @done
        lda fat32_bufptr
        pha
        lda fat32_bufptr + 1
        pha
        ldx #30
@keep:
        lda cur_context, x
        sta kept, x
        dex
        bpl @keep
        jsr fat32_close
        ldx #30
@back:
        lda kept, x
        sta cur_context, x
        dex
        bpl @back
        lda cur_context
        and #$F9
        sta cur_context
        pla
        sta fat32_bufptr + 1
        pla
        sta fat32_bufptr
        jmp load_sector_buffer
@done:
        rts
; And when there is none for a new folder, the folder is there already, but it lies nowhere.  So we try first with a file of that name that has one byte
make:
        lda fat32_ptr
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
        lsr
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
@folder:
        jsr fat32_mkdir
        jmp room
@no:
        pla
        pla
        clc
        rts
;;;; fat32.s
;-----------------------------------------------------------------------------
; fat32.s
; Copyright (C) 2020 Frank van den Hoef
; Copyright (C) 2020 Michael Steil
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; text_input.inc
; Copyright (C) 2020 Frank van den Hoef
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Variables
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; Functions
;-----------------------------------------------------------------------------
; mkfs.s
; imports from DOS bank
;-----------------------------------------------------------------------------
; set_volume
;
; In:  a  volume
;      c  =1: don't mount
;
; * c=0: failure
;-----------------------------------------------------------------------------
set_volume:
        php
; Already selected?
        cmp volume_idx
        bne @l0
        plp
        sec
        rts
@l0:
; Valid volume index?
        cmp #FAT32_VOLUMES
        bcc @ok
        plp
        lda #ERRNO_NO_FS
        jmp set_errno
@ok:
; Save new volume index
        pha
; Copy current volume back
        lda volume_idx
        bmi @dont_write_back
        asl
        asl
        asl
        asl
        asl
        asl
        tax
        ldy #0
@l1:
        lda cur_volume, y
        sta volumes, x
        inx
        iny
        cpy #43
        bne @l1
@dont_write_back:
; Copy new volume to current
        pla
        pha
        asl
        asl
        asl
        asl
        asl
        asl
        tax
        ldy #0
@l2:
        lda volumes, x
        sta cur_volume, y
        inx
        iny
        cpy #43
        bne @l2
        pla
        sta volume_idx
        plp
        bcs @done
        bit cur_volume + fs_mounted
        bmi @done
        lda volume_idx
        jmp mount
@done:
        sec
        rts
;-----------------------------------------------------------------------------
; set_errno
;
; Only set errno if it wasn't already set.
; If a read error causes a file not found error, it's still a read error.
;-----------------------------------------------------------------------------
set_errno:
        clc
        pha
        lda fat32_errno
        bne @l1
        pla
        sta fat32_errno
        rts
@l1:
        pla
        rts
;-----------------------------------------------------------------------------
; sync_sector_buffer
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
sync_sector_buffer:
; Write back sector buffer if dirty
        lda cur_context + context_flags
        bit #FLAG_DIRTY
        beq @done
        jmp save_sector_buffer
@done:
        sec
        rts
;-----------------------------------------------------------------------------
; load_sector_buffer
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
load_sector_buffer:
; Check if sector is already loaded
        lda cur_context + context_lba + 0
        cmp sector_lba + 0
        bne @do_load
        lda cur_context + context_lba + 1
        cmp sector_lba + 1
        bne @do_load
        lda cur_context + context_lba + 2
        cmp sector_lba + 2
        bne @do_load
        lda cur_context + context_lba + 3
        cmp sector_lba + 3
        bne @do_load
        sec
        rts
@do_load:
        jsr sync_sector_buffer
        lda cur_context + context_lba + 0
        sta sector_lba + 0
        lda cur_context + context_lba + 1
        sta sector_lba + 1
        lda cur_context + context_lba + 2
        sta sector_lba + 2
        lda cur_context + context_lba + 3
        sta sector_lba + 3
        jsr sdcard_read_sector
        bcc @l1
        rts
@l1:
        lda #ERRNO_READ
        jmp set_errno
;-----------------------------------------------------------------------------
; write_sector
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
write_sector:
        lda fat32_readonly
        bne @error
        jmp sdcard_write_sector
@error:
        lda #ERRNO_WRITE_PROTECT_ON
        jmp set_errno
;-----------------------------------------------------------------------------
; save_sector_buffer
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
save_sector_buffer:
; Determine if this is FAT area write (sector_lba - lba_fat < fat_size)
        sec
        lda sector_lba + 0
        sbc cur_volume + fs_lba_fat + 0
        sta tmp_buf + 0
        lda sector_lba + 1
        sbc cur_volume + fs_lba_fat + 1
        sta tmp_buf + 1
        lda sector_lba + 2
        sbc cur_volume + fs_lba_fat + 2
        sta tmp_buf + 2
        lda sector_lba + 3
        sbc cur_volume + fs_lba_fat + 3
        sta tmp_buf + 3
        lda tmp_buf + 2
        ora tmp_buf + 3
        bne @normal
        sec
        lda tmp_buf + 0
        sbc cur_volume + fs_fat_size + 0
        lda tmp_buf + 1
        sbc cur_volume + fs_fat_size + 1
        bcs @normal
; Write second FAT
        lda sector_lba + 0
        sta tmp_buf + 0
        lda sector_lba + 1
        sta tmp_buf + 1
        lda sector_lba + 2
        sta tmp_buf + 2
        lda sector_lba + 3
        sta tmp_buf + 3
        clc
        lda sector_lba + 0
        adc cur_volume + fs_fat_size + 0
        sta sector_lba + 0
        lda sector_lba + 1
        adc cur_volume + fs_fat_size + 1
        sta sector_lba + 1
        lda sector_lba + 2
        adc cur_volume + fs_fat_size + 2
        sta sector_lba + 2
        lda sector_lba + 3
        adc cur_volume + fs_fat_size + 3
        sta sector_lba + 3
        jsr write_sector
        php
        lda tmp_buf + 0
        sta sector_lba + 0
        lda tmp_buf + 1
        sta sector_lba + 1
        lda tmp_buf + 2
        sta sector_lba + 2
        lda tmp_buf + 3
        sta sector_lba + 3
        plp
        bcc @error_write
@normal:
        jsr write_sector
        bcc @error_write
; Clear dirty bit
        lda cur_context + context_flags
        and #253
        sta cur_context + context_flags
        sec
        rts
@error_write:
        lda #ERRNO_WRITE
        jmp set_errno
;-----------------------------------------------------------------------------
; calc_cluster_lba
;-----------------------------------------------------------------------------
calc_cluster_lba:
; lba = lba_data + ((cluster - 2) << cluster_shift)
        sec
        lda cur_context + context_cluster + 0
        sbc #2
        sta cur_context + context_lba + 0
        lda cur_context + context_cluster + 1
        sbc #0
        sta cur_context + context_lba + 1
        lda cur_context + context_cluster + 2
        sbc #0
        sta cur_context + context_lba + 2
        lda cur_context + context_cluster + 3
        sbc #0
        sta cur_context + context_lba + 3
        ldy cur_volume + fs_cluster_shift
        beq @shift_done
@l1:
        asl cur_context + context_lba + 0
        rol cur_context + context_lba + 1
        rol cur_context + context_lba + 2
        rol cur_context + context_lba + 3
        dey
        bne @l1
@shift_done:
        clc
        lda cur_context + context_lba + 0
        adc cur_volume + fs_lba_data + 0
        sta cur_context + context_lba + 0
        lda cur_context + context_lba + 1
        adc cur_volume + fs_lba_data + 1
        sta cur_context + context_lba + 1
        lda cur_context + context_lba + 2
        adc cur_volume + fs_lba_data + 2
        sta cur_context + context_lba + 2
        lda cur_context + context_lba + 3
        adc cur_volume + fs_lba_data + 3
        sta cur_context + context_lba + 3
        stz cur_context + context_cluster_sector
        rts
;-----------------------------------------------------------------------------
; load_fat_sector_for_cluster
;
; Load sector that hold cluster entry for cur_context.cluster
; On return fat32_bufptr points to cluster entry in sector_buffer.
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
load_fat_sector_for_cluster:
; Calculate sector where cluster entry is located
; lba = lba_fat + (cluster / 128)
        lda cur_context + context_cluster + 1
        sta cur_context + context_lba + 0
        lda cur_context + context_cluster + 2
        sta cur_context + context_lba + 1
        lda cur_context + context_cluster + 3
        sta cur_context + context_lba + 2
        stz cur_context + context_lba + 3
        lda cur_context + context_cluster + 0
        asl
        rol cur_context + context_lba + 0
        rol cur_context + context_lba + 1
        rol cur_context + context_lba + 2
        rol cur_context + context_lba + 3
        clc
        lda cur_context + context_lba + 0
        adc cur_volume + fs_lba_fat + 0
        sta cur_context + context_lba + 0
        lda cur_context + context_lba + 1
        adc cur_volume + fs_lba_fat + 1
        sta cur_context + context_lba + 1
        lda cur_context + context_lba + 2
        adc cur_volume + fs_lba_fat + 2
        sta cur_context + context_lba + 2
        lda cur_context + context_lba + 3
        adc cur_volume + fs_lba_fat + 3
        sta cur_context + context_lba + 3
; Read FAT sector
        jsr load_sector_buffer
        bcs @l1
        rts
@l1:
; fat32_bufptr = sector_buffer + (cluster & 127) * 4
        lda cur_context + context_cluster
        asl
        asl
        sta fat32_bufptr + 0
        lda #0
        bcc @l2
        lda #1
@l2:
        sta fat32_bufptr + 1
        clc
        lda fat32_bufptr + 0
        adc #<sector_buffer
        sta fat32_bufptr + 0
        lda fat32_bufptr + 1
        adc #>sector_buffer
        sta fat32_bufptr + 1
; Success
        sec
        rts
;-----------------------------------------------------------------------------
; is_end_of_cluster_chain
;-----------------------------------------------------------------------------
is_end_of_cluster_chain:
; Check if this is the end of cluster chain (entry >= 0x0FFFFFF8)
        lda cur_context + context_cluster + 3
        and #$0F
        cmp #$0F
        bne @no
        lda cur_context + context_cluster + 2
        cmp #$FF
        bne @no
        lda cur_context + context_cluster + 1
        cmp #$FF
        bne @no
        lda cur_context + context_cluster + 0
        cmp #$F8
        bcs @yes
@no:
        clc
@yes:
        rts
;-----------------------------------------------------------------------------
; next_cluster
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
next_cluster:
; End of cluster chain?
        jsr is_end_of_cluster_chain
        bcs @error
; Load correct FAT sector
        jsr load_fat_sector_for_cluster
        bcc @error
; Copy next cluster from FAT
        ldy #0
@l1:
        lda (fat32_bufptr), y
        sta cur_context + context_cluster, y
        iny
        cpy #4
        bne @l1
        sec
        rts
@error:
        clc
        rts
;-----------------------------------------------------------------------------
; unlink_cluster_chain
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
unlink_cluster_chain:
; Don't unlink cluster 0
        lda cur_context + context_cluster + 0
        ora cur_context + context_cluster + 1
        ora cur_context + context_cluster + 2
        ora cur_context + context_cluster + 3
        bne @next
        sec
        rts
@next:
        jsr next_cluster
        bcs @l0
        lda fat32_errno
        beq @done
        clc
        rts
@l0:
; Set this cluster as new search start point if lower than current start point
        ldy #3
        lda cur_volume + fs_free_cluster + 3
        cmp (fat32_bufptr), y
        bcc @l2
        dey
        lda cur_volume + fs_free_cluster + 2
        cmp (fat32_bufptr), y
        bcc @l2
        dey
        lda cur_volume + fs_free_cluster + 1
        cmp (fat32_bufptr), y
        bcc @l2
        dey
        lda cur_volume + fs_free_cluster + 0
        cmp (fat32_bufptr), y
        bcc @l2
        beq @l2
        ldy #0
@l1:
        lda (fat32_bufptr), y
        sta cur_volume + fs_free_cluster, y
        iny
        cpy #4
        bne @l1
@l2:
; Set entry as free
        lda #0
        ldy #0
        sta (fat32_bufptr), y
        iny
        sta (fat32_bufptr), y
        iny
        sta (fat32_bufptr), y
        iny
        sta (fat32_bufptr), y
; Increment free clusters
        inc cur_volume + fs_free_clusters + 0
        bne @in12_1
        inc cur_volume + fs_free_clusters + 1
        bne @in12_1
        inc cur_volume + fs_free_clusters + 2
        bne @in12_1
        inc cur_volume + fs_free_clusters + 3
@in12_1:
; Set sector as dirty
        lda cur_context + context_flags
        ora #FLAG_DIRTY
        sta cur_context + context_flags
        bra @next
; Make sure dirty sectors are written to disk
@done:
        jsr sync_sector_buffer
        bcs @l3
        rts
@l3:
        jmp update_fs_info
;-----------------------------------------------------------------------------
; find_free_cluster
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
find_free_cluster:
; Start search at free_cluster
        lda cur_volume + fs_free_cluster + 0
        sta cur_context + context_cluster + 0
        lda cur_volume + fs_free_cluster + 1
        sta cur_context + context_cluster + 1
        lda cur_volume + fs_free_cluster + 2
        sta cur_context + context_cluster + 2
        lda cur_volume + fs_free_cluster + 3
        sta cur_context + context_cluster + 3
        jsr load_fat_sector_for_cluster
        bcs @next
        rts
@next:
        ldy #3
        lda (fat32_bufptr), y
        and #$0F
        dey
        ora (fat32_bufptr), y
        dey
        ora (fat32_bufptr), y
        dey
        ora (fat32_bufptr), y
        bne @not_free
; Return found free cluster
        lda cur_context + context_cluster + 0
        sta cur_volume + fs_free_cluster + 0
        lda cur_context + context_cluster + 1
        sta cur_volume + fs_free_cluster + 1
        lda cur_context + context_cluster + 2
        sta cur_volume + fs_free_cluster + 2
        lda cur_context + context_cluster + 3
        sta cur_volume + fs_free_cluster + 3
        sec
        rts
@not_free:
; fat32_bufptr += 4
        clc
        lda fat32_bufptr + 0
        adc #4
        sta fat32_bufptr + 0
        lda fat32_bufptr + 1
        adc #0
        sta fat32_bufptr + 1
; cluster += 1
        inc cur_context + context_cluster + 0
        bne @in16_1
        inc cur_context + context_cluster + 1
        bne @in16_1
        inc cur_context + context_cluster + 2
        bne @in16_1
        inc cur_context + context_cluster + 3
@in16_1:
; Check if at end of FAT table
        lda cur_context + context_cluster + 0
        cmp cur_volume + fs_cluster_count + 0
        bne @l1
        lda cur_context + context_cluster + 1
        cmp cur_volume + fs_cluster_count + 1
        bne @l1
        lda cur_context + context_cluster + 2
        cmp cur_volume + fs_cluster_count + 2
        bne @l1
        lda cur_context + context_cluster + 3
        cmp cur_volume + fs_cluster_count + 3
        bne @l1
        clc
        rts
@l1:
; Load next FAT sector if at end of buffer
        lda fat32_bufptr + 0
        cmp #<sector_buffer_end
        bne @next
        lda fat32_bufptr + 1
        cmp #>sector_buffer_end
        bne @next
        inc cur_context + context_lba + 0
        bne @in19_1
        inc cur_context + context_lba + 1
        bne @in19_1
        inc cur_context + context_lba + 2
        bne @in19_1
        inc cur_context + context_lba + 3
@in19_1:
        jsr load_sector_buffer
        bcs @l2
        rts
@l2:
        lda #<sector_buffer
        sta fat32_bufptr + 0
        lda #>sector_buffer
        sta fat32_bufptr + 1
        jmp @next
;-----------------------------------------------------------------------------
; fat32_alloc_context
;
; In:  a     volume
; Out: a     context
;      c     =0: failure
;      errno =ERRNO_OUT_OF_RESOURCES: all contexts in use
;            =ERRNO_READ            : error mounting volume
;            =ERRNO_WRITE           : error mounting volume
;            =ERRNO_NO_FS           : error mounting volume
;            =ERRNO_FS_INCONSISTENT : error mounting volume
;-----------------------------------------------------------------------------
fat32_alloc_context:
        stz fat32_errno
        tay
        ldx #0
@l1:
        lda contexts_inuse, x
        beq @found_free
        inx
        cpx #FAT32_CONTEXTS
        bne @l1
        lda #ERRNO_OUT_OF_RESOURCES
        jmp set_errno
@found_free:
        lda #1
        sta contexts_inuse, x
        tya
        sta volume_for_context, x
        phx
        cmp #$ff
        sec
        beq @l2
        clc
        jsr set_volume
@l2:
        pla
        bcs @rts
        jsr fat32_free_context
        clc
        rts
@rts:
        rts
;-----------------------------------------------------------------------------
; fat32_free_context
;
; In:  a     context
; Out: c     =0: failure
;-----------------------------------------------------------------------------
fat32_free_context:
        cmp #FAT32_CONTEXTS
        bcc @l1
@fail:
        clc
        rts
@l1:
        tax
        lda contexts_inuse, x
        beq @fail
        stz contexts_inuse, x
        sec
        rts
;-----------------------------------------------------------------------------
; fat32_get_num_contexts
;
; Out: a     number of contexts in use
;-----------------------------------------------------------------------------
fat32_get_num_contexts:
        ldy #0
        ldx #0
@l1:
        lda contexts_inuse,x
        beq @l2
        iny
@l2:
        inx
        cpx #FAT32_CONTEXTS
        bne @l1
        tya
        rts
;-----------------------------------------------------------------------------
; update_fs_info
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
update_fs_info:
; Load FS info sector
        lda cur_volume + fs_lba_fsinfo + 0
        sta cur_context + context_lba + 0
        lda cur_volume + fs_lba_fsinfo + 1
        sta cur_context + context_lba + 1
        lda cur_volume + fs_lba_fsinfo + 2
        sta cur_context + context_lba + 2
        lda cur_volume + fs_lba_fsinfo + 3
        sta cur_context + context_lba + 3
        jsr load_sector_buffer
        bcs @l1
        rts
@l1:
; Get number of free clusters
        lda cur_volume + fs_free_clusters + 0
        sta sector_buffer + 488 + 0
        lda cur_volume + fs_free_clusters + 1
        sta sector_buffer + 488 + 1
        lda cur_volume + fs_free_clusters + 2
        sta sector_buffer + 488 + 2
        lda cur_volume + fs_free_clusters + 3
        sta sector_buffer + 488 + 3
; Save sector
        jmp save_sector_buffer
;-----------------------------------------------------------------------------
; allocate_cluster
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
allocate_cluster:
; Find free entry
        jsr find_free_cluster
        bcs @l1
        rts
@l1:
; Set cluster as end-of-chain
        ldy #0
        lda #$FF
        sta (fat32_bufptr), y
        iny
        sta (fat32_bufptr), y
        iny
        sta (fat32_bufptr), y
        iny
        lda (fat32_bufptr), y
        ora #$0F
        sta (fat32_bufptr), y
; Save FAT sector
        jsr save_sector_buffer
        bcs @l2
        rts
@l2:
; Decrement free clusters and update FS info
        lda cur_volume + fs_free_clusters + 0
        bne @in23_3
        lda cur_volume + fs_free_clusters + 1
        bne @in23_2
        lda cur_volume + fs_free_clusters + 2
        bne @in23_1
        dec cur_volume + fs_free_clusters + 3
@in23_1:
        dec cur_volume + fs_free_clusters + 2
@in23_2:
        dec cur_volume + fs_free_clusters + 1
@in23_3:
        dec cur_volume + fs_free_clusters + 0
        jmp update_fs_info
;-----------------------------------------------------------------------------
; validate_char
;-----------------------------------------------------------------------------
validate_char:
        cmp #$22
        beq @not_ok
        cmp #'*'
        beq @not_ok
        cmp #'/'
        beq @not_ok
        cmp #':'
        beq @not_ok
        cmp #'<'
        beq @not_ok
        cmp #'>'
        beq @not_ok
        cmp #'?'
        beq @not_ok
        cmp #'\'
        beq @not_ok
        cmp #'|'
        beq @not_ok
        sec
        rts
@not_ok:
        clc
        rts
;-----------------------------------------------------------------------------
; create_shortname
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
create_shortname:
        ldx #0
        lda marked_entry_lba + 3
        jsr hexbuf8
        lda marked_entry_lba + 2
        jsr hexbuf8
        lda marked_entry_lba + 1
        jsr hexbuf8
        lda marked_entry_lba + 0
        jsr hexbuf8
        lda #'~'
        sta shortname_buf, x
        inx
        lda fat32_bufptr + 0
        sec
        sbc #<sector_buffer
        pha
        lda fat32_bufptr + 1
        sbc #>sector_buffer
        lsr
        pla
        ror
        lsr
        lsr
        lsr
        lsr
        jsr hexbuf4
        lda #'~'
        sta shortname_buf, x
; Checksum
        lda #0
        tay
@checksum_loop:
        tax
        lsr
        txa
        ror
        clc
        adc shortname_buf, y
        iny
        cpy #11
        bne @checksum_loop
        sta lfn_checksum
        rts
hexbuf8:
        pha
        lsr
        lsr
        lsr
        lsr
        jsr hexbuf4
        pla
hexbuf4:
        and #$0f
        cmp #$0a
        bcc @anon1
        adc #$66
@anon1:
        eor #$30
        sta shortname_buf, x
        inx
        rts
;-----------------------------------------------------------------------------
; open_cluster
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
open_cluster:
; Check if cluster == 0 -> modify into root dir
        lda cur_context + context_cluster + 0
        ora cur_context + context_cluster + 1
        ora cur_context + context_cluster + 2
        ora cur_context + context_cluster + 3
        bne readsector
open_rootdir:
        lda cur_volume + fs_rootdir_cluster + 0
        sta cur_context + context_cluster + 0
        lda cur_volume + fs_rootdir_cluster + 1
        sta cur_context + context_cluster + 1
        lda cur_volume + fs_rootdir_cluster + 2
        sta cur_context + context_cluster + 2
        lda cur_volume + fs_rootdir_cluster + 3
        sta cur_context + context_cluster + 3
readsector:
; Read first sector of cluster
        jsr calc_cluster_lba
        jsr load_sector_buffer
        bcc @done
; Reset buffer pointer
        lda #<sector_buffer
        sta fat32_bufptr + 0
        lda #>sector_buffer
        sta fat32_bufptr + 1
        sec
@done:
        rts
;-----------------------------------------------------------------------------
; clear_buffer
;-----------------------------------------------------------------------------
clear_buffer:
        ldy #0
        tya
@l1:
        sta sector_buffer, y
        sta sector_buffer + 256, y
        iny
        bne @l1
        rts
;-----------------------------------------------------------------------------
; clear_cluster
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
clear_cluster:
; Fill sector buffer with 0
        jsr clear_buffer
; Write sectors
        jsr calc_cluster_lba
@l2:
        lda cur_context + context_lba + 0
        sta sector_lba + 0
        lda cur_context + context_lba + 1
        sta sector_lba + 1
        lda cur_context + context_lba + 2
        sta sector_lba + 2
        lda cur_context + context_lba + 3
        sta sector_lba + 3
        jsr write_sector
        bcs @l3
        rts
@l3:
        lda cur_context + context_cluster_sector
        inc
        cmp cur_volume + fs_sectors_per_cluster
        beq @wrdone
        sta cur_context + context_cluster_sector
        inc cur_context + context_lba + 0
        bne @in27_1
        inc cur_context + context_lba + 1
        bne @in27_1
        inc cur_context + context_lba + 2
        bne @in27_1
        inc cur_context + context_lba + 3
@in27_1:
        bra @l2
@wrdone:
        sec
        rts
;-----------------------------------------------------------------------------
; next_sector
; A: bit0 - allocate cluster if at end of cluster chain
;    bit1 - clear allocated cluster
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
next_sector:
; Save argument
        sta next_sector_arg
; Last sector of cluster?
        lda cur_context + context_cluster_sector
        inc
        cmp cur_volume + fs_sectors_per_cluster
        beq @end_of_cluster
        sta cur_context + context_cluster_sector
; Load next sector
        inc cur_context + context_lba + 0
        bne @in28_1
        inc cur_context + context_lba + 1
        bne @in28_1
        inc cur_context + context_lba + 2
        bne @in28_1
        inc cur_context + context_lba + 3
@in28_1:
@read_sector:
        jsr load_sector_buffer
        bcc @error
        lda #<sector_buffer
        sta fat32_bufptr + 0
        lda #>sector_buffer
        sta fat32_bufptr + 1
        sec
        rts
@end_of_cluster:
        jsr next_cluster
        bcc @error
        jsr is_end_of_cluster_chain
        bcs @end_of_chain
@read_cluster:
        jsr calc_cluster_lba
        bra @read_sector
@end_of_chain:
; Request to allocate new cluster?
        lda next_sector_arg
        bit #$01
        beq @error
; Save location of cluster entry in FAT
        lda fat32_bufptr + 0
        sta tmp_bufptr + 0
        lda fat32_bufptr + 1
        sta tmp_bufptr + 1
        lda sector_lba + 0
        sta tmp_sector_lba + 0
        lda sector_lba + 1
        sta tmp_sector_lba + 1
        lda sector_lba + 2
        sta tmp_sector_lba + 2
        lda sector_lba + 3
        sta tmp_sector_lba + 3
; Allocate a new cluster
        jsr allocate_cluster
        bcc @error
; Load back the cluster sector
        lda tmp_sector_lba + 0
        sta cur_context + context_lba + 0
        lda tmp_sector_lba + 1
        sta cur_context + context_lba + 1
        lda tmp_sector_lba + 2
        sta cur_context + context_lba + 2
        lda tmp_sector_lba + 3
        sta cur_context + context_lba + 3
        jsr load_sector_buffer
        bcs @l1
@error:
        clc
        rts
@l1:
        lda tmp_bufptr + 0
        sta fat32_bufptr + 0
        lda tmp_bufptr + 1
        sta fat32_bufptr + 1
; Write allocated cluster number in FAT
        ldy #0
@l2:
        lda cur_volume + fs_free_cluster, y
        sta (fat32_bufptr), y
        iny
        cpy #4
        bne @l2
; Save FAT sector
        jsr save_sector_buffer
        bcc @error
; Set allocated cluster as current
        lda cur_volume + fs_free_cluster + 0
        sta cur_context + context_cluster + 0
        lda cur_volume + fs_free_cluster + 1
        sta cur_context + context_cluster + 1
        lda cur_volume + fs_free_cluster + 2
        sta cur_context + context_cluster + 2
        lda cur_volume + fs_free_cluster + 3
        sta cur_context + context_cluster + 3
; Request to clear new cluster?
        lda next_sector_arg
        bit #$02
        beq @wrdone
        jsr clear_cluster
        bcc @error
@wrdone:
; Retry
        jmp @read_cluster
;-----------------------------------------------------------------------------
; find_dirent
;
; Find directory entry with path specified in string pointed to by fat32_ptr
;
; In:  a  =$00 allow files and directories
;         =$80 only allow files
;         =$40 only allow directories
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
find_dirent:
        sta tmp_filetype
        stz name_offset
; If path starts with a slash, use root directory as base,
; otherwise the current directory.
        lda (fat32_ptr)
        cmp #'/'
        bne @use_current
        stz cur_context + context_cluster + 0
        stz cur_context + context_cluster + 1
        stz cur_context + context_cluster + 2
        stz cur_context + context_cluster + 3
        inc name_offset
; Does path only consists of a slash?
        ldy name_offset
        lda (fat32_ptr), y
        bne @open
; Fake a directory entry for the root directory
        lda #'/'
        sta fat32_dirent + dirent_name
        stz fat32_dirent + dirent_name + 1
        lda #$10
        sta fat32_dirent + dirent_attributes
        ldx #0
@clr:
        stz fat32_dirent + dirent_start, x
        inx
        cpx #8
        bne @clr
        sec
        rts
@use_current:
        lda cur_volume + fs_cwd_cluster + 0
        sta cur_context + context_cluster + 0
        lda cur_volume + fs_cwd_cluster + 1
        sta cur_context + context_cluster + 1
        lda cur_volume + fs_cwd_cluster + 2
        sta cur_context + context_cluster + 2
        lda cur_volume + fs_cwd_cluster + 3
        sta cur_context + context_cluster + 3
@open:
        lda cur_context + context_cluster + 0
        sta tmp_dir_cluster + 0
        lda cur_context + context_cluster + 1
        sta tmp_dir_cluster + 1
        lda cur_context + context_cluster + 2
        sta tmp_dir_cluster + 2
        lda cur_context + context_cluster + 3
        sta tmp_dir_cluster + 3
        jsr open_cluster
        bcc @error
@next:
        jsr fat32_read_dirent
        bcc @error
        ldy name_offset
        jsr match_name
        bcc @next
; Check for '/'
        lda (fat32_ptr), y
        cmp #'/'
        beq @chdir
        lda fat32_dirent + dirent_attributes
        bit #$10
        bne @is_dir
; is file
        bit tmp_filetype
        bvs @next
        bra @ok
@is_dir:
        bit tmp_filetype
        bmi @next
@ok:
        jsr match_type
        bcc @next
@found:
        sec
        rts
@error:
        clc
        rts
@chdir:
        iny
        lda (fat32_ptr), y
        beq @found
; Is this a directory?
        lda fat32_dirent + dirent_attributes
        bit #$10
        beq @error
        sty name_offset
        lda fat32_dirent + dirent_start + 0
        sta cur_context + context_cluster + 0
        lda fat32_dirent + dirent_start + 1
        sta cur_context + context_cluster + 1
        lda fat32_dirent + dirent_start + 2
        sta cur_context + context_cluster + 2
        lda fat32_dirent + dirent_start + 3
        sta cur_context + context_cluster + 3
        lda fat32_dirent + dirent_start + 0
        sta tmp_dir_cluster + 0
        lda fat32_dirent + dirent_start + 1
        sta tmp_dir_cluster + 1
        lda fat32_dirent + dirent_start + 2
        sta tmp_dir_cluster + 2
        lda fat32_dirent + dirent_start + 3
        sta tmp_dir_cluster + 3
        jmp @open
;-----------------------------------------------------------------------------
; find_file
;
; Same as find_dirent, but with file type check
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
find_file:
        lda #$80
        jmp find_dirent
;-----------------------------------------------------------------------------
; find_dir
;
; Same as find_dirent, but with directory type check
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
find_dir:
        lda #$40
        jmp find_dirent
;-----------------------------------------------------------------------------
; delete_entry
;
; Delete a directory entry. Requires one of find_dirent/find_file/find_dir to
; be called before.
;
; C: 1= ignore read-only bit
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
delete_entry:
        lda cur_context + context_dirent_bufptr + 0
        sta fat32_bufptr + 0
        lda cur_context + context_dirent_bufptr + 1
        sta fat32_bufptr + 1
        bcs @l1
        ldy #11
        lda (fat32_bufptr),y
        and #1
        beq @l1
; read-only file
        lda #ERRNO_FILE_READ_ONLY
        jmp set_errno
@l1:
        lda lfn_count
        beq @delete_lfn_loop
; rewind to first LFN entry
        jsr rewind_dir_entry
@delete_lfn_loop:
        lda #$E5
        sta (fat32_bufptr)
        jsr save_sector_buffer
        bcc @ret
        dec lfn_count
        bmi @end
        clc
        lda fat32_bufptr + 0
        adc #32
        sta fat32_bufptr + 0
        lda fat32_bufptr + 1
        adc #0
        sta fat32_bufptr + 1
        lda fat32_bufptr + 0
        cmp #<sector_buffer_end
        bne @delete_lfn_loop
        lda fat32_bufptr + 1
        cmp #>sector_buffer_end
        bne @delete_lfn_loop
        lda #0
        jsr next_sector
        bcs @delete_lfn_loop
        rts
@end:
        sec
@ret:
        rts
;-----------------------------------------------------------------------------
; delete_file
;
; * c=0: failure; sets errno
; * does not set errno = ERRNO_FILE_NOT_FOUND!
;-----------------------------------------------------------------------------
delete_file:
; Find file
        jsr find_file
        bcs delete_file2
@error:
        rts
delete_file2:
        clc
        jsr delete_entry
        bcs @l1
        rts
@l1:
; Unlink cluster chain
        lda fat32_dirent + dirent_start + 0
        sta cur_context + context_cluster + 0
        lda fat32_dirent + dirent_start + 1
        sta cur_context + context_cluster + 1
        lda fat32_dirent + dirent_start + 2
        sta cur_context + context_cluster + 2
        lda fat32_dirent + dirent_start + 3
        sta cur_context + context_cluster + 3
        jmp unlink_cluster_chain
;-----------------------------------------------------------------------------
; fat32_init
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_init:
; Clear FAT32 BSS
        lda #<_fat32_bss_start
        sta fat32_bufptr + 0
        lda #>_fat32_bss_start
        sta fat32_bufptr + 1
        lda #0
@l1:
        sta (fat32_bufptr)
        inc fat32_bufptr + 0
        bne @l2
        inc fat32_bufptr + 1
@l2:
        ldx fat32_bufptr + 0
        cpx #<_fat32_bss_end
        bne @l1
        ldx fat32_bufptr + 1
        cpx #>_fat32_bss_end
        bne @l1
; Make sure sector_lba is non-zero
; (was overwritten by sdcard_init)
        lda #$FF
        sta sector_lba
; No current volume
        sta volume_idx
; No time set up
        sta fat32_time_year
        lda #0
        jsr sdcard_set_fast_mode
        sec
        rts
;-----------------------------------------------------------------------------
; mount
;
; In:  a  partition number (0+)
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
mount:
        pha
        jsr load_mbr_sector
        pla
        bcs @l2a
@error:
        clc
        rts
@l2a:
        asl
        asl
        asl
        asl
        tax
; Check partition type
        lda sector_buffer + $1BE + 4, x
        cmp #$0B
        beq @l3
        cmp #$0C
        beq @l3
        lda #ERRNO_NO_FS
        jmp set_errno
@l3:
; Get LBA of partition
        lda sector_buffer + $1BE + 8 + 0, x
        sta cur_volume + fs_lba_partition + 0
        lda sector_buffer + $1BE + 8 + 1, x
        sta cur_volume + fs_lba_partition + 1
        lda sector_buffer + $1BE + 8 + 2, x
        sta cur_volume + fs_lba_partition + 2
        lda sector_buffer + $1BE + 8 + 3, x
        sta cur_volume + fs_lba_partition + 3
; Read first sector of partition
        lda cur_volume + fs_lba_partition + 0
        sta cur_context + context_lba + 0
        lda cur_volume + fs_lba_partition + 1
        sta cur_context + context_lba + 1
        lda cur_volume + fs_lba_partition + 2
        sta cur_context + context_lba + 2
        lda cur_volume + fs_lba_partition + 3
        sta cur_context + context_lba + 3
        jsr load_sector_buffer
        bcc @error
; Some sanity checks
        lda sector_buffer + 510
        cmp #$55
        beq @anon2
@fs_inconsistent:
        lda #ERRNO_FS_INCONSISTENT
        jmp set_errno
@anon2:
        lda sector_buffer + 511
        cmp #$AA
        bne @fs_inconsistent
        lda sector_buffer + 16
        cmp #2
        bne @fs_inconsistent
        lda sector_buffer + 17
        bne @fs_inconsistent
        lda sector_buffer + 18
        bne @fs_inconsistent
; Get sectors per cluster
        lda sector_buffer + 13
        sta cur_volume + fs_sectors_per_cluster
        beq @fs_inconsistent
; Calculate shift amount based on sectors per cluster
; cluster_shift already 0
@l4:
        lsr
        beq @l5
        inc cur_volume + fs_cluster_shift
        bra @l4
@l5:
; FAT size in sectors
        lda sector_buffer + 36 + 0
        sta cur_volume + fs_fat_size + 0
        lda sector_buffer + 36 + 1
        sta cur_volume + fs_fat_size + 1
        lda sector_buffer + 36 + 2
        sta cur_volume + fs_fat_size + 2
        lda sector_buffer + 36 + 3
        sta cur_volume + fs_fat_size + 3
; Root cluster
        lda sector_buffer + 44 + 0
        sta cur_volume + fs_rootdir_cluster + 0
        lda sector_buffer + 44 + 1
        sta cur_volume + fs_rootdir_cluster + 1
        lda sector_buffer + 44 + 2
        sta cur_volume + fs_rootdir_cluster + 2
        lda sector_buffer + 44 + 3
        sta cur_volume + fs_rootdir_cluster + 3
; Calculate LBA of first FAT
        clc
        lda cur_volume + fs_lba_partition + 0
        adc sector_buffer + 14 + 0
        sta cur_volume + fs_lba_fat + 0
        lda cur_volume + fs_lba_partition + 1
        adc sector_buffer + 14 + 1
        sta cur_volume + fs_lba_fat + 1
        lda cur_volume + fs_lba_partition + 2
        adc #0
        sta cur_volume + fs_lba_fat + 2
        lda cur_volume + fs_lba_partition + 3
        adc #0
        sta cur_volume + fs_lba_fat + 3
; Calculate LBA of first data sector
        clc
        lda cur_volume + fs_lba_fat + 0
        adc cur_volume + fs_fat_size + 0
        sta cur_volume + fs_lba_data + 0
        lda cur_volume + fs_lba_fat + 1
        adc cur_volume + fs_fat_size + 1
        sta cur_volume + fs_lba_data + 1
        lda cur_volume + fs_lba_fat + 2
        adc cur_volume + fs_fat_size + 2
        sta cur_volume + fs_lba_data + 2
        lda cur_volume + fs_lba_fat + 3
        adc cur_volume + fs_fat_size + 3
        sta cur_volume + fs_lba_data + 3
        clc
        lda cur_volume + fs_lba_data + 0
        adc cur_volume + fs_fat_size + 0
        sta cur_volume + fs_lba_data + 0
        lda cur_volume + fs_lba_data + 1
        adc cur_volume + fs_fat_size + 1
        sta cur_volume + fs_lba_data + 1
        lda cur_volume + fs_lba_data + 2
        adc cur_volume + fs_fat_size + 2
        sta cur_volume + fs_lba_data + 2
        lda cur_volume + fs_lba_data + 3
        adc cur_volume + fs_fat_size + 3
        sta cur_volume + fs_lba_data + 3
; Calculate number of clusters on volume: (total_sectors - lba_data) >> cluster_shift
        lda sector_buffer + 32 + 0
        sta cur_volume + fs_cluster_count + 0
        lda sector_buffer + 32 + 1
        sta cur_volume + fs_cluster_count + 1
        lda sector_buffer + 32 + 2
        sta cur_volume + fs_cluster_count + 2
        lda sector_buffer + 32 + 3
        sta cur_volume + fs_cluster_count + 3
        sec
        lda cur_volume + fs_cluster_count + 0
        sbc cur_volume + fs_lba_data + 0
        sta cur_volume + fs_cluster_count + 0
        lda cur_volume + fs_cluster_count + 1
        sbc cur_volume + fs_lba_data + 1
        sta cur_volume + fs_cluster_count + 1
        lda cur_volume + fs_cluster_count + 2
        sbc cur_volume + fs_lba_data + 2
        sta cur_volume + fs_cluster_count + 2
        lda cur_volume + fs_cluster_count + 3
        sbc cur_volume + fs_lba_data + 3
        sta cur_volume + fs_cluster_count + 3
        ldy cur_volume + fs_cluster_shift
        beq @l7
@l6:
        lsr cur_volume + fs_cluster_count + 3
        ror cur_volume + fs_cluster_count + 2
        ror cur_volume + fs_cluster_count + 1
        ror cur_volume + fs_cluster_count + 0
        dey
        bne @l6
@l7:
; Get FS info sector
        clc
        lda cur_volume + fs_lba_partition + 0
        adc sector_buffer + 48 + 0
        sta cur_volume + fs_lba_fsinfo + 0
        lda cur_volume + fs_lba_partition + 1
        adc sector_buffer + 48 + 1
        sta cur_volume + fs_lba_fsinfo + 1
        lda cur_volume + fs_lba_partition + 2
        adc #0
        sta cur_volume + fs_lba_fsinfo + 2
        lda cur_volume + fs_lba_partition + 3
        adc #0
        sta cur_volume + fs_lba_fsinfo + 3
; Load FS info sector
        lda cur_volume + fs_lba_fsinfo + 0
        sta cur_context + context_lba + 0
        lda cur_volume + fs_lba_fsinfo + 1
        sta cur_context + context_lba + 1
        lda cur_volume + fs_lba_fsinfo + 2
        sta cur_context + context_lba + 2
        lda cur_volume + fs_lba_fsinfo + 3
        sta cur_context + context_lba + 3
        jsr load_sector_buffer
        bcs @l8
        rts
@l8:
; Get number of free clusters
        lda sector_buffer + 488 + 0
        sta cur_volume + fs_free_clusters + 0
        lda sector_buffer + 488 + 1
        sta cur_volume + fs_free_clusters + 1
        lda sector_buffer + 488 + 2
        sta cur_volume + fs_free_clusters + 2
        lda sector_buffer + 488 + 3
        sta cur_volume + fs_free_clusters + 3
; Set initial start point for free cluster search
        lda #2
        sta cur_volume + fs_free_cluster + 0
        stz cur_volume + fs_free_cluster + 1
        stz cur_volume + fs_free_cluster + 2
        stz cur_volume + fs_free_cluster + 3
; Success
        lda #$80
        sta cur_volume + fs_mounted
        sec
        rts
;-----------------------------------------------------------------------------
; unmount
;
; In:  a  partition number (0+)
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
unmount:
        sec
        jsr set_volume
; Set unmounted
        stz cur_volume + fs_mounted
; No current volume
        lda #$ff
        sta volume_idx
        rts
;-----------------------------------------------------------------------------
; fat32_set_context
;
; context index in A
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
; TODO: even in the error case, the context must always been set, otherwise
; we are stuck.
fat32_set_context:
        stz fat32_errno
; Already selected?
        cmp context_idx
        beq @done
; Valid context index?
        cmp #FAT32_CONTEXTS
        bcs @error
; Save new context index
        pha
; Save dirty sector
        jsr sync_sector_buffer
        bcc @error2
; Put zero page variables in current context
        lda fat32_bufptr + 0
        sta cur_context + context_bufptr + 0
        lda fat32_bufptr + 1
        sta cur_context + context_bufptr + 1
; Copy current context back
        lda context_idx
        asl
        asl
        asl
        asl
        asl
        tax
        ldy #0
@l1:
        lda cur_context, y
        sta contexts, x
        inx
        iny
        cpy #31
        bne @l1
; Copy new context to current
        pla
        sta context_idx
        asl
        asl
        asl
        asl
        asl
        tax
        ldy #0
@l2:
        lda contexts, x
        sta cur_context, y
        inx
        iny
        cpy #31
        bne @l2
; Restore zero page variables from current context
        lda cur_context + context_bufptr + 0
        sta fat32_bufptr + 0
        lda cur_context + context_bufptr + 1
        sta fat32_bufptr + 1
        ldx context_idx
        lda volume_for_context, x
        cmp #$ff
        beq @no_volume
        clc
        jsr set_volume
        bcc @error
@no_volume:
; Reload sector
        lda cur_context + context_flags
        bit #FLAG_IN_USE
        beq @reload_done
        jsr load_sector_buffer
        bcc @error
@reload_done:
@done:
        sec
        rts
@error2:
        pla
@error:
        clc
        rts
;-----------------------------------------------------------------------------
; fat32_get_context
;-----------------------------------------------------------------------------
fat32_get_context:
        lda context_idx
        rts
;-----------------------------------------------------------------------------
; fat32_open_dir
;
; Open current working directory
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_open_dir:
        stz fat32_errno
; Check if context is free
        lda cur_context + context_flags
        bne @error
; Use current directory if fat32_ptr is zero
        lda fat32_ptr + 0
        ora fat32_ptr + 1
        beq @cur_dir
; Find directory and use it
        jsr find_dir
        bcs @l1
        lda #ERRNO_FILE_NOT_FOUND
        jmp set_errno
@l1:
        lda fat32_dirent + dirent_start + 0
        sta cur_context + context_cluster + 0
        lda fat32_dirent + dirent_start + 1
        sta cur_context + context_cluster + 1
        lda fat32_dirent + dirent_start + 2
        sta cur_context + context_cluster + 2
        lda fat32_dirent + dirent_start + 3
        sta cur_context + context_cluster + 3
        bra @open
@cur_dir:
; Open current directory
        lda cur_volume + fs_cwd_cluster + 0
        sta cur_context + context_cluster + 0
        lda cur_volume + fs_cwd_cluster + 1
        sta cur_context + context_cluster + 1
        lda cur_volume + fs_cwd_cluster + 2
        sta cur_context + context_cluster + 2
        lda cur_volume + fs_cwd_cluster + 3
        sta cur_context + context_cluster + 3
@open:
        jsr open_cluster
        bcc @error
; Set context as in-use
        lda #FLAG_IN_USE
        sta cur_context + context_flags
; Success
        sec
        rts
@error:
        clc
        rts
;-----------------------------------------------------------------------------
; fat32_find_dirent
;
; same args as find_dirent
;-----------------------------------------------------------------------------
fat32_find_dirent:
; Check if context is free
        ldx cur_context + context_flags
        bne @error
; Open current directory
        jmp find_dirent
@error:
        clc
        rts
;-----------------------------------------------------------------------------
; fat32_read_dirent
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_read_dirent:
        stz fat32_errno
        sec
        jmp read_dirent
;-----------------------------------------------------------------------------
; read_dirent
;
; In:   c=1: return next file entry
;       c=0: return next volume label entry
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
read_dirent:
        ror
        sta tmp_dirent_flag
        stz lfn_index
        stz lfn_count
@fat32_read_dirent_loop:
; Load next sector if at end of buffer
        lda fat32_bufptr + 0
        cmp #<sector_buffer_end
        bne @l1
        lda fat32_bufptr + 1
        cmp #>sector_buffer_end
        bne @l1
        lda #0
        jsr next_sector
        bcs @l1
@error:
        clc
        rts
@l1:
; Last entry?
        lda (fat32_bufptr)
        beq @error
; Skip empty entries
        cmp #$E5
        bne @l3
        jmp @next_entry_clear_lfn_buffer
@l3:
; Volume label entry?
        ldy #11
        lda (fat32_bufptr), y
        sta fat32_dirent + dirent_attributes
        and #223
        cmp #8
        bne @l2
        bit tmp_dirent_flag
        bpl @l2b
@l2a:
        jmp @next_entry
@l2:
        bit tmp_dirent_flag
        bpl @l2a
@l2b:
; check for LFN entry
        lda fat32_dirent + dirent_attributes
        cmp #$0f
        beq @lfn_entry
        bra @short_entry
@lfn_entry:
; does it have the right index?
        jsr check_lfn_index
        bcs @index_ok
        jmp @next_entry_clear_lfn_buffer
@index_ok:
; first LFN entry?
        lda lfn_index
        bne @not_first_lfn_entry
; first LFN entry
; init buffer
        lda #<lfn_buf
        sta fat32_lfn_bufptr + 0
        lda #>lfn_buf
        sta fat32_lfn_bufptr + 1
; save checksum
        ldy #13
        lda (fat32_bufptr), y
        sta lfn_checksum
; prepare expected index
        lda (fat32_bufptr)
        and #$1f
        sta lfn_index
        sta lfn_count
; add entry to buffer
        jsr add_lfn_entry
; remember dir entry
        jsr mark_dir_entry
; continue with next entry
        jmp @next_entry
; followup LFN entry
@not_first_lfn_entry:
; compare checksum
        ldy #13
        lda (fat32_bufptr), y
        cmp lfn_checksum
        beq @checksum_ok
        jmp @next_entry_clear_lfn_buffer
@checksum_ok:
        dec lfn_index
; add entry to buffer
        jsr add_lfn_entry
; continue with next entry
        jmp @next_entry
;*******
@short_entry:
; is there a LFN?
        lda lfn_index
        cmp #1
        bne @is_short
; Compare checksum
        lda #0
        tay
@checksum_loop:
        tax
        lsr
        txa
        ror
        clc
        adc (fat32_bufptr), y
        iny
        cpy #11
        bne @checksum_loop
        cmp lfn_checksum
        bne @is_short
        lda lfn_count
        sta lfn_index
        ldx #0
@decode_lfn_loop:
        sec
        lda fat32_lfn_bufptr + 0
        sbc #32
        sta fat32_lfn_bufptr + 0
        lda fat32_lfn_bufptr + 1
        sbc #0
        sta fat32_lfn_bufptr + 1
        ldy #1
        lda #5
        jsr decode_lfn_chars
        bcc @name_done2
        ldy #14
        lda #6
        jsr decode_lfn_chars
        bcc @name_done2
        ldy #28
        lda #2
        jsr decode_lfn_chars
        dec lfn_index
        bne @decode_lfn_loop
@name_done2:
        bra @name_done
@is_short:
; Volume label decoding
        bit tmp_dirent_flag
        bmi @l4b
        jsr decode_volume_label
        bra @name_done_z
@l4b:
        ldy #12
        lda (fat32_bufptr), y
        asl
        asl
        asl
        sta tmp_sfn_case
; Copy first part of file name
        ldy #0
@l4:
        lda (fat32_bufptr), y
        cmp #' '
        beq @skip_spaces
        cmp #$05
        bne @n05
        cpy #0
        bne @n05
        lda #$E5
@n05:
        bit tmp_sfn_case
        bvc @ucase1
        jsr to_lower
@ucase1:
        jsr filename_cp437_to_internal
        sta fat32_dirent + dirent_name, y
        iny
        cpy #8
        bne @l4
; Skip any following spaces
@skip_spaces:
        tya
        tax
@l5:
        cpy #8
        beq @l6
        lda (fat32_bufptr), y
        iny
        cmp #' '
        beq @l5
@l6:
; If extension starts with a space, we're done
        lda (fat32_bufptr), y
        cmp #' '
        beq @name_done
; Add dot to output
        lda #'.'
        sta fat32_dirent + dirent_name, x
        inx
; Copy extension part of file name
@l7:
        lda (fat32_bufptr), y
        cmp #' '
        beq @name_done
        bit tmp_sfn_case
        bpl @ucase2
        jsr to_lower
@ucase2:
        phx
        jsr filename_cp437_to_internal
        plx
        sta fat32_dirent + dirent_name, x
        iny
        inx
        cpy #11
        bne @l7
@name_done:
; Add zero-termination to output
        stz fat32_dirent + dirent_name, x
@name_done_z:
; Decode mtime timestamp
        ldy #$16
        lda (fat32_bufptr), y
        iny
        ora (fat32_bufptr), y
        iny
        ora (fat32_bufptr), y
        iny
        ora (fat32_bufptr), y
        bne @ts1
        stz fat32_dirent + dirent_mtime_seconds
        stz fat32_dirent + dirent_mtime_minutes
        stz fat32_dirent + dirent_mtime_hours
        stz fat32_dirent + dirent_mtime_day
        lda #$ff
        bra @ts2
@ts1:
        ldy #$16
        lda (fat32_bufptr), y
        sta tmp_timestamp
        and #31
        asl
        sta fat32_dirent + dirent_mtime_seconds
        iny
        lda (fat32_bufptr), y
        asl tmp_timestamp
        rol
        asl tmp_timestamp
        rol
        asl tmp_timestamp
        rol
        and #63
        sta fat32_dirent + dirent_mtime_minutes
        lda (fat32_bufptr), y
        lsr
        lsr
        lsr
        sta fat32_dirent + dirent_mtime_hours
        iny
        lda (fat32_bufptr), y
        tax
        and #31
        sta fat32_dirent + dirent_mtime_day
        iny
        lda (fat32_bufptr), y
        sta tmp_timestamp
        txa
        lsr tmp_timestamp
        ror
        lsr
        lsr
        lsr
        lsr
        sta fat32_dirent + dirent_mtime_month
        lda (fat32_bufptr), y
        lsr
@ts2:
        sta fat32_dirent + dirent_mtime_year
; Copy file size
        ldy #28
        ldx #0
@l8:
        lda (fat32_bufptr), y
        sta fat32_dirent + dirent_size, x
        iny
        inx
        cpx #4
        bne @l8
; Copy cluster
        ldy #26
        lda (fat32_bufptr), y
        sta fat32_dirent + dirent_start + 0
        iny
        lda (fat32_bufptr), y
        sta fat32_dirent + dirent_start + 1
        ldy #20
        lda (fat32_bufptr), y
        sta fat32_dirent + dirent_start + 2
        iny
        lda (fat32_bufptr), y
        sta fat32_dirent + dirent_start + 3
; Save lba + fat32_bufptr
        lda cur_context + context_lba + 0
        sta cur_context + context_dirent_lba + 0
        lda cur_context + context_lba + 1
        sta cur_context + context_dirent_lba + 1
        lda cur_context + context_lba + 2
        sta cur_context + context_dirent_lba + 2
        lda cur_context + context_lba + 3
        sta cur_context + context_dirent_lba + 3
        lda fat32_bufptr + 0
        sta cur_context + context_dirent_bufptr + 0
        lda fat32_bufptr + 1
        sta cur_context + context_dirent_bufptr + 1
; Increment buffer pointer to next entry
        clc
        lda fat32_bufptr + 0
        adc #32
        sta fat32_bufptr + 0
        lda fat32_bufptr + 1
        adc #0
        sta fat32_bufptr + 1
        sec
        rts
@next_entry_clear_lfn_buffer:
        stz lfn_index
@next_entry:
        clc
        lda fat32_bufptr + 0
        adc #32
        sta fat32_bufptr + 0
        lda fat32_bufptr + 1
        adc #0
        sta fat32_bufptr + 1
        jmp @fat32_read_dirent_loop
;-----------------------------------------------------------------------------
; decode_volume_label
;-----------------------------------------------------------------------------
decode_volume_label:
        ldy #0
@l1:
        lda (fat32_bufptr), y
        jsr filename_cp437_to_internal
        sta fat32_dirent + dirent_name, y
        iny
        cpy #11
        bne @l1
        dey
        lda #$20
@l2:
        cmp fat32_dirent + dirent_name, y
        bne @l3
        dey
        bpl @l2
@l3:
        iny
        lda #0
        sta fat32_dirent + dirent_name, y
        rts
;-----------------------------------------------------------------------------
; check_lfn_index
;
; * c=1: ok
;-----------------------------------------------------------------------------
check_lfn_index:
        lda lfn_index
        beq @expect_start
        lda lfn_index
        dec
        cmp (fat32_bufptr)
        beq @ok
        stz lfn_index
@expect_start:
        lda (fat32_bufptr)
        asl
        asl
        rts
@ok:
        sec
        rts
;-----------------------------------------------------------------------------
; add_lfn_entry
;-----------------------------------------------------------------------------
add_lfn_entry:
        ldy #31
@anon3:
        lda (fat32_bufptr), y
        sta (fat32_lfn_bufptr), y
        dey
        bpl @anon3
        clc
        lda fat32_lfn_bufptr + 0
        adc #32
        sta fat32_lfn_bufptr + 0
        lda fat32_lfn_bufptr + 1
        adc #0
        sta fat32_lfn_bufptr + 1
        rts
;-----------------------------------------------------------------------------
; decode_lfn_chars
;
; Convert 16 bit UCS-2-encoded LFN characters to private 8 bit encoding.
;
; In:   a  number of characters
;       x  target index (offset in fat32_dirent + dirent::name)
;       y  source index (offset in (fat32_lfn_bufptr))
; Out:  x  updated target index
;       y  updated source index
;       c  =0: terminating 0 character encountered
;-----------------------------------------------------------------------------
decode_lfn_chars:
        stx lfn_name_index
        sta lfn_char_count
@loop:
        lda (fat32_lfn_bufptr), y
        iny
        pha
        pha
        lda (fat32_lfn_bufptr), y
        iny
        plx
        pha
        jsr filename_char_ucs2_to_internal
        ldx lfn_name_index
        sta fat32_dirent + dirent_name, x
        inc lfn_name_index
        pla
        plx
        bne @cont
        tax
        beq @end
@cont:
        dec lfn_char_count
        bne @loop
        ldx lfn_name_index
        sec
        rts
@end:
        ldx lfn_name_index
        clc
        rts
;-----------------------------------------------------------------------------
; encode_lfn_chars
;
; Convert characters in private 8 bit encoding to 16 bit UCS-2 (LFN) encoding.
;
; In:   a  number of characters
;       x  target index (offset in (fat32_lfn_bufptr))
;       y  source index (offset in (fat32_ptr))
; Out:  x  updated target index
;       y  updated source index
;       c  =0: terminating 0 character encountered
;-----------------------------------------------------------------------------
encode_lfn_chars:
        sta lfn_char_count
@loop:
        lda (fat32_ptr), y
        pha
        phy
        phx
        jsr filename_char_internal_to_ucs2
        ply
        sta (fat32_lfn_bufptr), y
        iny
        txa
        sta (fat32_lfn_bufptr), y
        iny
        phy
        plx
        ply
        pla
        beq @end
        iny
        dec lfn_char_count
        bne @loop
        sec
        rts
@end:
        clc
        rts
;-----------------------------------------------------------------------------
; create_lfn
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
create_lfn:
; validate that filename is legal
        ldy name_offset
@validate_loop:
        lda (fat32_ptr), y
        beq @validate_ok
        jsr validate_char
        iny
        bcs @validate_loop
        lda #ERRNO_ILLEGAL_FILENAME
        jmp set_errno
@validate_ok:
; init buffer
        lda #<lfn_buf
        sta fat32_lfn_bufptr + 0
        lda #>lfn_buf
        sta fat32_lfn_bufptr + 1
        lda #1
        sta lfn_index
        ldy name_offset
@create_lfn_loop:
        phy
; create FLN template
; fill remainder bytes with $FF
        ldy #31
@anon4:
        lda #$ff
        sta (fat32_lfn_bufptr), y
        dey
        bne @anon4
; fill in special bytes
        ldy #0
        lda lfn_index
        sta (fat32_lfn_bufptr), y
        ldy #11
        lda #$0f
        sta (fat32_lfn_bufptr), y
        iny
        lda #0
        sta (fat32_lfn_bufptr), y
; leave checksum at offset 13 empty for now
        ldy #26
        lda #0
        sta (fat32_lfn_bufptr), y
        iny
        sta (fat32_lfn_bufptr), y
        ply
; put 13 chars into entry
        ldx #1
        lda #5
        jsr encode_lfn_chars
        bcc @name_done
        ldx #14
        lda #6
        jsr encode_lfn_chars
        bcc @name_done
        ldx #28
        lda #2
        jsr encode_lfn_chars
        bcc @name_done
; Is the next character zero-termination? If yes, stop here (length 13/26/39/...)
        lda (fat32_ptr), y
        beq @name_done
        clc
        lda fat32_lfn_bufptr + 0
        adc #32
        sta fat32_lfn_bufptr + 0
        lda fat32_lfn_bufptr + 1
        adc #0
        sta fat32_lfn_bufptr + 1
        inc lfn_index
        bra @create_lfn_loop
@name_done:
        lda (fat32_lfn_bufptr)
        sta lfn_count
        ora #$40
        sta (fat32_lfn_bufptr)
        sec
        rts
;-----------------------------------------------------------------------------
; fat32_read_dirent_filtered
;
; Returns next dirent that matches the name/pattern in (fat32_ptr)
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_read_dirent_filtered:
        stz fat32_errno
        jsr fat32_read_dirent
        bcc @error
        lda fat32_ptr + 0
        ora fat32_ptr + 1
        beq @ok
        ldy #0
        jsr match_name
        bcc fat32_read_dirent_filtered
@ok:
        sec
        rts
@error:
        clc
        rts
;-----------------------------------------------------------------------------
; fat32_chdir
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_chdir:
        stz fat32_errno
; Check if context is free
        lda cur_context + context_flags
        bne @error
; Find directory
        jsr find_dir
        bcs @l1
        lda #ERRNO_FILE_NOT_FOUND
        jmp set_errno
@l1:
; Set as current directory
        lda fat32_dirent + dirent_start + 0
        sta cur_volume + fs_cwd_cluster + 0
        lda fat32_dirent + dirent_start + 1
        sta cur_volume + fs_cwd_cluster + 1
        lda fat32_dirent + dirent_start + 2
        sta cur_volume + fs_cwd_cluster + 2
        lda fat32_dirent + dirent_start + 3
        sta cur_volume + fs_cwd_cluster + 3
        sec
        rts
@error:
        clc
        rts
;-----------------------------------------------------------------------------
; fat32_rename
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_rename:
        stz fat32_errno
; Check if context is free
        lda cur_context + context_flags
        beq @l0
@error:
        clc
        rts
@l0:
; Save first argument
        lda fat32_ptr + 0
        sta tmp_buf + 0
        lda fat32_ptr + 1
        sta tmp_buf + 1
@l1:
        lda tmp_buf + 0
        sta fat32_ptr + 0
        lda tmp_buf + 1
        sta fat32_ptr + 1
; Find file to rename
        lda #0
        jsr find_dirent
        bcs @l3
        lda #ERRNO_FILE_NOT_FOUND
        jmp set_errno
@l3:
; rescue shortname entry
        lda cur_context + context_dirent_bufptr + 0
        sta fat32_bufptr + 0
        lda cur_context + context_dirent_bufptr + 1
        sta fat32_bufptr + 1
        ldy #11
@loop:
        lda (fat32_bufptr), y
        sta tmp_entry - 11, y
        iny
        cpy #32
        bne @loop
; target name
        lda fat32_ptr2 + 0
        sta fat32_ptr + 0
        lda fat32_ptr2 + 1
        sta fat32_ptr + 1
        lda tmp_buf + 0
        sta fat32_ptr2 + 0
        lda tmp_buf + 1
        sta fat32_ptr2 + 1
; Make sure target name doesn't exist
        lda #0
        jsr find_dirent
        bcc @l6
; Error, file exists
        lda #ERRNO_FILE_EXISTS
        jmp set_errno
@l6:
; ensure we aren't trying to rename into a directory that doesn't exist
        ldy name_offset
@l6a:
        lda (fat32_ptr),y
        beq @l6b
        iny
        cmp #'/'
        bne @l6a
        lda #ERRNO_FILE_NOT_FOUND
        jmp set_errno
@l6b:
; Find space
        jsr find_space_for_lfn
        bcc @error
; Create short name
        jsr create_shortname
        bcc @error
; Write LFN entries
        jsr write_lfn_entries
        bcc @error
; Copy new shortname into sector buffer
        ldy #0
@l2:
        lda shortname_buf, y
        sta (fat32_bufptr), y
        iny
        cpy #11
        bne @l2
; restore remainder of short name entry
@l5:
        lda tmp_entry - 11, y
        sta (fat32_bufptr), y
        iny
        cpy #32
        bne @l5
; Write sector buffer to disk for new dirent
        jsr save_sector_buffer
        bcs @in80
        jmp @error
@in80:
; set up old entry for deletion
        lda fat32_ptr2 + 0
        sta fat32_ptr + 0
        lda fat32_ptr2 + 1
        sta fat32_ptr + 1
        lda #0
        jsr find_dirent
        bcs @l7
        lda #ERRNO_FILE_NOT_FOUND
        jmp set_errno
@l7:
; delete
        sec
        jmp delete_entry
;-----------------------------------------------------------------------------
; fat32_set_attribute
;
; A: File attribute
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_set_attribute:
        stz fat32_errno
        and #239
        sta tmp_buf
; Check if context is free
        lda cur_context + context_flags
        beq @l0
@error:
        clc
        rts
@l0:
; Find file
        lda #0
        jsr find_dirent
        bcs @l3
        lda #ERRNO_FILE_NOT_FOUND
        jmp set_errno
@l3:
; Set attribute
        lda cur_context + context_dirent_bufptr + 0
        sta fat32_bufptr + 0
        lda cur_context + context_dirent_bufptr + 1
        sta fat32_bufptr + 1
        ldy #11
        lda (fat32_bufptr), y
        and #$10
        ora tmp_buf
        sta (fat32_bufptr), y
; Write sector buffer to disk
        jmp save_sector_buffer
;-----------------------------------------------------------------------------
; fat32_delete
;-----------------------------------------------------------------------------
fat32_delete:
        stz fat32_errno
; Check if context is free
        lda cur_context + context_flags
        bne @error
        jsr delete_file
        bcs @l1
        lda #ERRNO_FILE_NOT_FOUND
        jmp set_errno
@error:
        clc
@l1:
        rts
;-----------------------------------------------------------------------------
; fat32_rmdir
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_rmdir:
        stz fat32_errno
; Check if context is free
        lda cur_context + context_flags
        beq @l1
@error:
        clc
        rts
@l1:
; Find directory
        jsr find_dir
        bcs @l2
@fnf:
        lda #ERRNO_FILE_NOT_FOUND
        jmp set_errno
@l2:
; make sure user isn't trying to remove '.' or '..' entries
        jsr check_dot_or_dotdot
        bcs @fnf
; Open directory
        lda fat32_dirent + dirent_start + 0
        sta cur_context + context_cluster + 0
        lda fat32_dirent + dirent_start + 1
        sta cur_context + context_cluster + 1
        lda fat32_dirent + dirent_start + 2
        sta cur_context + context_cluster + 2
        lda fat32_dirent + dirent_start + 3
        sta cur_context + context_cluster + 3
        jsr open_cluster
        bcc @error
; Make sure directory is empty
@next:
        jsr fat32_read_dirent
        bcs @l3
        lda fat32_errno
        beq @done
        clc
        rts
@l3:
        jsr check_dot_or_dotdot
        bcs @next
        lda #ERRNO_DIR_NOT_EMPTY
        jmp set_errno
@done:
; Find directory
        jsr find_dir
        bcc @error
        clc
        jsr delete_entry
        bcs @l4
        rts
@l4:
; Unlink cluster chain
        lda fat32_dirent + dirent_start + 0
        sta cur_context + context_cluster + 0
        lda fat32_dirent + dirent_start + 1
        sta cur_context + context_cluster + 1
        lda fat32_dirent + dirent_start + 2
        sta cur_context + context_cluster + 2
        lda fat32_dirent + dirent_start + 3
        sta cur_context + context_cluster + 3
        jmp unlink_cluster_chain
check_dot_or_dotdot:
        lda fat32_dirent + dirent_name
        cmp #'.'
        bne @no
        lda fat32_dirent + dirent_name + 1
        beq @yes
        cmp #'.'
        bne @no
        lda fat32_dirent + dirent_name + 2
        beq @yes
@no:
        clc
        rts
@yes:
        sec
        rts
;-----------------------------------------------------------------------------
; fat32_open
;
; Open file specified in string pointed to by fat32_ptr
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_open:
        stz fat32_errno
; Check if context is free
        lda cur_context + context_flags
        bne @error
; Find file
        jsr find_file
        bcs @l1
        lda #ERRNO_FILE_NOT_FOUND
        jmp set_errno
@error:
        clc
        rts
@l1:
; Open file
        stz cur_context + context_eof
        stz cur_context + context_file_offset + 0
        stz cur_context + context_file_offset + 1
        stz cur_context + context_file_offset + 2
        stz cur_context + context_file_offset + 3
        lda fat32_dirent + dirent_size + 0
        sta cur_context + context_file_size + 0
        lda fat32_dirent + dirent_size + 1
        sta cur_context + context_file_size + 1
        lda fat32_dirent + dirent_size + 2
        sta cur_context + context_file_size + 2
        lda fat32_dirent + dirent_size + 3
        sta cur_context + context_file_size + 3
        lda fat32_dirent + dirent_start + 0
        sta cur_context + context_start_cluster + 0
        lda fat32_dirent + dirent_start + 1
        sta cur_context + context_start_cluster + 1
        lda fat32_dirent + dirent_start + 2
        sta cur_context + context_start_cluster + 2
        lda fat32_dirent + dirent_start + 3
        sta cur_context + context_start_cluster + 3
        lda fat32_dirent + dirent_start + 0
        sta cur_context + context_cluster + 0
        lda fat32_dirent + dirent_start + 1
        sta cur_context + context_cluster + 1
        lda fat32_dirent + dirent_start + 2
        sta cur_context + context_cluster + 2
        lda fat32_dirent + dirent_start + 3
        sta cur_context + context_cluster + 3
; If the file is of size 0, then any write must allocate the first cluster
        lda cur_context + context_file_size + 0
        ora cur_context + context_file_size + 1
        ora cur_context + context_file_size + 2
        ora cur_context + context_file_size + 3
        bne @l2
; Set up fat32_bufptr to trigger cluster allocation at first write
        lda #<sector_buffer_end
        sta fat32_bufptr + 0
        lda #>sector_buffer_end
        sta fat32_bufptr + 1
        bra @l3
@l2:
        jsr open_cluster
        bcc @error
@l3:
; Set context as in-use
        lda #FLAG_IN_USE
        sta cur_context + context_flags
; Success
        sec
        rts
;-----------------------------------------------------------------------------
; find_space_for_lfn
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
find_space_for_lfn:
; Create LFN
        jsr create_lfn
        bcc @error
        stz free_entry_count
; Find free directory entry
        lda tmp_dir_cluster + 0
        sta cur_context + context_cluster + 0
        lda tmp_dir_cluster + 1
        sta cur_context + context_cluster + 1
        lda tmp_dir_cluster + 2
        sta cur_context + context_cluster + 2
        lda tmp_dir_cluster + 3
        sta cur_context + context_cluster + 3
        jsr open_cluster
        bcc @error
@next_entry:
; Load next sector if at end of buffer (allocate and clear new cluster if needed)
        lda fat32_bufptr + 0
        cmp #<sector_buffer_end
        bne @l1
        lda fat32_bufptr + 1
        cmp #>sector_buffer_end
        bne @l1
        lda #3
        jsr next_sector
        bcs @l1
@error:
        clc
        rts
@l1:
; Is this entry free?
        lda (fat32_bufptr)
        beq @free_entry
        cmp #$E5
        beq @free_entry
        stz free_entry_count
@try_next:
; Increment buffer pointer to next entry
        clc
        lda fat32_bufptr + 0
        adc #32
        sta fat32_bufptr + 0
        lda fat32_bufptr + 1
        adc #0
        sta fat32_bufptr + 1
        bra @next_entry
; Free directory entry found
@free_entry:
        lda free_entry_count
        bne @not_first_free_entry
; remember where the first free one was
        jsr mark_dir_entry
@not_first_free_entry:
        lda free_entry_count
        inc free_entry_count
        cmp lfn_count
        bne @try_next
; enough consecutive entries found
; -> set pointer to first free entry
        jmp rewind_dir_entry
;-----------------------------------------------------------------------------
; mark_dir_entry
;
; Save current cluster, LBA and directory entry index.
;-----------------------------------------------------------------------------
mark_dir_entry:
; save cluster
        lda cur_context + context_cluster + 0
        sta marked_entry_cluster + 0
        lda cur_context + context_cluster + 1
        sta marked_entry_cluster + 1
        lda cur_context + context_cluster + 2
        sta marked_entry_cluster + 2
        lda cur_context + context_cluster + 3
        sta marked_entry_cluster + 3
; save sector within cluster
        lda cur_context + context_cluster_sector
        sta marked_entry_cluster_sector
; save LBA
        lda cur_context + context_lba + 0
        sta marked_entry_lba + 0
        lda cur_context + context_lba + 1
        sta marked_entry_lba + 1
        lda cur_context + context_lba + 2
        sta marked_entry_lba + 2
        lda cur_context + context_lba + 3
        sta marked_entry_lba + 3
; save offset
        lda fat32_bufptr + 0
        sta marked_entry_offset + 0
        lda fat32_bufptr + 1
        sta marked_entry_offset + 1
        rts
;-----------------------------------------------------------------------------
; rewind_dir_entry
;
; Restore cluster, LBA and directory entry index.
;-----------------------------------------------------------------------------
rewind_dir_entry:
; restore cluster
        lda marked_entry_cluster + 0
        sta cur_context + context_cluster + 0
        lda marked_entry_cluster + 1
        sta cur_context + context_cluster + 1
        lda marked_entry_cluster + 2
        sta cur_context + context_cluster + 2
        lda marked_entry_cluster + 3
        sta cur_context + context_cluster + 3
; restore sector within cluster
        lda marked_entry_cluster_sector
        sta cur_context + context_cluster_sector
; restore LBA
        lda marked_entry_lba + 0
        sta cur_context + context_lba + 0
        lda marked_entry_lba + 1
        sta cur_context + context_lba + 1
        lda marked_entry_lba + 2
        sta cur_context + context_lba + 2
        lda marked_entry_lba + 3
        sta cur_context + context_lba + 3
; restore entry
        lda marked_entry_offset + 0
        sta fat32_bufptr + 0
        lda marked_entry_offset + 1
        sta fat32_bufptr + 1
; load
        jmp load_sector_buffer
;-----------------------------------------------------------------------------
; write_lfn_entries
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
write_lfn_entries:
        dec lfn_count
        bpl @l1
        sec
        rts
@l1:
; Copy LFN entry
        ldy #31
@l2b:
        lda (fat32_lfn_bufptr), y
        sta (fat32_bufptr), y
        dey
        bpl @l2b
; set checksum
        ldy #13
        lda lfn_checksum
        sta (fat32_bufptr), y
        jsr save_sector_buffer
        bcs @ok
@error:
        clc
        rts
@ok:
        clc
        lda fat32_bufptr + 0
        adc #32
        sta fat32_bufptr + 0
        lda fat32_bufptr + 1
        adc #0
        sta fat32_bufptr + 1
        sec
        lda fat32_lfn_bufptr + 0
        sbc #32
        sta fat32_lfn_bufptr + 0
        lda fat32_lfn_bufptr + 1
        sbc #0
        sta fat32_lfn_bufptr + 1
        lda fat32_bufptr + 0
        cmp #<sector_buffer_end
        bne @l1b
        lda fat32_bufptr + 1
        cmp #>sector_buffer_end
        bne @l1b
        lda #0
        jsr next_sector
        bcc @error
@l1b:
        bra write_lfn_entries
@write_lfn_entries_end:
        rts
;-----------------------------------------------------------------------------
; create_dir_entry
;
; A: File attribute
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
create_dir_entry:
        sta tmp_attrib
; Find space
        jsr find_space_for_lfn
        bcs @l1
@error:
        clc
        rts
@l1:
; Create short name
        jsr create_shortname
        bcc @error
; Write LFN entries
        jsr write_lfn_entries
        bcc @error
; Write short name entry
; Copy shortname in new entry
        ldy #0
@l2:
        lda shortname_buf, y
        sta (fat32_bufptr), y
        iny
        cpy #11
        bne @l2
; File attribute
        lda tmp_attrib
        sta (fat32_bufptr), y
        iny
; Zero fill rest of entry
        lda #0
@l3:
        sta (fat32_bufptr), y
        iny
        cpy #32
        bne @l3
; Save lba + fat32_bufptr
        lda cur_context + context_lba + 0
        sta cur_context + context_dirent_lba + 0
        lda cur_context + context_lba + 1
        sta cur_context + context_dirent_lba + 1
        lda cur_context + context_lba + 2
        sta cur_context + context_dirent_lba + 2
        lda cur_context + context_lba + 3
        sta cur_context + context_dirent_lba + 3
        lda fat32_bufptr + 0
        sta cur_context + context_dirent_bufptr + 0
        lda fat32_bufptr + 1
        sta cur_context + context_dirent_bufptr + 1
; Write sector buffer to disk
        jsr save_sector_buffer
        bcc @error
; Set context as in-use
        lda #FLAG_IN_USE
        sta cur_context + context_flags
; Set up fat32_bufptr to trigger cluster allocation at first write
        lda #<sector_buffer_end
        sta fat32_bufptr + 0
        lda #>sector_buffer_end
        sta fat32_bufptr + 1
        sec
        rts
;-----------------------------------------------------------------------------
; fat32_create
;
; Create file.
;
; c=1: Delete it if it already exists.
;-----------------------------------------------------------------------------
fat32_create:
        php
        stz fat32_errno
; Check if context is free
        lda cur_context + context_flags
        beq @l1
        plp
@error:
        clc
        rts
@l1:
; Check if a directory exists with the same name
        lda #$40
        jsr find_dirent
        bcc @l2
        plp
        lda #ERRNO_FILE_EXISTS
        jmp set_errno
; Check if file already exists?
@l2:
        lda #$80
        jsr find_dirent
        bcs @exists
        plp
        lda fat32_errno
        bne @error
        bra @ok
@exists:
        plp
        bcs @overwrite
        lda #ERRNO_FILE_EXISTS
        jmp set_errno
@overwrite:
; Delete file first if it exists
        jsr delete_file2
        bcc @error
@ok:
        lda #0
        jmp create_dir_entry
;-----------------------------------------------------------------------------
; fat32_mkdir
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_mkdir:
        stz fat32_errno
; Check if context is free
        lda cur_context + context_flags
        bne @error
; Check if directory doesn't exist yet
        lda #0
        jsr find_dirent
        bcc @l0
        lda #ERRNO_FILE_EXISTS
        jsr set_errno
        bra @error
@l0:
; Create directory entry
        lda #$10
        jsr create_dir_entry
        bcc @error
; Allocate the cluster
        jsr allocate_first_cluster
        bcc @error
        jsr clear_cluster
        bcc @error
        jsr open_cluster
        bcs @l1
@error:
        jmp error_clear_context
@l1:
; Create '.' and '..' entries
        ldy #0
        lda #' '
@l2:
        sta sector_buffer + 0, y
        sta sector_buffer + 32, y
        iny
        cpy #11
        bne @l2
        lda #'.'
        sta sector_buffer + 0
        sta sector_buffer + 32 + 0
        sta sector_buffer + 32 + 1
        lda #$10
        sta sector_buffer + 11
        sta sector_buffer + 32 + 11
        lda cur_volume + fs_free_cluster + 0
        sta sector_buffer + 26
        lda cur_volume + fs_free_cluster + 1
        sta sector_buffer + 27
        lda cur_volume + fs_free_cluster + 2
        sta sector_buffer + 20
        lda cur_volume + fs_free_cluster + 3
        sta sector_buffer + 21
        lda tmp_dir_cluster + 0
        sta sector_buffer + 32 + 26
        lda tmp_dir_cluster + 1
        sta sector_buffer + 32 + 27
        lda tmp_dir_cluster + 2
        sta sector_buffer + 32 + 20
        lda tmp_dir_cluster + 3
        sta sector_buffer + 32 + 21
; Set sector as dirty
        lda cur_context + context_flags
        ora #FLAG_DIRTY
        sta cur_context + context_flags
        jmp fat32_close
;-----------------------------------------------------------------------------
; fat32_close
;
; Close current file
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_close:
        stz fat32_errno
        lda cur_context + context_flags
        bne @anon5
        jmp @done
@anon5:
; Write current sector if dirty
        jsr sync_sector_buffer
        bcs @anon6
        jmp error_clear_context
@anon6:
; Update directory entry with new size and mdate if needed
        lda cur_context + context_flags
        bit #FLAG_DIRENT
        bne @anon7
        jmp @done
@anon7:
        and #251
        sta cur_context + context_flags
; Load sector of directory entry
        lda cur_context + context_dirent_lba + 0
        sta cur_context + context_lba + 0
        lda cur_context + context_dirent_lba + 1
        sta cur_context + context_lba + 1
        lda cur_context + context_dirent_lba + 2
        sta cur_context + context_lba + 2
        lda cur_context + context_dirent_lba + 3
        sta cur_context + context_lba + 3
        jsr load_sector_buffer
        bcs @anon8
        jmp error_clear_context
@anon8:
; Write size to directory entry
        lda cur_context + context_dirent_bufptr + 0
        sta fat32_bufptr + 0
        lda cur_context + context_dirent_bufptr + 1
        sta fat32_bufptr + 1
        ldy #28
        lda cur_context + context_file_size + 0
        sta (fat32_bufptr), y
        iny
        lda cur_context + context_file_size + 1
        sta (fat32_bufptr), y
        iny
        lda cur_context + context_file_size + 2
        sta (fat32_bufptr), y
        iny
        lda cur_context + context_file_size + 3
        sta (fat32_bufptr), y
; Encode mtime timestamp
@ts1:
        lda fat32_time_year
        inc
        bne @ts3
; no time set up
        lda #0
        ldy #$16
        sta (fat32_bufptr), y
        iny
        sta (fat32_bufptr), y
        iny
        sta (fat32_bufptr), y
        iny
        sta (fat32_bufptr), y
        bra @ts2
@ts3:
        ldy #$16
        lda fat32_time_minutes
        tax
        asl
        asl
        asl
        asl
        asl
        sta (fat32_bufptr), y
        lda fat32_time_seconds
        lsr
        ora (fat32_bufptr), y
        sta (fat32_bufptr), y
        iny
        txa
        lsr
        lsr
        lsr
        sta (fat32_bufptr), y
        lda fat32_time_hours
        asl
        asl
        asl
        ora (fat32_bufptr), y
        sta (fat32_bufptr), y
        iny
        lda fat32_time_month
        tax
        asl
        asl
        asl
        asl
        asl
        ora fat32_time_day
        sta (fat32_bufptr), y
        iny
        txa
        lsr
        lsr
        lsr
        sta (fat32_bufptr), y
        lda fat32_time_year
        asl
        ora (fat32_bufptr), y
        sta (fat32_bufptr), y
@ts2:
; Fill creation date if empty
        ldy #$0e
        lda (fat32_bufptr), y
        iny
        ora (fat32_bufptr), y
        iny
        ora (fat32_bufptr), y
        iny
        ora (fat32_bufptr), y
        bne @ts4
        ldy #$16
        lda (fat32_bufptr), y
        ldy #$0e
        sta (fat32_bufptr), y
        ldy #$17
        lda (fat32_bufptr), y
        ldy #$0f
        sta (fat32_bufptr), y
        ldy #$18
        lda (fat32_bufptr), y
        ldy #$10
        sta (fat32_bufptr), y
        ldy #$19
        lda (fat32_bufptr), y
        ldy #$11
        sta (fat32_bufptr), y
@ts4:
; Write directory sector
        jsr save_sector_buffer
        bcc error_clear_context
@done:
        ldx #0
@in101_1:
        stz cur_context, x
        inx
        cpx #31
        bne @in101_1
        sec
        rts
;-----------------------------------------------------------------------------
; error_clear_context
;
; Call this instead of fat32_close if there has been an error to avoid cached
; writes and possible further inconsistencies.
;-----------------------------------------------------------------------------
error_clear_context:
        ldx #0
@in102_1:
        stz cur_context, x
        inx
        cpx #31
        bne @in102_1
        clc
        rts
;-----------------------------------------------------------------------------
; fat32_read_byte
;
; Out:  a      byte
;       x      =$ff: EOF after this byte
;       c      =0: success
;              =1: failure (includes reading past EOF)
;       errno  =0: no error, or reading past EOF
;              =ERRNO_READ: read error
;-----------------------------------------------------------------------------
fat32_read_byte:
        stz fat32_errno
; Bytes remaining?
        bit cur_context + context_eof
        bmi @error
; At end of buffer?
        lda fat32_bufptr + 0
        cmp #<sector_buffer_end
        bne @l2
        lda fat32_bufptr + 1
        cmp #>sector_buffer_end
        bne @l2
        lda #0
        jsr next_sector
        bcc @error
@l2:
; Increment offset within file
        inc cur_context + context_file_offset + 0
        bne @in104_1
        inc cur_context + context_file_offset + 1
        bne @in104_1
        inc cur_context + context_file_offset + 2
        bne @in104_1
        inc cur_context + context_file_offset + 3
@in104_1:
        ldx #0
        lda cur_context + context_file_offset + 0
        cmp cur_context + context_file_size + 0
        bne @l3
        lda cur_context + context_file_offset + 1
        cmp cur_context + context_file_size + 1
        bne @l3
        lda cur_context + context_file_offset + 2
        cmp cur_context + context_file_size + 2
        bne @l3
        lda cur_context + context_file_offset + 3
        cmp cur_context + context_file_size + 3
        bne @l3
        ldx #$ff
        stx cur_context + context_eof
@l3:
; Get byte from buffer
        lda (fat32_bufptr)
        inc fat32_bufptr
        bne @in106_1
        inc fat32_bufptr + 1
@in106_1:
        sec
        rts
@error:
        clc
        rts
;-----------------------------------------------------------------------------
; fat32_read_long
;
; .A                 : destination data bank
; fat32_ptr          : pointer to store read data
; fat32_size (16-bit): size of data to read
; c                  : if set, and .A=0, copy all bytes to same
;                      destination address via original read routine
; mx=1, e=0          : 65C816 native mode required.
;
; On return fat32_size reflects the number of bytes actually read
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; fat32_read
;
; fat32_ptr          : pointer to store read data
; fat32_size (16-bit): size of data to read
; c=1                : copy all bytes to same destination address.
;
; On return fat32_size reflects the number of bytes actually read
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_read:
        stz fat32_errno
; Store carry flag
        ror krn_ptr1
        lda fat32_size + 0
        sta fat32_ptr2 + 0
        lda fat32_size + 1
        sta fat32_ptr2 + 1
fat32_read_again:
; Calculate number of bytes remaining in file
        sec
        lda cur_context + context_file_size + 0
        sbc cur_context + context_file_offset + 0
        sta tmp_buf + 0
        lda cur_context + context_file_size + 1
        sbc cur_context + context_file_offset + 1
        sta tmp_buf + 1
        lda cur_context + context_file_size + 2
        sbc cur_context + context_file_offset + 2
        sta tmp_buf + 2
        lda cur_context + context_file_size + 3
        sbc cur_context + context_file_offset + 3
        sta tmp_buf + 3
        lda tmp_buf + 0
        ora tmp_buf + 1
        ora tmp_buf + 2
        ora tmp_buf + 3
        bne @l1
        clc
        jmp fat32_read_done
@l1:
; Calculate number of bytes remaining in buffer
        sec
        lda #<sector_buffer_end
        sbc fat32_bufptr + 0
        sta bytecnt + 0
        lda #>sector_buffer_end
        sbc fat32_bufptr + 1
        sta bytecnt + 1
        ora bytecnt + 0
        bne @nonzero
; At end of buffer, read next sector
        lda #0
        jsr next_sector
        bcs @l2
; No sectors left (this shouldn't happen with a correct file size)
        lda #ERRNO_FS_INCONSISTENT
        jsr set_errno
        sec
        jmp fat32_read_done
@l2:
        lda #2
        sta bytecnt + 1
@nonzero:
; if (fat32_size - bytecnt < 0) bytecnt = fat32_size
        sec
        lda fat32_size + 0
        sbc bytecnt + 0
        lda fat32_size + 1
        sbc bytecnt + 1
        bcs @l3
        lda fat32_size + 0
        sta bytecnt + 0
        lda fat32_size + 1
        sta bytecnt + 1
@l3:
; if (bytecnt > 256) bytecnt = 256
        lda bytecnt + 1
        beq @l4
        stz bytecnt + 0
        lda #1
        sta bytecnt + 1
@l4:
; if (tmp_buf - bytecnt < 0) bytecnt = tmp_buf
        sec
        lda tmp_buf + 0
        sbc bytecnt + 0
        lda tmp_buf + 1
        sbc bytecnt + 1
        lda tmp_buf + 2
        sbc #0
        lda tmp_buf + 3
        sbc #0
        bpl @l5
; Handle the edge case of the remaining bytes in the file being >= 2GiB
; Quick check, and if so, we're in no danger of the bytecnt exceeding
; the remainder of the file's length.
        lda tmp_buf + 3
        bmi @l5
        lda tmp_buf + 0
        sta bytecnt + 0
        lda tmp_buf + 1
        sta bytecnt + 1
@l5:
; Copy bytecnt bytes from buffer
        ldy bytecnt
        bit krn_ptr1
        bpl @l5a
        jmp x16_stream_copy
@l5a:
        dey
        beq @l6b
@l6:
        lda (fat32_bufptr), y
        sta (fat32_ptr), y
        dey
        bne @l6
@l6b:
        lda (fat32_bufptr), y
        sta (fat32_ptr), y
fat32_read_cont1:
; fat32_ptr += bytecnt, fat32_bufptr += bytecnt, fat32_size -= bytecnt, file_offset += bytecnt
        clc
        lda fat32_ptr + 0
        adc bytecnt + 0
        sta fat32_ptr + 0
        lda fat32_ptr + 1
        adc bytecnt + 1
        sta fat32_ptr + 1
fat32_read_cont2:
        clc
        lda fat32_bufptr + 0
        adc bytecnt + 0
        sta fat32_bufptr + 0
        lda fat32_bufptr + 1
        adc bytecnt + 1
        sta fat32_bufptr + 1
        sec
        lda fat32_size + 0
        sbc bytecnt + 0
        sta fat32_size + 0
        lda fat32_size + 1
        sbc bytecnt + 1
        sta fat32_size + 1
        clc
        lda cur_context + context_file_offset + 0
        adc bytecnt + 0
        sta cur_context + context_file_offset + 0
        lda cur_context + context_file_offset + 1
        adc bytecnt + 1
        sta cur_context + context_file_offset + 1
        lda cur_context + context_file_offset + 2
        adc #0
        sta cur_context + context_file_offset + 2
        lda cur_context + context_file_offset + 3
        adc #0
        sta cur_context + context_file_offset + 3
; Check if done
        lda fat32_size + 0
        ora fat32_size + 1
        beq @anon9
        jmp fat32_read_again
@anon9:
        sec
fat32_read_done:
; Calculate number of bytes read
        php
        sec
        lda fat32_ptr2 + 0
        sbc fat32_size + 0
        sta fat32_size + 0
        lda fat32_ptr2 + 1
        sbc fat32_size + 1
        sta fat32_size + 1
        plp
        rts
;-----------------------------------------------------------------------------
x16_stream_copy:
; move Y (bytecnt) into X for countdown
; load Y with 0 and use as index counting forward to preserve byte order.
;               as the main loop at @6a above would reverse the bytes.
        tya
        tax
        ldy #0
        dex
        beq @last
@loop:
        lda (fat32_bufptr),y
        sta (fat32_ptr)
        iny
        dex
        bne @loop
@last:
        lda (fat32_bufptr),y
        sta (fat32_ptr)
        jmp fat32_read_cont2
;-----------------------------------------------------------------------------
; allocate_first_cluster
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
allocate_first_cluster:
        jsr allocate_cluster
        bcs @l1
@error:
        rts
@l1:
; Load sector of directory entry
        lda cur_context + context_dirent_lba + 0
        sta cur_context + context_lba + 0
        lda cur_context + context_dirent_lba + 1
        sta cur_context + context_lba + 1
        lda cur_context + context_dirent_lba + 2
        sta cur_context + context_lba + 2
        lda cur_context + context_dirent_lba + 3
        sta cur_context + context_lba + 3
        jsr load_sector_buffer
        bcc @error
        lda cur_context + context_dirent_bufptr + 0
        sta fat32_bufptr + 0
        lda cur_context + context_dirent_bufptr + 1
        sta fat32_bufptr + 1
; Write cluster number to directory entry
        ldy #26
        lda cur_volume + fs_free_cluster + 0
        sta (fat32_bufptr), y
        iny
        lda cur_volume + fs_free_cluster + 1
        sta (fat32_bufptr), y
        ldy #20
        lda cur_volume + fs_free_cluster + 2
        sta (fat32_bufptr), y
        iny
        lda cur_volume + fs_free_cluster + 3
        sta (fat32_bufptr), y
; Write directory sector
        jsr save_sector_buffer
        bcc @error
; Set allocated cluster as current
        lda cur_volume + fs_free_cluster + 0
        sta cur_context + context_cluster + 0
        lda cur_volume + fs_free_cluster + 1
        sta cur_context + context_cluster + 1
        lda cur_volume + fs_free_cluster + 2
        sta cur_context + context_cluster + 2
        lda cur_volume + fs_free_cluster + 3
        sta cur_context + context_cluster + 3
; Set allocated cluster as start cluster
        lda cur_volume + fs_free_cluster + 0
        sta cur_context + context_start_cluster + 0
        lda cur_volume + fs_free_cluster + 1
        sta cur_context + context_start_cluster + 1
        lda cur_volume + fs_free_cluster + 2
        sta cur_context + context_start_cluster + 2
        lda cur_volume + fs_free_cluster + 3
        sta cur_context + context_start_cluster + 3
        sec
        rts
;-----------------------------------------------------------------------------
; write_end_of_buffer
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
write_end_of_buffer:
; Is this the first cluster?
        lda cur_context + context_file_size + 0
        ora cur_context + context_file_size + 1
        ora cur_context + context_file_size + 2
        ora cur_context + context_file_size + 3
        beq @first_cluster
; Go to next sector (allocate cluster if needed)
        lda #1
        jmp next_sector
@first_cluster:
        jsr allocate_first_cluster
        bcs @l1
        rts
@l1:
; Load in cluster
        jmp open_cluster
;-----------------------------------------------------------------------------
; fat32_write_byte
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_write_byte:
        stz fat32_errno
; At end of buffer? (preserve A)
        ldx fat32_bufptr + 0
        cpx #<sector_buffer_end
        bne @write_byte
        ldx fat32_bufptr + 1
        cpx #>sector_buffer_end
        bne @write_byte
; Handle end of buffer condition
        pha
        jsr write_end_of_buffer
        pla
        bcs @write_byte
        rts
@write_byte:
; Write byte
        sta (fat32_bufptr)
        inc fat32_bufptr
        bne @in120_1
        inc fat32_bufptr + 1
@in120_1:
; Set sector as dirty, dirent needs update
        lda cur_context + context_flags
        ora #6
        sta cur_context + context_flags
        inc cur_context + context_file_offset + 0
        bne @in121_1
        inc cur_context + context_file_offset + 1
        bne @in121_1
        inc cur_context + context_file_offset + 2
        bne @in121_1
        inc cur_context + context_file_offset + 3
@in121_1:
; if (file_size - file_offset < 0) file_size = file_offset
        sec
        lda cur_context + context_file_size + 0
        sbc cur_context + context_file_offset + 0
        lda cur_context + context_file_size + 1
        sbc cur_context + context_file_offset + 1
        lda cur_context + context_file_size + 2
        sbc cur_context + context_file_offset + 2
        lda cur_context + context_file_size + 3
        sbc cur_context + context_file_offset + 3
        bpl @l1
        lda cur_context + context_file_offset + 0
        sta cur_context + context_file_size + 0
        lda cur_context + context_file_offset + 1
        sta cur_context + context_file_size + 1
        lda cur_context + context_file_offset + 2
        sta cur_context + context_file_size + 2
        lda cur_context + context_file_offset + 3
        sta cur_context + context_file_size + 3
@l1:
        sec
        rts
;-----------------------------------------------------------------------------
; fat32_write
;
; fat32_ptr          : pointer to data to write
; fat32_size (16-bit): size of data to write
; c=1                : copy all bytes from same source address.
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_write:
        stz fat32_errno
; Store carry flag
        ror krn_ptr1
; Calculate number of bytes remaining in buffer
        sec
        lda #<sector_buffer_end
        sbc fat32_bufptr + 0
        sta bytecnt + 0
        lda #>sector_buffer_end
        sbc fat32_bufptr + 1
        sta bytecnt + 1
        ora bytecnt + 0
        bne @nonzero
; Handle end of buffer condition
        jsr write_end_of_buffer
        bcs @l1
        rts
@l1:
        lda #2
        sta bytecnt + 1
@nonzero:
; if (fat32_size - bytecnt < 0) bytecnt = fat32_size
        sec
        lda fat32_size + 0
        sbc bytecnt + 0
        lda fat32_size + 1
        sbc bytecnt + 1
        bcs @l2
        lda fat32_size + 0
        sta bytecnt + 0
        lda fat32_size + 1
        sta bytecnt + 1
@l2:
; if (bytecnt > 256) bytecnt = 256
        lda bytecnt + 1
        beq @l3
        stz bytecnt + 0
        lda #1
        sta bytecnt + 1
@l3:
; Copy bytecnt bytes into buffer
        ldy bytecnt
        bit krn_ptr1
        bpl @in124
        jmp @stream_save
@in124:
@l3a:
        dey
        beq @l4b
@l4:
        lda (fat32_ptr), y
        sta (fat32_bufptr), y
        dey
        bne @l4
@l4b:
        lda (fat32_ptr), y
        sta (fat32_bufptr), y
@l4c:
; fat32_ptr += bytecnt, fat32_bufptr += bytecnt, fat32_size -= bytecnt, file_offset += bytecnt
        clc
        lda fat32_ptr + 0
        adc bytecnt + 0
        sta fat32_ptr + 0
        lda fat32_ptr + 1
        adc bytecnt + 1
        sta fat32_ptr + 1
@l4d:
        clc
        lda fat32_bufptr + 0
        adc bytecnt + 0
        sta fat32_bufptr + 0
        lda fat32_bufptr + 1
        adc bytecnt + 1
        sta fat32_bufptr + 1
        sec
        lda fat32_size + 0
        sbc bytecnt + 0
        sta fat32_size + 0
        lda fat32_size + 1
        sbc bytecnt + 1
        sta fat32_size + 1
        clc
        lda cur_context + context_file_offset + 0
        adc bytecnt + 0
        sta cur_context + context_file_offset + 0
        lda cur_context + context_file_offset + 1
        adc bytecnt + 1
        sta cur_context + context_file_offset + 1
        lda cur_context + context_file_offset + 2
        adc #0
        sta cur_context + context_file_offset + 2
        lda cur_context + context_file_offset + 3
        adc #0
        sta cur_context + context_file_offset + 3
; if (file_size - file_offset < 0) file_size = file_offset
        sec
        lda cur_context + context_file_size + 0
        sbc cur_context + context_file_offset + 0
        lda cur_context + context_file_size + 1
        sbc cur_context + context_file_offset + 1
        lda cur_context + context_file_size + 2
        sbc cur_context + context_file_offset + 2
        lda cur_context + context_file_size + 3
        sbc cur_context + context_file_offset + 3
        bpl @l5
        lda cur_context + context_file_offset + 0
        sta cur_context + context_file_size + 0
        lda cur_context + context_file_offset + 1
        sta cur_context + context_file_size + 1
        lda cur_context + context_file_offset + 2
        sta cur_context + context_file_size + 2
        lda cur_context + context_file_offset + 3
        sta cur_context + context_file_size + 3
@l5:
; Set sector as dirty, dirent needs update
        lda cur_context + context_flags
        ora #6
        sta cur_context + context_flags
; Check if done
        lda fat32_size + 0
        ora fat32_size + 1
        beq @l6
        jmp fat32_write
@l6:
        sec
        rts
@stream_save:
; Copy bytecnt bytes into buffer
        ldy #0
@l7:
        lda (fat32_ptr)
        sta (fat32_bufptr), y
        iny
        cpy bytecnt
        bne @l7
        jmp @l4d
;-----------------------------------------------------------------------------
; fat32_get_free_space
;-----------------------------------------------------------------------------
fat32_get_free_space:
        lda cur_volume + fs_free_clusters + 0
        sta fat32_size + 0
        lda cur_volume + fs_free_clusters + 1
        sta fat32_size + 1
        lda cur_volume + fs_free_clusters + 2
        sta fat32_size + 2
        lda cur_volume + fs_free_clusters + 3
        sta fat32_size + 3
        lda cur_volume + fs_cluster_shift
        cmp #0
        beq @l512b
        sec
        sbc #1
        tax
        cpx #0
        beq @done
@l1:
        asl fat32_size + 0
        rol fat32_size + 1
        rol fat32_size + 2
        rol fat32_size + 3
        dex
        bne @l1
@done:
        sec
        rts
@l512b:
        lsr fat32_size + 3
        ror fat32_size + 2
        ror fat32_size + 1
        ror fat32_size + 0
        bra @done
;-----------------------------------------------------------------------------
; fat32_next_sector
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_next_sector:
        stz fat32_errno
        lda #0
        jsr next_sector
        bcs @l1
        rts
@l1:
        clc
        lda cur_context + context_file_offset + 0
        adc 512 + 0
        sta cur_context + context_file_offset + 0
        lda cur_context + context_file_offset + 1
        adc 512 + 1
        sta cur_context + context_file_offset + 1
        lda cur_context + context_file_offset + 2
        adc 512 + 2
        sta cur_context + context_file_offset + 2
        lda cur_context + context_file_offset + 3
        adc 512 + 3
        sta cur_context + context_file_offset + 3
        sec
        rts
;-----------------------------------------------------------------------------
; fat32_get_offset
;-----------------------------------------------------------------------------
fat32_get_offset:
        lda cur_context + context_file_offset + 0
        sta fat32_size + 0
        lda cur_context + context_file_offset + 1
        sta fat32_size + 1
        lda cur_context + context_file_offset + 2
        sta fat32_size + 2
        lda cur_context + context_file_offset + 3
        sta fat32_size + 3
        sec
        rts
;-----------------------------------------------------------------------------
; fat32_get_vollabel
;
; Get the "volume label", i.e. the name of the filesystem.
;
; Out: fat32_dirent::name  name
;
; * If a directory volume label exists, it will be returned.
; * Otherwise, the boot sector volume label will be returned.
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_get_vollabel:
        stz fat32_errno
; Check if context is free
        lda cur_context + context_flags
        bne @error
; Get directory volume label
        jsr open_rootdir
        bcc @error
        clc
        jsr read_dirent
        bcc @no_dir_vollabel
        sec
        rts
; Fall back to boot sector volume label
@no_dir_vollabel:
; Read first sector of partition
        lda cur_volume + fs_lba_partition + 0
        sta cur_context + context_lba + 0
        lda cur_volume + fs_lba_partition + 1
        sta cur_context + context_lba + 1
        lda cur_volume + fs_lba_partition + 2
        sta cur_context + context_lba + 2
        lda cur_volume + fs_lba_partition + 3
        sta cur_context + context_lba + 3
        jsr load_sector_buffer
        bcc @error
        lda #<(sector_buffer + $47)
        sta fat32_bufptr + 0
        lda #>(sector_buffer + $47)
        sta fat32_bufptr + 1
        jsr decode_volume_label
        sec
        rts
@error:
        clc
        rts
;-----------------------------------------------------------------------------
; fat32_set_vollabel
;
; Set the "volume label", i.e. the name of the filesystem.
;
; In:  fat32_ptr  name
;
; * The string can be up to 11 characters; extra characters will be ignored.
; * Allowed characters:
;   - Context: Windows and Mac encode it as CP437 on disk, Mac does not allow
;     non-ASCII characters, Windows does, but converts them to uppercase.
;   - This function allows all CP437-encodable characters, without a case
;     change.
;   - Non-encodable characters will cause an error.
; * The volume label will always be written into the boot sector. If a
;   directory volume label exists, it will be removed.
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_set_vollabel:
        stz fat32_errno
; Check if context is free
        lda cur_context + context_flags
        bne @error
; Get directory volume label
        jsr open_rootdir
        bcc @error
        clc
        jsr read_dirent
        bcc @no_dir_vollabel
        sec
        jsr delete_entry
        bcc @error
@no_dir_vollabel:
; Read first sector of partition
        lda cur_volume + fs_lba_partition + 0
        sta cur_context + context_lba + 0
        lda cur_volume + fs_lba_partition + 1
        sta cur_context + context_lba + 1
        lda cur_volume + fs_lba_partition + 2
        sta cur_context + context_lba + 2
        lda cur_volume + fs_lba_partition + 3
        sta cur_context + context_lba + 3
        jsr load_sector_buffer
        bcc @error
        ldy #0
@l1:
        lda (fat32_ptr), y
        beq @l2
        jsr filename_char_internal_to_cp437
        beq @fn_error
        sta sector_buffer + $47, y
        iny
        cpy #11
        bne @l1
; pad with spaces
@l2:
        cpy #11
        beq @l3
        lda #$20
        sta sector_buffer + $47, y
        iny
        bra @l2
@l3:
        jmp save_sector_buffer
@fn_error:
        lda #ERRNO_ILLEGAL_FILENAME
        jmp set_errno
@error:
        clc
        rts
;-----------------------------------------------------------------------------
; load_mbr_sector
;
; Read partition table (sector 0)
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
load_mbr_sector:
        stz cur_context + context_lba + 0
        stz cur_context + context_lba + 1
        stz cur_context + context_lba + 2
        stz cur_context + context_lba + 3
        jmp load_sector_buffer
;-----------------------------------------------------------------------------
; fat32_get_ptable_entry
;
; Returns a given partition table entry
;
; In:  a  index
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_get_ptable_entry:
        stz fat32_errno
        cmp #$4
        bcs @error
        asl
        asl
        asl
        asl
        pha
        jsr load_mbr_sector
        plx
        bcs @l1
@error:
        clc
        rts
@l1:
        phx
        ldy #0
@l2:
        lda sector_buffer + $1BE + 8, x
        sta fat32_dirent + dirent_start, y
        inx
        iny
        cpy #4
        bne @l2
        plx
; size
        phx
        ldy #0
@l3:
        lda sector_buffer + $1BE + 12, x
        sta fat32_dirent + dirent_size, y
        inx
        iny
        cpy #4
        bne @l3
        plx
; type
        lda sector_buffer + $1BE + 4, x
        sta fat32_dirent + dirent_attributes
        stz fat32_dirent + dirent_name
        cmp #$0b
        beq @read_name
        cmp #$0c
        bne @done
@read_name:
; Read first sector of partition
        lda fat32_dirent + dirent_start + 0
        sta cur_context + context_lba + 0
        lda fat32_dirent + dirent_start + 1
        sta cur_context + context_lba + 1
        lda fat32_dirent + dirent_start + 2
        sta cur_context + context_lba + 2
        lda fat32_dirent + dirent_start + 3
        sta cur_context + context_lba + 3
        jsr load_sector_buffer
        bcc @error
        lda #<(sector_buffer + $47)
        sta fat32_bufptr + 0
        lda #>(sector_buffer + $47)
        sta fat32_bufptr + 1
        jsr decode_volume_label
@done:
        sec
        rts
;-----------------------------------------------------------------------------
; fat32_get_size
;
; Out:  fat32_size: file size of context
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_get_size:
        stz fat32_errno
        lda cur_context + context_file_size + 0
        sta fat32_size + 0
        lda cur_context + context_file_size + 1
        sta fat32_size + 1
        lda cur_context + context_file_size + 2
        sta fat32_size + 2
        lda cur_context + context_file_size + 3
        sta fat32_size + 3
        sec
        rts
;-----------------------------------------------------------------------------
; fat32_get_lba
;
; Out:  fat32_size: current LBA of context (loaded sector)
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_get_lba:
        stz fat32_errno
        lda cur_context + context_lba + 0
        sta fat32_size + 0
        lda cur_context + context_lba + 1
        sta fat32_size + 1
        lda cur_context + context_lba + 2
        sta fat32_size + 2
        lda cur_context + context_lba + 3
        sta fat32_size + 3
        sec
        rts
;-----------------------------------------------------------------------------
; fat32_get_cluster
;
; Out:  fat32_size: current cluster of context (of loaded sector)
;       .A = sector index within cluster
;       .Y = cluster shift, where 2^(9+.Y) is the cluster size
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_get_cluster:
        stz fat32_errno
        lda cur_context + context_cluster + 0
        sta fat32_size + 0
        lda cur_context + context_cluster + 1
        sta fat32_size + 1
        lda cur_context + context_cluster + 2
        sta fat32_size + 2
        lda cur_context + context_cluster + 3
        sta fat32_size + 3
        lda cur_context + context_cluster_sector
        ldy cur_volume + fs_cluster_shift
        sec
        rts
;-----------------------------------------------------------------------------
; fat32_seek
;
; In:  fat32_size: offset
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_seek:
        stz fat32_errno
; Empty file: seek is a no-op
        lda cur_context + context_file_size + 0
        ora cur_context + context_file_size + 1
        ora cur_context + context_file_size + 2
        ora cur_context + context_file_size + 3
        bne @anon10
        sec
        rts
@anon10:
; Set file_offset = MIN(desired_offset, file_size)
        lda cur_context + context_file_size + 0
        sec
        sbc fat32_size + 0
        lda cur_context + context_file_size + 1
        sbc fat32_size + 1
        lda cur_context + context_file_size + 2
        sbc fat32_size + 2
        lda cur_context + context_file_size + 3
        sbc fat32_size + 3
        bcs @l0a
        lda cur_context + context_file_size + 0
        sta fat32_size + 0
        lda cur_context + context_file_size + 1
        sta fat32_size + 1
        lda cur_context + context_file_size + 2
        sta fat32_size + 2
        lda cur_context + context_file_size + 3
        sta fat32_size + 3
@l0a:
        lda fat32_size + 0
        sta cur_context + context_file_offset + 0
        lda fat32_size + 1
        sta cur_context + context_file_offset + 1
        lda fat32_size + 2
        sta cur_context + context_file_offset + 2
        lda fat32_size + 3
        sta cur_context + context_file_offset + 3
; If file_offset == file_size, set EOF flag
        ldx #0
        lda fat32_size + 0
        cmp cur_context + context_file_size + 0
        bne @l0c
        lda fat32_size + 1
        cmp cur_context + context_file_size + 1
        bne @l0c
        lda fat32_size + 2
        cmp cur_context + context_file_size + 2
        bne @l0c
        lda fat32_size + 3
        cmp cur_context + context_file_size + 3
        bne @l0c
        ldx #$ff
@l0c:
        stx cur_context + context_eof
; Special case: bufptr == 0 && eof?
; -> Make bufptr point to $0200 of last sector
;    instead of $0000 of next (non-existent) sector
        lda fat32_size + 0
        bne @a
        lda fat32_size + 1
        and #1
        bne @a
        bit cur_context + context_eof
        bpl @a
; Make bufptr point to end of sector_buffer
        lda #<sector_buffer+$200
        sta cur_context + context_bufptr + 0
        lda #>sector_buffer+$200
        sta cur_context + context_bufptr + 1
; Decrement sector
        lda fat32_size + 1
        sec
        sbc #2
        sta fat32_size + 1
        lda fat32_size + 2
        sbc #0
        sta fat32_size + 2
        lda fat32_size + 3
        sbc #0
        sta fat32_size + 3
        bra @b
@a:
        lda fat32_size + 0
        clc
        adc #<sector_buffer
        sta cur_context + context_bufptr + 0
        lda fat32_size + 1
        and #1
        adc #>sector_buffer
        sta cur_context + context_bufptr + 1
@b:
        lda fat32_size + 1
        sta fat32_size + 0
        lda fat32_size + 2
        sta fat32_size + 1
        lda fat32_size + 3
        sta fat32_size + 2
        stz fat32_size + 3
        lsr fat32_size + 2
        ror fat32_size + 1
        ror fat32_size + 0
; Extract sector within cluster
        lda cur_volume + fs_sectors_per_cluster
        dec
        and fat32_size + 0
        pha
; Calculate cluster index
        ldx cur_volume + fs_cluster_shift
        beq @l2
@l1:
        lsr fat32_size + 2
        ror fat32_size + 1
        ror fat32_size + 0
        dex
        bne @l1
; TODO: It would be a significant optimization to fast forward from
;       the current position, it is lower than the target position.
@l2:
        lda cur_context + context_start_cluster + 0
        sta cur_context + context_cluster + 0
        lda cur_context + context_start_cluster + 1
        sta cur_context + context_cluster + 1
        lda cur_context + context_start_cluster + 2
        sta cur_context + context_cluster + 2
        lda cur_context + context_start_cluster + 3
        sta cur_context + context_cluster + 3
@l2a:
        lda fat32_size + 0
        ora fat32_size + 1
        ora fat32_size + 2
        ora fat32_size + 3
        beq @l3
        jsr next_cluster
        bcc @error1
        lda fat32_size + 0
        bne @in148_3
        lda fat32_size + 1
        bne @in148_2
        lda fat32_size + 2
        bne @in148_1
        dec fat32_size + 3
@in148_1:
        dec fat32_size + 2
@in148_2:
        dec fat32_size + 1
@in148_3:
        dec fat32_size + 0
        bra @l2a
;
@l3:
        jsr calc_cluster_lba
        pla
        sta cur_context + context_cluster_sector
        clc
        adc cur_context + context_lba
        sta cur_context + context_lba
        bcc @l4
        inc cur_context + context_lba + 1
        bne @l4
        inc cur_context + context_lba + 2
        bne @l4
        inc cur_context + context_lba + 3
@l4:
        jsr load_sector_buffer
        bcc @error
; Set bufptr
        lda cur_context + context_bufptr + 0
        sta fat32_bufptr
        lda cur_context + context_bufptr + 1
        sta fat32_bufptr + 1
        sec
        rts
@error1:
        pla
@error:
        clc
        rts
;-----------------------------------------------------------------------------
; fat32_open_tree
;
; Resets the state for the tree walk
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_open_tree:
        stz fat32_errno
        lda cur_volume + fs_cwd_cluster + 0
        sta tree_cluster + 0
        lda cur_volume + fs_cwd_cluster + 1
        sta tree_cluster + 1
        lda cur_volume + fs_cwd_cluster + 2
        sta tree_cluster + 2
        lda cur_volume + fs_cwd_cluster + 3
        sta tree_cluster + 3
        lda #1
        sta tree_state
        sec
        rts
;-----------------------------------------------------------------------------
; fat32_walk_tree
;
; Finds the dirent for the walk up the tree from the cwd,
; or synthesizes the entry in the case of the root directory
;
; * c=0: failure; sets errno
;-----------------------------------------------------------------------------
fat32_walk_tree:
        stz fat32_errno
        lda tree_state
        bne @anon11
        jmp @error
@anon11:
; are we in the root dir?
        lda tree_cluster
        ora tree_cluster + 1
        ora tree_cluster + 2
        ora tree_cluster + 3
        bne @not_root
        lda #<@slash
        sta fat32_ptr
        lda #>@slash
        sta fat32_ptr+1
        jsr find_dirent
        bcs @anon12
        jmp @error
@anon12:
        stz tree_state
; implicit sec
        rts
@not_root:
        lda tree_cluster + 0
        sta cur_context + context_cluster + 0
        lda tree_cluster + 1
        sta cur_context + context_cluster + 1
        lda tree_cluster + 2
        sta cur_context + context_cluster + 2
        lda tree_cluster + 3
        sta cur_context + context_cluster + 3
        jsr open_cluster
        bcs @anon13
        jmp @error
@anon13:
        lda #<@dotdot
        sta fat32_ptr
        lda #>@dotdot
        sta fat32_ptr+1
@next1:
        jsr fat32_read_dirent
        bcc @error
        ldy #0
        jsr match_name
        bcc @next1
@found:
; advance the walk
        lda tree_cluster + 0
        sta tree_prev_cluster + 0
        lda tree_cluster + 1
        sta tree_prev_cluster + 1
        lda tree_cluster + 2
        sta tree_prev_cluster + 2
        lda tree_cluster + 3
        sta tree_prev_cluster + 3
        lda fat32_dirent + dirent_start + 0
        sta tree_cluster + 0
        lda fat32_dirent + dirent_start + 1
        sta tree_cluster + 1
        lda fat32_dirent + dirent_start + 2
        sta tree_cluster + 2
        lda fat32_dirent + dirent_start + 3
        sta tree_cluster + 3
; now open the parent dir so we can search it, but we're not changing the cwd itself
        lda tree_cluster + 0
        sta cur_context + context_cluster + 0
        lda tree_cluster + 1
        sta cur_context + context_cluster + 1
        lda tree_cluster + 2
        sta cur_context + context_cluster + 2
        lda tree_cluster + 3
        sta cur_context + context_cluster + 3
        jsr open_cluster
        bcc @error
@next2:
        jsr fat32_read_dirent
        bcc @error
        lda fat32_dirent + dirent_start + 0
        cmp tree_prev_cluster + 0
        bne @next2
        lda fat32_dirent + dirent_start + 1
        cmp tree_prev_cluster + 1
        bne @next2
        lda fat32_dirent + dirent_start + 2
        cmp tree_prev_cluster + 2
        bne @next2
        lda fat32_dirent + dirent_start + 3
        cmp tree_prev_cluster + 3
        bne @next2
; we found it
        sec
        rts
@error:
        clc
        rts
@slash:
        .byte "/",0
@dotdot:
        .byte "..",0
fat32_set_time:
        lda 2
        sta fat32_time_year
        lda 3
        sta fat32_time_month
        lda 4
        sta fat32_time_day
        lda 5
        sta fat32_time_hours
        lda 6
        sta fat32_time_minutes
        lda 7
        sta fat32_time_seconds
        rts
;;;; match.s
;----------------------------------------------------------------------
; CMDR-DOS Character Encoding, Name Matching
;----------------------------------------------------------------------
; (C)2020 Michael Steil, License: 2-clause BSD
;-----------------------------------------------------------------------------
; filename_char_ucs2_to_internal
;
; Convert UCS-2 character to internal 8 bit encoding (ISO-8859-15)
;
; In:   a  16 bit char high
;       x  16 bit char low
; Out:  a  8 bit char
;-----------------------------------------------------------------------------
filename_char_ucs2_to_internal:
        cmp #0
        beq @from_latin_1
; non ISO-8859-1 Unicode
        cmp #$20
        bne @not_20
        cpx #$ac
        bne @unsupported
        lda #$a4
        rts
@not_20:
        cmp #$01
        bne @unsupported
        cpx #$60
        bne @l1
        lda #$a6
        rts
@l1:
        cpx #$61
        bne @l2
        lda #$a8
        rts
@l2:
        cpx #$7d
        bne @l3
        lda #$b4
        rts
@l3:
        cpx #$7e
        bne @l4
        lda #$b8
        rts
@l4:
        cpx #$52
        bne @l5
        lda #$bc
        rts
@l5:
        cpx #$53
        bne @l6
        lda #$bd
        rts
@l6:
        cpx #$78
        bne @unsupported
        lda #$be
        rts
@from_latin_1:
        cpx #$a4
        beq @unsupported
        cpx #$a6
        beq @unsupported
        cpx #$a8
        beq @unsupported
        cpx #$b4
        beq @unsupported
        cpx #$b8
        beq @unsupported
        cpx #$bc
        beq @unsupported
        cpx #$bd
        beq @unsupported
        cpx #$be
        beq @unsupported
; codes where ISO-8859-1 == ISO-8859-15
        txa
        rts
@unsupported:
        lda #'?'
        rts
;-----------------------------------------------------------------------------
; filename_char_internal_to_ucs2
;
; Convert character in internal 8 bit encoding (ISO-8859-15) to UCS-2
;
; In:   a  8 bit char
; Out:  a  16 bit char low
;       x  16 bit char high
;-----------------------------------------------------------------------------
filename_char_internal_to_ucs2:
        cmp #$a4
        bne @l1
        lda #$ac
        ldx #$20
        rts
@l1:
        cmp #$a6
        bne @l2
        lda #$60
        ldx #$01
        rts
@l2:
        cmp #$a8
        bne @l3
        lda #$61
        ldx #$01
        rts
@l3:
        cmp #$b4
        bne @l4
        lda #$7d
        ldx #$01
        rts
@l4:
        cmp #$b8
        bne @l5
        lda #$7e
        ldx #$01
        rts
@l5:
        cmp #$bc
        bne @l6
        lda #$52
        ldx #$01
        rts
@l6:
        cmp #$bd
        bne @l7
        lda #$53
        ldx #$01
        rts
@l7:
        cmp #$be
        bne @l8
        lda #$78
        ldx #$01
        rts
@l8:
; ISO-8859-1 matches ISO-8859-15
        ldx #0
        rts
;-----------------------------------------------------------------------------
; filename_cp437_to_internal
;
; Convert CP437 character to internal 8 bit encoding (ISO-8859-15)
;
; In:   a  CP437 char
; Out:  a  8 bit char (0= no mapping exists)
;-----------------------------------------------------------------------------
filename_cp437_to_internal:
        cmp #$80
        bcs @l5
        cmp #$20
        bcs @l2
        cmp #$14
        bne @l1
        lda #$b6
        rts
@l1:
        cmp #$15
        bne @l3
        lda #$a7
        rts
@l2:
        cmp #$7f
        bne @l4
@l3:
        lda #0
@l4:
        rts
@l5:
        tax
        lda cp437_to_iso8859_15_tab - $80,x
        rts
;-----------------------------------------------------------------------------
; filename_char_internal_to_cp437
;
; Convert character in internal 8 bit encoding (ISO-8859-15) to CP437
;
; In:   a  8 bit char
; Out:  a  CP437 char (0= no mapping exists)
;-----------------------------------------------------------------------------
filename_char_internal_to_cp437:
        cmp #$20
        bcs @l1
        lda #0
        rts
@l1:
        cmp #$b6
        bne @l2
        lda #$14
        rts
@l2:
        cmp #$a7
        bne @l4
        lda #$15
@l3:
        rts
@l4:
        cmp #$7f
        bcc @l3
        ldx #$80
@l5:
        cmp cp437_to_iso8859_15_tab - $80,x
        beq @l6
        inx
        bne @l5
@l6:
        txa
        rts
cp437_to_iso8859_15_tab:
        .byte $C7,$FC,$E9,$E2,$E4,$E0,$E5,$E7,$EA,$EB,$E8,$EF,$EE,$EC,$C4,$C5
        .byte $C9,$E6,$C6,$F4,$F6,$F2,$FB,$F9,$FF,$D6,$DC,$A2,$A3,$A5,$00,$00
        .byte $E1,$ED,$F3,$FA,$F1,$D1,$AA,$BA,$BF,$00,$AC,$00,$00,$A1,$AB,$BB
        .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        .byte $00,$DF,$00,$00,$00,$00,$B5,$00,$00,$00,$00,$00,$00,$00,$00,$00
        .byte $00,$B1,$00,$00,$00,$00,$F7,$00,$B0,$00,$B7,$00,$00,$B2,$00,$A0
;-----------------------------------------------------------------------------
; match_name
;
; Check if name matches
;
; In:   fat32_ptr   name
;       y           name offset
; Out:  c           =1: matched
;-----------------------------------------------------------------------------
match_name:
        ldx #0
@l1:
        lda (fat32_ptr), y
        beq @match
        cmp #'/'
        beq @match
        cmp #'?'
        beq @char_match
        cmp #'*'
        beq @asterisk
        jsr to_lower
        sta char_tmp
        lda fat32_dirent + dirent_name, x
        jsr to_lower
        cmp char_tmp
        beq @char_match
        bne @no
@char_match:
        inx
        iny
        bra @l1
; '*' found: consume excess characters in input until '/' or end
@asterisk:
        iny
        lda (fat32_ptr), y
        beq @yes
        cmp #'/'
        bne @asterisk
        bra @yes
@match:
        lda fat32_dirent + dirent_name, x
        bne @no
@yes:
        sec
        rts
@no:
        clc
        rts
;---------------------------------------------------------------
; match_type
;
; In:   a   type
; Out:  c   =1: matched
;---------------------------------------------------------------
match_type:
        bit skip_mask
        beq @yes
        clc
        rts
@yes:
        sec
        rts
;
; This is the CP437 -> Unicode mapping
;
; 0,263A,263B,2665,2666,2663,2660,2022,25D8,25CB,25D9,2642,2640,266A,266B,263C,25BA
; 25C4,2195,203C,B6,A7,25AC,21A8,2191,2193,2192,2190,221F,2194,25B2,25BC,20,21,22,23
; 24,25,26,27,28,29,2A,2B,2C,2D,2E,2F,30,31,32,33,34,35,36,37,38,39,3A,3B,3C,3D,3E,3F
; 40,41,42,43,44,45,46,47,48,49,4A,4B,4C,4D,4E,4F,50,51,52,53,54,55,56,57,58,59,5A,5B
; 5C,5D,5E,5F,60,61,62,63,64,65,66,67,68,69,6A,6B,6C,6D,6E,6F,70,71,72,73,74,75,76,77
; 78,79,7A,7B,7C,7D,7E,2302,C7,FC,E9,E2,E4,E0,E5,E7,EA,EB,E8,EF,EE,EC,C4,C5,C9,E6,C6
; F4,F6,F2,FB,F9,FF,D6,DC,A2,A3,A5,20A7,192,E1,ED,F3,FA,F1,D1,AA,BA,BF,2310,AC,BD,BC
; A1,AB,BB,2591,2592,2593,2502,2524,2561,2562,2556,2555,2563,2551,2557,255D,255C,255B
; 2510,2514,2534,252C,251C,2500,253C,255E,255F,255A,2554,2569,2566,2560,2550,256C
; 2567,2568,2564,2565,2559,2558,2552,2553,256B,256A,2518,250C,2588,2584,258C,2590
; 2580,3B1,DF,393,3C0,3A3,3C3,B5,3C4,3A6,398,3A9,3B4,221E,3C6,3B5,2229,2261,B1,2265
; 2264,2320,2321,F7,2248,B0,2219,B7,221A,207F,B2,25A0,A0
;;;; sdcard.s
;-----------------------------------------------------------------------------
; sdcard.s
; Copyright (C) 2020 Frank van den Hoef
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; wait ready
;
; clobbers: A,X,Y
;-----------------------------------------------------------------------------
wait_ready:
        lda #2
        sta timeout_cnt
@l1:
        ldx #0
@l2:
        ldy #0
@l3:
        jsr spi_read
        cmp #$FF
        beq @done
        dey
        bne @l3
        dex
        bne @l2
        dec timeout_cnt
        bne @l1
; Total timeout: ~508 ms @ 8MHz
; Timeout error
        clc
        rts
@done:
        sec
        rts
;-----------------------------------------------------------------------------
; deselect card
;
; clobbers: A
;-----------------------------------------------------------------------------
deselect:
        lda SPI_CTRL
        and #254
        sta SPI_CTRL
        jmp spi_read
;-----------------------------------------------------------------------------
; select card
;
; clobbers: A,X,Y
;-----------------------------------------------------------------------------
select:
        lda SPI_CTRL
        ora #SPI_CTRL_SELECT_SDCARD
        sta SPI_CTRL
        jsr spi_read
        jsr wait_ready
        bcc @error
        rts
@error:
        jsr deselect
        clc
        rts
;-----------------------------------------------------------------------------
; spi_read
;
; result in A
;-----------------------------------------------------------------------------
spi_read:
        lda #$FF
        sta SPI_DATA
@l1:
        bit SPI_CTRL
        bmi @l1
        lda SPI_DATA
        rts
; >= 22 cycles
;-----------------------------------------------------------------------------
; spi_write
;
; byte to write in A
;-----------------------------------------------------------------------------
spi_write:
        sta SPI_DATA
@l1:
        bit SPI_CTRL
        bmi @l1
        rts
;-----------------------------------------------------------------------------
; send_cmd - Send cmdbuf
;
; first byte of result in A, clobbers: Y
;-----------------------------------------------------------------------------
send_cmd:
; Make sure card is deselected
        jsr deselect
; Select card
        jsr select
        bcc @error
; Send the 6 cmdbuf bytes
        lda cmd_idx
        jsr spi_write
        lda cmd_arg + 3
        jsr spi_write
        lda cmd_arg + 2
        jsr spi_write
        lda cmd_arg + 1
        jsr spi_write
        lda cmd_arg + 0
        jsr spi_write
        lda cmd_crc
        jsr spi_write
; Wait for response
        ldy #11
@l1:
        dey
        beq @error
        jsr spi_read
        bit #$80
        bne @l1
; Success
        sec
        rts
@error:
        clc
        rts
;-----------------------------------------------------------------------------
; send_cmd_inline - send command with specified argument
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; sdcard_init
; result: C=0 -> error, C=1 -> success
;-----------------------------------------------------------------------------
sdcard_init:
; Deselect card and set slow speed (< 400kHz)
        lda #SPI_CTRL_SLOWCLK
        sta SPI_CTRL
; Generate at least 74 SPI clock cycles with device deselected
        ldx #10
@l1:
        jsr spi_read
        dex
        bne @l1
; Enter idle state
        lda #64
        sta cmd_idx
        stz cmd_arg + 3
        stz cmd_arg + 2
        stz cmd_arg + 1
        stz cmd_arg + 0
        lda #$95
        sta cmd_crc
        jsr send_cmd
        bcs @l2
        jmp @error
@l2:
        cmp #1
        beq @l3
        jmp @error
@l3:
; SDv2? (SDHC/SDXC)
        lda #72
        sta cmd_idx
        stz cmd_arg + 3
        stz cmd_arg + 2
        lda #1
        sta cmd_arg + 1
        lda #170
        sta cmd_arg + 0
        lda #$87
        sta cmd_crc
        jsr send_cmd
        bcs @l4
        jmp @error
@l4:
        cmp #1
        beq @l5
        jmp @error
@l5:
@sdv2:
        jsr spi_read
        jsr spi_read
        jsr spi_read
        jsr spi_read
; Wait for card to leave idle state
@l6:
        lda #119
        sta cmd_idx
        stz cmd_arg + 3
        stz cmd_arg + 2
        stz cmd_arg + 1
        stz cmd_arg + 0
        lda #1
        sta cmd_crc
        jsr send_cmd
        bcs @l7
        bra @error
@l7:
        lda #105
        sta cmd_idx
        lda #64
        sta cmd_arg + 3
        stz cmd_arg + 2
        stz cmd_arg + 1
        stz cmd_arg + 0
        lda #1
        sta cmd_crc
        jsr send_cmd
        bcs @l8
        bra @error
@l8:
        cmp #0
        bne @l6
; Check CCS bit in OCR register
        lda #122
        sta cmd_idx
        stz cmd_arg + 3
        stz cmd_arg + 2
        stz cmd_arg + 1
        stz cmd_arg + 0
        lda #1
        sta cmd_crc
        jsr send_cmd
        cmp #0
        jsr spi_read
        and #$40
        beq @error
        jsr spi_read
        jsr spi_read
        jsr spi_read
; Select full speed
        jsr deselect
        lda #0
        sta SPI_CTRL
; Success
        sec
        rts
@error:
        jsr deselect
; Error
        clc
        rts
;-----------------------------------------------------------------------------
; sdcard_read_sector
; Set sector_lba prior to calling this function.
; result: C=0 -> error, C=1 -> success
;-----------------------------------------------------------------------------
sdcard_read_sector:
; Send READ_SINGLE_BLOCK command
        lda #81
        sta cmd_idx
        lda #1
        sta cmd_crc
        jsr send_cmd
; Wait for start of data packet
        ldx #0
@l1:
        ldy #0
@l2:
        jsr spi_read
        cmp #$FE
        beq @start
        dey
        bne @l2
        dex
        bne @l1
; Timeout error
        jsr deselect
        clc
        rts
@start:
        bit sd_fast
        bvs @fast
@slow:
; Read 512 bytes of sector data
        ldx #$FF
        ldy #0
@l3:
        stx SPI_DATA
@l4:
        bit SPI_CTRL
        bmi @l4
        lda SPI_DATA
        sta sector_buffer + 0, y
        iny
        bne @l3
; Y already 0 at this point
@l5:
        stx SPI_DATA
@l6:
        bit SPI_CTRL
        bmi @l6
        lda SPI_DATA
        sta sector_buffer + 256, y
        iny
        bne @l5
; Read CRC bytes
        jsr spi_read
        jsr spi_read
        jmp @after
@fast:
; Enable auto-tx mode
        lda SPI_CTRL
        ora #SPI_CTRL_AUTOTX
        sta SPI_CTRL
; Start first read transfer
        lda SPI_DATA
        ldy #0
; Efficiently read first 256 bytes (hide SPI transfer time)
        ldy #0
@l3f:
        lda SPI_DATA
        sta sector_buffer + 0, y
        lda SPI_DATA
        sta sector_buffer + 1, y
        lda SPI_DATA
        sta sector_buffer + 2, y
        lda SPI_DATA
        sta sector_buffer + 3, y
        lda SPI_DATA
        sta sector_buffer + 4, y
        lda SPI_DATA
        sta sector_buffer + 5, y
        lda SPI_DATA
        sta sector_buffer + 6, y
        lda SPI_DATA
        sta sector_buffer + 7, y
        tya
        clc
        adc #8
        tay
        bne @l3f
; Efficiently read second 256 bytes (hide SPI transfer time)
@l4f:
        lda SPI_DATA
        sta sector_buffer + 256 + 0, y
        lda SPI_DATA
        sta sector_buffer + 256 + 1, y
        lda SPI_DATA
        sta sector_buffer + 256 + 2, y
        lda SPI_DATA
        sta sector_buffer + 256 + 3, y
        lda SPI_DATA
        sta sector_buffer + 256 + 4, y
        lda SPI_DATA
        sta sector_buffer + 256 + 5, y
        lda SPI_DATA
        sta sector_buffer + 256 + 6, y
        lda SPI_DATA
        sta sector_buffer + 256 + 7, y
        tya
        clc
        adc #8
        tay
        bne @l4f
; Disable auto-tx mode
        lda SPI_CTRL
        and #251
        sta SPI_CTRL
; Next read is now already done (first CRC byte), read second CRC byte
        jsr spi_read
@after:
; Success
        jsr deselect
        sec
        rts
;-----------------------------------------------------------------------------
; sdcard_write_sector
; Set sector_lba prior to calling this function.
; result: C=0 -> error, C=1 -> success
;-----------------------------------------------------------------------------
sdcard_write_sector:
; Send WRITE_BLOCK command
        lda #88
        sta cmd_idx
        lda #1
        sta cmd_crc
        jsr send_cmd
        cmp #00
        bne @error
; Wait for card to be ready
        jsr wait_ready
        bcc @error
; Send start of data token
        lda #$FE
        jsr spi_write
        bit sd_fast
        bpl @slow
; Send 512 bytes of sector data
; NOTE: Direct access of SPI registers to speed up.
;       Make sure 9 CPU clock cycles take longer than 640 ns (eg. CPU max 14MHz)
        ldy #0
@l1f:
        lda sector_buffer, y
        sta SPI_DATA
        iny
        bne @l1f
; Y already 0 at this point
@l2f:
        lda sector_buffer + 256, y
        sta SPI_DATA
        iny
        bne @l2f
        bra @after
@slow:
; Send 512 bytes of sector data
        ldy #0
@l1:
        lda sector_buffer, y
        sta SPI_DATA
@in160_1:
        bit SPI_CTRL
        bmi @in160_1
        iny
        bne @l1
; Y already 0 at this point
@l2:
        lda sector_buffer + 256, y
        sta SPI_DATA
@in161_1:
        bit SPI_CTRL
        bmi @in161_1
        iny
        bne @l2
@after:
; Dummy CRC
        lda #0
        jsr spi_write
        jsr spi_write
; Success
        jsr deselect
        sec
        rts
@error:
        jsr deselect
        clc
        rts
;-----------------------------------------------------------------------------
; sdcard_check_alive
;
; Check whether the current SD card is still present, or whether it has been
; removed or replaced with a different card.
;
; Out:  c  =1: SD card is alive
;          =0: SD card has been removed, or replaced with a different card
;
; The SEND_STATUS command (CMD13) sends 16 error bits:
;  byte 0: 7  always 0
;          6  parameter error
;          5  address error
;          4  erase sequence error
;          3  com crc error
;          2  illegal command
;          1  erase reset
;          0  in idle state
;  byte 1: 7  out of range | csd overwrite
;          6  erase param
;          5  wp violation
;          4  card ecc failed
;          3  CC error
;          2  error
;          1  wp erase skip | lock/unlock cmd failed
;          0  Card is locked
; Under normal circumstances, all 16 bits should be zero.
; This command is not legal before the SD card has been initialized.
; Tests on several cards have shown that this gets respected in practice;
; the test cards all returned $1F, $FF if sent before CMD0.
; So we use CMD13 to detect whether we are still talking to the same SD
; card, or a new card has been attached.
;-----------------------------------------------------------------------------
sdcard_check_alive:
; save sector
        ldx #0
@l1:
        lda sector_lba, x
        pha
        inx
        cpx #4
        bne @l1
        lda #77
        sta cmd_idx
        stz cmd_arg + 3
        stz cmd_arg + 2
        stz cmd_arg + 1
        stz cmd_arg + 0
        lda #1
        sta cmd_crc
        jsr send_cmd
        bcc @no
        tax
        bne @no
        jsr spi_read
        tax
        bne @no
        sec
        bra @yes
@no:
        clc
@yes:
; (this code preserves the C flag!)
        ldx #3
@l2:
        pla
        sta sector_lba, x
        dex
        bpl @l2
        php
        jsr deselect
        plp
        rts
;-----------------------------------------------------------------------------
; sdcard_set_fast_mode
;
; .A = 0: fast mode off
; .A = 1: fast reads
; .A = 2: fast writes
; .A = 3: fast reads and writes
;-----------------------------------------------------------------------------
sdcard_set_fast_mode:
        pha
        lda #$c0
        trb sd_fast
        pla
        and #3
        lsr
        ror
        ror
        tsb sd_fast
        sec
        rts
;;;; text_input.s
;-----------------------------------------------------------------------------
; text_input.s
; Copyright (C) 2020 Frank van den Hoef
;-----------------------------------------------------------------------------
;-----------------------------------------------------------------------------
; to_lower
;-----------------------------------------------------------------------------
to_lower:
; Lower case character?
        cmp #'A'
        bcc @done
        cmp #91
        bcs @done
; Make lowercase
        ora #$20
@done:
        rts
fat32_size:
        .byte 0,0,0,0
fat32_errno:
        .byte 0
fat32_readonly:
        .byte 0
skip_mask:
        .byte 0
fat32_dirent:
        .res 271
kept:
        .res 31
_fat32_bss_start:
fat32_time_year:
        .byte 0
fat32_time_month:
        .byte 0
fat32_time_day:
        .byte 0
fat32_time_hours:
        .byte 0
fat32_time_minutes:
        .byte 0
fat32_time_seconds:
        .byte 0
; Temp
bytecnt:
        .word 0
tmp_buf:
        .res 4
next_sector_arg:
        .byte 0
tmp_bufptr:
        .word 0
tmp_sector_lba:
        .byte 0,0,0,0
name_offset:
        .byte 0
tmp_dir_cluster:
        .byte 0,0,0,0
tmp_attrib:
        .byte 0
tmp_dirent_flag:
        .byte 0
shortname_buf:
        .res 11
tmp_timestamp:
        .byte 0
tmp_filetype:
        .byte 0
; Temp - LFN
lfn_index:
        .byte 0
lfn_count:
        .byte 0
lfn_checksum:
        .byte 0
lfn_char_count:
        .byte 0
lfn_name_index:
        .byte 0
tmp_sfn_case:
        .byte 0
free_entry_count:
        .byte 0
marked_entry_lba:
        .res 4
marked_entry_cluster:
        .res 4
marked_entry_cluster_sector:
        .res 1
marked_entry_offset:
        .res 2
tmp_entry:
        .res 21
lfn_buf:
        .res 640
; State maintained for iterating over the tree starting from the cwd
tree_cluster:
        .byte 0,0,0,0
tree_prev_cluster:
        .byte 0,0,0,0
tree_state:
        .byte 0
; Contexts
context_idx:
        .byte 0
cur_context:
        .res 31
contexts_inuse:
        .res 8
volume_for_context:
        .res 8
; Volumes
volume_idx:
        .byte 0
cur_volume:
        .res 43
contexts:
        .res 256
volumes:
        .res 256
_fat32_bss_end:
char_tmp:
        .byte 0
cmd_idx = sdcard_param
cmd_arg = sdcard_param + 1
cmd_crc = sdcard_param + 5
sector_buffer:
        .res 512
sector_buffer_end:
sdcard_param:
        .res 1
sector_lba:
        .res 4
        .res 1
sd_fast:
        .res 1
timeout_cnt:
        .byte 0
