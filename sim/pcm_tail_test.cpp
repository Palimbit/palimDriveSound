// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 rtzor (Palimbit). See LICENSE.
// Authored impulse fixtures place nonzero values only at the last ROM address.
#include "Vpalim_drive_sound_pcm.h"
#include "verilated.h"
#include <iostream>
#include <stdexcept>
int main(){try{
 VerilatedContext c;Vpalim_drive_sound_pcm d{&c};d.clk=0;d.reset=1;d.enabled=1;
 d.floppy_motor=d.floppy_step=d.hd_seek=0;d.floppy_volume=d.hd_volume=1;
 auto cycle=[&](){d.clk=0;d.eval();d.clk=1;d.eval();c.timeInc(1);};cycle();d.reset=0;
 for(unsigned frame=0;frame<515;frame++){
  for(unsigned k=0;k<4000;k++){d.floppy_step=d.hd_seek=frame==0&&k==0;cycle();}
  int actual=int(d.sample_out);if(actual>=1024)actual-=2048;
  int expected=(frame==511?7:0)+(frame==255?-5:0);
  if(actual!=expected)throw std::runtime_error("complete PCM tail at frame "+std::to_string(frame));
 }
 std::cout<<"{\"passed\":true,\"floppy_samples\":512,\"HD_samples\":256,\"nonzero_last_sample_checked\":true}\n";return 0;
}catch(const std::exception&e){std::cerr<<e.what()<<'\n';return 1;}}
