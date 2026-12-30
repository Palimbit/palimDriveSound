// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 rtzor (Palimbit). See LICENSE.
// Per-drive sound set selection. Built with -DSET_525=0/1 -DSET_35=0/1 to
// match the parameters of the design under test.
#include "Vpalim_drive_sound_pcm.h"
#include "verilated.h"
#include <algorithm>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
#ifndef SET_525
#define SET_525 1
#endif
#ifndef SET_35
#define SET_35 0
#endif
static std::vector<int> load(const char* p,unsigned bits,unsigned size){
 std::ifstream f(p);std::vector<int>a;unsigned v;
 while(f>>std::hex>>v){if(v&(1u<<(bits-1)))a.push_back(int(v)-(1<<bits));else a.push_back(v);}
 if(a.size()!=size)throw std::runtime_error(std::string("PCM ROM size ")+p);return a;
}
struct Set{
 std::vector<int> step,motor;int last=-100000;unsigned mi=0;
 int sample(int frame,bool stepped,bool running){
  if(stepped)last=frame;
  int fi=frame-last,v=fi>=0&&fi<512?step[fi]:0;
  v+=running?motor[mi]:0;mi=running?(mi+1)%1024:0;return v;
 }
 void clear(){last=-100000;mi=0;}
};
int main(){try{
 Set s525,s35;
 if(SET_525){s525.step=load("floppy.hex",7,512);s525.motor=load("motor.hex",3,1024);}
 if(SET_35){s35.step=load("floppy35.hex",7,512);s35.motor=load("motor35.hex",3,1024);}
 if(SET_525&&SET_35&&s525.step==s35.step)throw std::runtime_error("sets are identical");
 auto h=load("hd.hex",7,256);
 VerilatedContext c;Vpalim_drive_sound_pcm d{&c};d.clk=0;d.reset=1;d.enabled=0;
 d.floppy_motor=d.floppy_step=d.hd_seek=0;d.drive_motor=d.drive_step=d.drive_35=0;
 auto cycle=[&](){d.clk=0;d.eval();d.clk=1;d.eval();c.timeInc(1);};cycle();d.reset=0;
 int last_h=-100000;unsigned checked=0,steps525=0,steps35=0,motor525=0,motor35=0;int peak=0;
 for(int i=0;i<40000;i++){
  // Phases of 2500 frames: drive types, motors and legacy inputs change.
  const int phase=i/2500;
  d.drive_35=phase%4;
  d.drive_motor=(phase/4)%4;
  d.floppy_motor=phase%3==1;
  d.floppy_volume=(i/1250)%4;d.hd_volume=(i/5000)%4;
  d.enabled=!(i>=30000&&i<31000);
  const bool ds_a=i%97==3,ds_b=i%131==7,legacy=i%173==11,hs=i%211==5;
  if(!d.enabled){d.hd_seek=0;}
  const unsigned fp=i%2?3999:7;
  for(unsigned k=0;k<4000;k++){
   d.drive_step=k==fp?unsigned(ds_a)|unsigned(ds_b)<<1:0;
   d.floppy_step=legacy&&k==(fp+1)%4000;d.hd_seek=hs&&k==11;cycle();
   if(!d.enabled&&d.sample_out)throw std::runtime_error("PCM mute leak");
  }
  int expected=0;
  if(!d.enabled){s525.clear();s35.clear();last_h=-100000;}
  else{
   // A drive whose set is absent plays the set that is present.
   unsigned as35=SET_35?(d.drive_35|(SET_525?0u:3u))&3u:0u;
   bool legacy35=SET_35&&!SET_525;
   unsigned steps=unsigned(ds_a)|unsigned(ds_b)<<1;
   bool st525=(legacy&&!legacy35)||(steps&~as35&3u);
   bool st35=(legacy&&legacy35)||(steps&as35);
   bool mo525=(d.floppy_motor&&!legacy35)||(d.drive_motor&~as35&3u);
   bool mo35=(d.floppy_motor&&legacy35)||(d.drive_motor&as35);
   int fv=0;
   if(SET_525)fv+=s525.sample(i,st525,mo525);
   if(SET_35)fv+=s35.sample(i,st35,mo35);
   steps525+=st525;steps35+=st35;motor525+=mo525;motor35+=mo35;
   if(hs)last_h=i;
   int hi=i-last_h,hv=hi>=0&&hi<256?h[hi]:0;
   const int gains[]={2,1,4,0};expected=fv*gains[d.floppy_volume]+hv*gains[d.hd_volume];
  }
  int actual=int(d.sample_out)>=1024?int(d.sample_out)-2048:int(d.sample_out);
  if(actual!=expected){std::cerr<<"frame "<<i<<" expected "<<expected<<" actual "<<actual<<'\n';throw std::runtime_error("PCM replay differs from event/asset reference");}
  peak=std::max(peak,std::abs(actual));checked++;
 }
 if((SET_525&&(steps525<100||motor525<1000))||(SET_35&&(steps35<100||motor35<1000))||peak<40)
  throw std::runtime_error("PCM activity coverage");
 std::cout<<"{\"passed\":true,\"SET_525\":"<<SET_525<<",\"SET_35\":"<<SET_35<<",\"samples_checked\":"<<checked
  <<",\"steps_525\":"<<steps525<<",\"steps_35\":"<<steps35<<",\"motor_frames_525\":"<<motor525<<",\"motor_frames_35\":"<<motor35
  <<",\"peak\":"<<peak<<",\"exact_event_replay\":true,\"physical_audio_tested\":false}\n";return 0;
}catch(const std::exception&e){std::cerr<<e.what()<<'\n';return 1;}}
