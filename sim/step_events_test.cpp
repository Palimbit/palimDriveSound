// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 rtzor (Palimbit). See LICENSE.
#include "Vpalim_fdc765_step_events.h"
#include "verilated.h"
#include <iostream>
#include <stdexcept>

int main() {
 try {
  unsigned checks=0,events=0;
  // At 500 kbit/s every period is half as long.
  for(unsigned rate=0;rate<2;++rate)for(unsigned srt=0;srt<16;++srt) {
   const unsigned unit=rate?1000:2000;
   VerilatedContext context;
   Vpalim_fdc765_step_events d{&context};
   // Expected steps per drive: bit 0 drive A, bit 1 drive B.
   auto cycle=[&](unsigned expected) {
    d.clk=0;d.eval();d.clk=1;d.eval();context.timeInc(1);++checks;
    if(bool(d.step_event)!=(expected!=0))throw std::runtime_error("step event timing");
    if(unsigned(d.step_events)!=expected)throw std::runtime_error("per-drive step event timing");
    events+=bool(d.step_event);
   };
   d.reset=1;d.seeking=0;d.started=0;d.srt=srt;d.us_tick=0;d.rate_500=rate;cycle(0);
   d.reset=0;d.seeking=3;d.started=3;cycle(0);d.started=0;
   // Each starting edge latches a period of (16-SRT) units of 2000 or 1000
   // microsecond ticks.
   const unsigned period=unit*(16-srt);
   for(unsigned micro=1;micro<=3*period;++micro) {
    if(micro==period+1)d.srt=15-srt;
    for(unsigned phase=0;phase<3;++phase) {
     d.us_tick=phase==1;
     cycle(phase==1 && micro%period==0 ? 3u:0u);
    }
   }
   d.seeking=0;d.us_tick=1;
   for(unsigned i=0;i<100;++i)cycle(0);
   // A and B may start at different times and latch different SRT values.
   d.reset=1;d.us_tick=0;cycle(0);d.reset=0;
   d.srt=15;d.seeking=1;d.started=1;cycle(0);d.started=0;
   for(unsigned micro=1;micro<=32016;++micro) {
    if(micro==17) {
     d.srt=1;d.seeking=3;d.started=2;d.us_tick=0;cycle(0);d.started=0;
    }
    for(unsigned phase=0;phase<3;++phase) {
     d.us_tick=phase==1;
     const bool a=micro%unit==0;
     const bool b=micro>16 && (micro-16)%(15*unit)==0;
     cycle(phase==1 ? unsigned(a)|unsigned(b)<<1:0u);
    }
   }
   d.reset=1;d.started=0;cycle(0);
  }
  std::cout<<"{\"passed\":true,\"SRT_profiles\":16,\"data_rates\":2,\"checks\":"<<checks
           <<",\"events\":"<<events<<",\"latched_SRT\":true,\"two_drives\":true,\"per_drive_events\":true}\n";
  return 0;
 } catch(const std::exception& error) { std::cerr<<error.what()<<'\n';return 1; }
}
