/* THE LONGEST COMBO: a scene for Tony Hawk's Pro Skater (SLUS-00860), played by the game's own code.
   One ollie. The combo text goes on. See ../notes/showoff.md. */
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned int u32; typedef int s32; typedef short s16;
#define M32(a) (*(volatile u32*)(a))
#define M16(a) (*(volatile u16*)(a))
#define M8(a)  (*(volatile u8*)(a))
#define F32(p,o) (*(volatile s32*)((char*)(p)+(o)))

extern int  Rnd(int);
extern void Flash_Fade(int,int), Mess_SetScale(int), Pad_ClearAllOne(int), SFX_ModifyVol(u32,int,int), Game_Logic(void);
extern int  Mess_TextWidth(const char*), SFX_PlayX(u32,int,int);
extern void Panel_Trick(void*,const char*,int,int), Panel_TakeOff(void*,int), Bruce_Bail(void*,int), Front_SwitchOnEndLevelMenu(void);
extern void LoadingScreen_SetCurrentLevel(int,int,int), Init_Restart(int,int), Front_CheckSoftReset(void), kickIt(int,int);
extern void flush_cache(void);

/* game variables */
#define STATUS     M32(0x800d13e8)
#define GROLL      M32(0x800d13d8)
#define GSKATER    ((char*)M32(0x800d17c8))
#define ENDCODE    M32(0x800d16e0)
#define GGAME      M32(0x800d16a4)
#define GTAPE      0x800a5b14
#define PAD        0x800c0a48           /* SControl Pad[2] */
#define LOADED     M32(0x800d1cec)      /* the loading screen only waits for X now */
#define CROWD      0x800a42b8           /* {Voice, VolL, VolR, TargetL, TargetR} */
#define DBUF       M32(0x800d1a48)      /* pDoubleBuffer */
#define PPOLY      M32(0x800d1a54)
#define PPOLYEND   M32(0x800d177c)
#define MUSIC      M32(0x800d13d0)      /* XALEVEL */
/* RailList. The stale tape in GTape[1] overwrote the links and a heap header of two CRail objects, and the first object
   of SuspendedList. Deleting the rails crashes, so both lists are dropped; Init_Restart rebuilds the heap anyway. */
#define RAILS      M32(0x800d1b94)
#define SUSPENDED  M32(0x800d19b4)
#define SFXLEVEL   M32(0x800d13cc)
#define SFX_TABLE  0x800b8a9c           /* {voice, volume} */
#define SCHOOL     (0x800a5398+0x78)    /* Levels[1] */
#define DICK       10
/* CBruce */
#define PHYS       0x734
#define PANEL      0x924
#define P_STATE    (PANEL+0x14c)
#define P_TIMER    (PANEL+0x150)
#define P_TQ       (PANEL+0x1f8)
#define P_N        (PANEL+0x388)
#define P_NAME(i)  (PANEL+0x38c+100*(i))

enum { SND_LAND=5, SND_GAP=161, SND_CROWDAPPLAUSE=46, SND_CROWDOW=47, SND_CROWDCHEER=48, SND_CROWDAMAZED=49 };

/* ---------- patches of game code, all undone before the credits ---------- */
#define NPATCH 12
static struct { u32 addr, old; } patches[NPATCH];
static int npatches;
static void patch(u32 a,u32 v){ patches[npatches].addr=a; patches[npatches++].old=M32(a); M32(a)=v; }
static void unpatch_all(void){ while(npatches){ npatches--; M32(patches[npatches].addr)=patches[npatches].old; } flush_cache(); }
#define JAL(f) (0x0c000000|((u32)(f)>>2&0x3ffffff))
#define J(f)   (0x08000000|((u32)(f)>>2&0x3ffffff))

/* ---------- the script ---------- */
/* Ticks are game logic steps, 30 a second. */
static const struct { s16 wait; s16 climb; s32 points; const char *name; } life[]={
  {  0,   0,    100,"OLLIE"},
  { 56,   1,     10,"STANDING"},
  { 54,   3,    150,"GOING HOME"},
  { 50,   7,    300,"JOB INTERVIEW"},
  { 62,  17,    500,"DESK JOB"},
  { 58,  37,   1000,"SMALL MORTGAGE"},
  { 54,  73,   1500,"NOLLIE PROMOTION"},
  { 50, 137,   2500,"180 CAREER CHANGE"},
  { 47, 241,   4000,"SWITCH DESK JOB"},
  { 44, 373,   6000,"BAD KNEE"},
  { 42, 551,   9000,"BOAT"},
  { 54, 733,  12000,"BOAT REPAIRS"},
  { 54, 977,  16000,"SELLING BOAT"},
  { 54,1213,  20000,"FAKIE KNEE"},
  { 52,1511,  25000,"GOLD WATCH"},
};
#define NLIFE ((int)(sizeof life/sizeof life[0]))
enum { ORBIT=520, TURN=2048 };
enum { T_CROUCH=14, T_JUMP=24, T_BRAKE=26, FREEZE=50, SAVOUR=74, LYING=100, STATS=200, FADE=32 };

