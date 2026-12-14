#define _POSIX_C_SOURCE 200809L
#include <SDL2/SDL.h>
#include <mpg123.h>
#include <math.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <unistd.h>
static volatile sig_atomic_t quit,pauseplay;
static void sig(int s){if(s==SIGUSR1)pauseplay=1;else if(s==SIGUSR2)pauseplay=0;else quit=1;}
static void meter(const int16_t *p,int frames,int channels,long rate,double gain){
 FILE *f=fopen(".deepos/spectrum.tmp","w");if(!f)return;
 int n=frames>512?512:frames;for(int k=0;k<24;k++){double hz=55*pow(160.0,k/23.0),a=2*cos(6.283185307*hz/rate),u=0,v=0;for(int i=0;i<n;i++){double x=p[i*channels]/32768.0;if(channels==2)x=(x+p[i*channels+1]/32768.0)*.5;double t=x*(.5-.5*cos(6.283185307*i/(n>1?n-1:1)))+a*u-v;v=u;u=t;}double z=sqrt(fmax(0,u*u+v*v-a*u*v))*gain/(n?n:1);fprintf(f,"%d ",(int)fmin(100,220*sqrt(z)));}fputs("\n",f);if(!fclose(f))rename(".deepos/spectrum.tmp",".deepos/spectrum");}
int main(int argc,char **argv){if(argc!=3)return 2;double gain=atoi(argv[1])/32768.0;if(gain<0)gain=0;if(gain>1)gain=1;signal(SIGTERM,sig);signal(SIGINT,sig);signal(SIGUSR1,sig);signal(SIGUSR2,sig);int err,rc=1;mpg123_handle *m=NULL;SDL_AudioDeviceID dev=0;long rate;int ch,enc;unsigned char buf[8192];size_t got;unsigned tick=0;int paused=0;
 if(mpg123_init()!=MPG123_OK)return 1;m=mpg123_new(NULL,&err);if(!m)goto end;mpg123_format_none(m);const long *rates;size_t nr;mpg123_rates(&rates,&nr);for(size_t i=0;i<nr;i++)mpg123_format(m,rates[i],MPG123_MONO|MPG123_STEREO,MPG123_ENC_SIGNED_16);
 if(mpg123_open(m,argv[2])!=MPG123_OK||mpg123_getformat(m,&rate,&ch,&enc)!=MPG123_OK)goto end;
 if(SDL_Init(SDL_INIT_AUDIO)<0)goto end;SDL_AudioSpec want={0};want.freq=rate;want.format=AUDIO_S16SYS;want.channels=ch;want.samples=1024;dev=SDL_OpenAudioDevice(NULL,0,&want,NULL,0);if(!dev)goto end;fprintf(stderr,"Audio backend=%s rate=%ld channels=%d\n",SDL_GetCurrentAudioDriver(),rate,ch);SDL_PauseAudioDevice(dev,0);
 while(!quit){FILE *ctl=fopen(".deepos/volume","r");if(ctl){int v;if(fscanf(ctl,"%d",&v)==1)gain=fmax(0,fmin(1,v/32768.0));fclose(ctl);}ctl=fopen(".deepos/seek","r");if(ctl){int delta=0;fscanf(ctl,"%d",&delta);fclose(ctl);unlink(".deepos/seek");off_t pos=mpg123_tell(m)+(off_t)delta*rate;if(pos<0)pos=0;if(mpg123_seek(m,pos,SEEK_SET)>=0)SDL_ClearQueuedAudio(dev);}if(paused!=pauseplay){paused=pauseplay;SDL_PauseAudioDevice(dev,paused);}if(paused||SDL_GetQueuedAudioSize(dev)>(unsigned)(rate*ch*2/10)){SDL_Delay(10);continue;}int x=mpg123_read(m,buf,sizeof buf,&got);if(x==MPG123_NEW_FORMAT){long r;int c,e;mpg123_getformat(m,&r,&c,&e);if(r!=rate||c!=ch||e!=enc)goto end;}if(got){int16_t *p=(int16_t*)buf;if(SDL_GetTicks()-tick>=45){meter(p,got/(2*ch),ch,rate,gain);tick=SDL_GetTicks();}for(size_t i=0;i<got/2;i++)p[i]=(int16_t)(p[i]*gain);if(SDL_QueueAudio(dev,buf,got)<0)goto end;}if(x==MPG123_DONE){while(!quit&&SDL_GetQueuedAudioSize(dev)){if(paused!=pauseplay){paused=pauseplay;SDL_PauseAudioDevice(dev,paused);}SDL_Delay(10);}rc=0;break;}if(x!=MPG123_OK&&x!=MPG123_NEW_FORMAT)goto end;}
 if(quit)rc=0;
 end: if(rc)fprintf(stderr,"Audio error: %s / %s\n",SDL_GetError(),m?mpg123_strerror(m):"init");if(dev){SDL_ClearQueuedAudio(dev);SDL_CloseAudioDevice(dev);}SDL_Quit();if(m)mpg123_delete(m);mpg123_exit();unlink(".deepos/spectrum");return rc;}
