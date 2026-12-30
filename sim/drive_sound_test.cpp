// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 rtzor (Palimbit). See LICENSE.
#include "Vpalim_drive_sound_pcm.h"
#include "verilated.h"
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <vector>
static std::vector<int> load(const char* p,unsigned bits,unsigned size){
 std::ifstream f(p);std::vector<int>a;unsigned v;
 while(f>>std::hex>>v){if(v&(1u<<(bits-1)))a.push_back(int(v)-(1<<bits));else a.push_back(v);}
 if(a.size()!=size)throw std::runtime_error("PCM ROM size");return a;
}
int main(){try{
 auto f=load("floppy.hex",7,512),h=load("hd.hex",7,256),m=load("motor.hex",3,1024);
 VerilatedContext c;Vpalim_drive_sound_pcm d{&c};d.clk=0;d.reset=1;d.enabled=0;
 d.floppy_motor=d.floppy_step=d.hd_seek=0;
 auto cycle=[&](){d.clk=0;d.eval();d.clk=1;d.eval();c.timeInc(1);};cycle();d.reset=0;
 std::ofstream out("pcm-reference.pcm",std::ios::binary);
 int last_f=-100000,last_h=-100000;unsigned mi=0,checked=0,steps=0,seeks=0;int peak=0;
 // High-level event schedule, including mute with continuing activity,
 // re-enable without a new event, reset mid-tail and coincident sample ticks.
 for(int i=0;i<72000;i++){
  d.floppy_volume=(i/4500)%4;d.hd_volume=(i/18000)%4;d.enabled=!(i>=60000&&i<65000);d.reset=i==68000;
  d.floppy_motor=(i>=2400&&i<30000)||(i>=48000&&i<54000);
  bool fs= i%72==0 || (i>=6000&&i<24000&&i%72==0)||(i>=48000&&i<54000&&i%144==0)||i==65500||i==67990||i==69000;
  bool hs= i%108==0 || (i>=36000&&i<48000&&i%108==0)||(i>=48000&&i<54000&&i%97==0)||i==65510||i==67992;
  if(!d.enabled){fs=hs=true;}
  unsigned fp=i%2 ? 3999:7,hp=i%3 ? 11:3999;
  for(unsigned k=0;k<4000;k++){
   d.floppy_step=fs&&k==fp;d.hd_seek=hs&&k==hp;cycle();
   if((!d.enabled||d.reset)&&d.sample_out)throw std::runtime_error("PCM mute/reset leak");
   if(std::abs(int((int(d.sample_out)>=1024?int(d.sample_out)-2048:int(d.sample_out))))>528)throw std::runtime_error("PCM range");
  }
  int expected=0;
  if(!d.enabled||d.reset){last_f=last_h=-100000;mi=0;}
  else{
   if(fs){last_f=i;steps++;}if(hs){last_h=i;seeks++;}
   int fi=i-last_f,hi=i-last_h;bool fa=fi>=0&&fi<512,ha=hi>=0&&hi<256;
   int fv=fa?f[fi]:0,hv=ha?h[hi]:0;
   
   int mv=d.floppy_motor?m[mi]:0;mi=d.floppy_motor?(mi+1)%1024:0;
   const int gains[]={2,1,4,0};expected=(fv+mv)*gains[d.floppy_volume]+hv*gains[d.hd_volume];
  }
  int actual=(int(d.sample_out)>=1024?int(d.sample_out)-2048:int(d.sample_out));if(actual!=expected){std::cerr<<"frame "<<i<<" expected "<<expected<<" actual "<<actual<<'\n';throw std::runtime_error("PCM replay differs from event/asset reference");}
  peak=std::max(peak,std::abs(actual));checked++;
  int16_t v=std::clamp(actual*64,-32768,32767);out.put(char(v&255));out.put(char(uint16_t(v)>>8));
 }
 if(peak<40||steps<200||seeks<100)throw std::runtime_error("PCM activity coverage");
 std::cout<<"{\"passed\":true,\"samples_checked\":"<<checked<<",\"rate\":12000,\"floppy_events\":"<<steps<<",\"HD_events\":"<<seeks<<",\"peak\":"<<peak<<",\"volume_pairs\":16,\"exact_event_replay\":true,\"mute_reset_restart_checked\":true,\"physical_audio_tested\":false}\n";return 0;
}catch(const std::exception&e){std::cerr<<e.what()<<'\n';return 1;}}