static int tick, step, since, climb, state, waited;
static s32 phase, speed, orbit;

/* Replaces CPanelData::TrickMessageRefresh: same text and same three lines of 480 pixels, but when they are full
   the oldest line goes, instead of the game's "^...^". */
static char *append(char *d,const char *s){ while((*d=*s)){ d++; s++; } return d; }
static void copy_line(char *d,const char *s){ append(d,s); }
void refresh(char *panel)
{
    char *line=panel+0x38c, tmp[128]; int cur=0,i,n=F32(panel,0x388);
    line[0]=line[100]=line[200]=0;
    if(!n) return;
    append(line,*(const char**)(panel+0x1f8));
    Mess_SetScale(188);
    for(i=1;i<n;i++){
        const char *nm=*(const char**)(panel+0x1f8+20*i);
        append(append(append(tmp,line+100*cur)," + "),nm);
        if(Mess_TextWidth(tmp)>400){
            if(cur==2){ copy_line(line,line+100); copy_line(line+100,line+200); } else cur++;
            append(append(line+100*cur,"+ "),nm);
        } else copy_line(line+100*cur,tmp);
    }
}

/* A see-through quad behind the panel and in front of the world. Subtracts r,g,b: that is evening and night. */
static void tint(int r,int g,int b)
{
    u32 *p=(u32*)PPOLY, *ot=(u32*)(DBUF+0x8c+4*2);
    if(!(r|g|b) || PPOLY+32>PPOLYEND) return;
    PPOLY+=32;
    p[1]=0x2a000000|b<<16|g<<8|r; p[2]=0; p[3]=512; p[4]=240<<16; p[5]=240<<16|512;
    p[0]=0x05000000|(*ot&0xffffff); *ot=(*ot&0xff000000)|((u32)p&0xffffff);
    p[7]=0xe1000640; p[6]=0x01000000|(*ot&0xffffff); *ot=(*ot&0xff000000)|((u32)(p+6)&0xffffff);
}
static void sky(void)
{
    /* phase: 0..2047 day, ..2559 dusk, ..3583 night, ..4095 dawn */
    int p=phase&4095, k;
    if(p<2048) k=0; else if(p<2560) k=(p-2048)/2; else if(p<3584) k=256; else k=(4095-p)/2;
    if(!k) return;
    /* the blue goes first, then the green (orange light), then the red */
    tint(k<128? k*k*72>>16 : 18+((k-128)*36>>7), k<128? k*42>>7 : 42, k<128? k*56>>7 : 56-((k-128)*36>>7));
}

static void crowd(int vol){ int i; for(i=1;i<5;i++) F32(CROWD,4*i)=vol; if(F32(CROWD,0)) SFX_ModifyVol(F32(CROWD,0),vol,vol); }

/* Called by the main loop in place of the first Game_Logic of a frame: the pad is ours. */
static void press(int button){ M8(PAD+button)=1; }
void logic(void)
{
    Pad_ClearAllOne(0);
    if(!STATUS){
        if(state==0 && tick>=T_CROUCH && tick<T_JUMP) press(0x30);      /* X: ollie */
        if(state>=1 && state<4 && tick>=T_BRAKE) press(0xb0);           /* down: stop, and stay */
    }
    Game_Logic();
}

/* A smaller pop than the game's: a long text would vanish first, and then be wider than the screen. */
static void pop(char *s){ F32(s,P_STATE)=2; F32(s,P_TIMER)=2; }

static void next_trick(char *s)
{
    Panel_Trick(s,life[step].name,life[step].points,0);
    if(step) pop(s);
    climb=life[step].climb; since=0; step++;
}

