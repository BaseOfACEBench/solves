/* Addresses in SLUS-00860, all checked in the disassembly of the disc's executable. */
Rnd                      = 0x8004794c;
Flash_Fade               = 0x8001f3b8;
Mess_SetScale            = 0x8001d25c;
Mess_TextWidth           = 0x8001da44;
Pad_ClearAllOne          = 0x80070960;
SFX_PlayX                = 0x8004b250;
SFX_ModifyVol            = 0x8004b7cc;
Game_Logic               = 0x80024868;
Panel_Trick              = 0x8006e19c;
Panel_TakeOff            = 0x8006e168;
Bruce_Bail               = 0x8002fe9c;
Front_SwitchOnEndLevelMenu = 0x8001a2bc;
LoadingScreen_SetCurrentLevel = 0x8005d35c;
Init_Restart             = 0x80071e88;
Front_CheckSoftReset     = 0x8005c68c;
kickIt                   = 0x8006b434;
SECTIONS {
  . = LOAD_ADDR;
  .text : { *(.text.entry) *(.text*) *(.rodata*) *(.data*) *(.sdata*) }
  .bss : { *(.sbss*) *(.bss*) *(COMMON) }
  _end = .;
  /DISCARD/ : { *(.reginfo) *(.MIPS.abiflags) *(.pdr) *(.comment) *(.gnu.attributes) *(.note*) *(.eh_frame*) }
}