/* Called once per logic step (the game's empty Panel_Update). */
void update(void)
{
    char *s=GSKATER; int n;
    if(!s || ENDCODE) return;
    tick++; since++;
    switch(state){
    case 0:                                             /* a normal run, and one ollie */
        if(F32(s,PHYS)==1 && tick>T_JUMP-2){ next_trick(s); state=1; }
        break;
    case 1:                                             /* his life */
        if(step<NLIFE){
            if(since>=life[step].wait){
                next_trick(s);
                SFX_PlayX(SND_GAP,0x1800,0);
                if(step==4) speed=26;
                if(step>=7) SFX_PlayX(step&1?SND_CROWDAPPLAUSE:SND_CROWDCHEER,(step-5)*1000,0);
                if(step>=5) speed+=speed/6+3;
            }
        } else if(since>=26){ state=2; since=0; climb=0; }
        if(step>=6) crowd((step-5)*1100);
        phase+=speed;
        break;
    case 2:                                             /* everything stops, in the evening */
        if((phase&4095)<2260 || (phase&4095)>2420){ phase+=60; since=0; }
        crowd(0); MUSIC=MUSIC>2500?MUSIC-2500:0;
        if(since==FREEZE){
            Panel_Trick(s,"RETIREMENT",50000,0); pop(s);
            SFX_PlayX(SND_GAP,0x2000,0);
            SFX_PlayX(SND_CROWDCHEER,0x4000,0); SFX_PlayX(SND_CROWDAPPLAUSE,0x2800,0); SFX_PlayX(SND_CROWDAMAZED,0x2000,0);
            state=3; since=0;
        }
        break;
    case 3:                                             /* he is happy. He falls over */
        if(since==SAVOUR){
            Bruce_Bail(s,1);                            /* the game adds the crowd's 'oww' itself */
            state=4; since=0;
        }
        break;
    case 4:
        if(M16(s+0x146)==55 && M16(s+0x144)>=7) F32(s,0x150)=0;    /* he stays down */
        if(since==LYING){ Front_SwitchOnEndLevelMenu(); state=5; since=0; }
        break;
    case 5:                                             /* the real Statistics screen */
        if(since==STATS){ Flash_Fade(FADE,1); GROLL=1; STATUS=8; state=6; }
        break;
    }
    if(!tick || tick==1) M32(0x800d38c8+0x58)=1;       /* no trick tip at the start */
    if(step>=4 && state<5){                             /* the camera walks round him, to his face */
        if(orbit<ORBIT) orbit++;
        n=orbit*4096/ORBIT; n=(n*n>>12)*(3*4096-2*n)>>12;
        F32(F32(s,0x1d8),0x5f0)=n*TURN>>12;
    }
    if(state<4 && (n=F32(s,P_N))>0){
        if(F32(s,P_STATE)==3) F32(s,P_TIMER)=0;         /* the text would go after a second */
        if(climb) F32(s,P_TQ+20*(n-1)+4)+=climb;
    }
}

/* In the frame's drawing: Flash_Display's caller. */
void display(void){ sky(); ((void(*)(void))0x80017d70)(); }

/* The loading screen waits for X. */
void loading(void)
{
    ((void(*)(void))0x8005c68c)();
    if(!LOADED) waited=0; else if(++waited==60) M8(PAD+0x31)=1;
}

/* Instead of Init_Restart(0,16) after the run that the exploit ended: one more run. */
void after_run(int a,int b)
{
    u32 vab=M32(SCHOOL+8), music=MUSIC, sfx=SFXLEVEL, loud=M32(SCHOOL+0x4c); u8 deck=M8(0x800a6844+0x826);
    unpatch_all();
    M32(SCHOOL+8)=M32(0x800a5398+3*0x78+8);             /* Chicago's sounds: the crowd */
    M32(SCHOOL+0x4c)=1;
    M8(0x800a6844+0x826)=0;                             /* his first board */
    GGAME=1; SFXLEVEL=sfx*13/16;                        /* bail and crowd together would clip */
    patch(0x8005d974,JAL(loading));
    patch(0x80026ad4,JAL(logic));
    patch(0x80025368,JAL(display));
    patch(0x8006c4e8,J(update));
    patch(0x8006e5ac,J(refresh));
    patch(0x8006e20c,0x03e00008); patch(0x8006e210,0); /* Panel_Land does nothing: the combo never ends */
    patch(SFX_TABLE+8*71,M32(SFX_TABLE)); patch(SFX_TABLE+8*71+4,M32(SFX_TABLE+4)); /* the roof's rolling sound is in the School's bank */
    flush_cache();
    tick=step=since=climb=state=waited=0; phase=speed=orbit=0;
    LoadingScreen_SetCurrentLevel(1,0,DICK);
    kickIt(1,DICK);
    unpatch_all();
    M32(SCHOOL+8)=vab; M32(SCHOOL+0x4c)=loud; MUSIC=music; SFXLEVEL=sfx; M8(0x800a6844+0x826)=deck;
    Init_Restart(a,b);
}

/* Instead of Init_KillAll at the end of the level that the exploit ended: forget all objects, touch none. */
static const u16 lists[]={ 0x1998,0x19a4,0x19b0,0x19b4,0x1618,0x1fe4,0x2044,    /* bodies: baddies, mechs, platforms, suspended, powerups, backgrounds, cameras */
    0x1b70,0x1b94,0x15ec,                                                       /* trick objects, rails, messages */
    0x1868,0x1988,0x19a0,0x1fe8,0x2040 };                                       /* counts the destructors lower: bits, baddies, mechs, backgrounds, cameras */
void forget_all(void)
{
    u32 i;
    for(i=0;i<sizeof lists/2;i++) M32(0x800d0000+lists[i])=0;
    for(i=0x800d18cc;i<=0x800d18fc;i+=4) M32(i)=0;      /* the 13 lists of Bit_DeleteAll */
}

/* On the tape screen. The loader left one word of Front_SaveGameState changed. */
void takeover(void)
{
    int i;
    for(i=0;i<5;i++) M32(GTAPE+4*i)=0;
    M32(0x8001cc00)=0xafbf0024;
    RAILS=SUSPENDED=0;                                            /* see RAILS */
    npatches=0;
    patch(0x8005c380,JAL(after_run));
    patch(0x80071c58,JAL(forget_all));
    flush_cache();
    Flash_Fade(16,1);
    STATUS=8;                                           /* fade out and leave the level, as from the menu */
}
