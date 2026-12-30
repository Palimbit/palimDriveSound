// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 rtzor (Palimbit). See LICENSE.
//
// Head-step events of a 765-style floppy controller, for the drive sound
// player. Each drive that seeks emits one pulse every 2000 * (16 - SRT)
// us_tick periods, the SRT value latched when its seek starts. The step rate
// time counts periods of the controller clock: 2 ms per unit with the clock
// of the 250 kbit/s MFM rate, 1 ms with the double clock of 500 kbit/s, which
// rate_500 selects. Audio
// observer only: it never feeds controller timing, IRQ, DMA or READY.
module palim_fdc765_step_events(
 input wire clk,reset,us_tick,
 input wire [1:0] seeking,started,
 input wire [3:0] srt,
 // 1 while the controller runs at 500 kbit/s; 0 at 250 kbit/s.
 input wire rate_500,
 output reg step_event,
 // The same head steps per drive; step_event is their union.
 output reg [1:0] step_events
);
 reg [10:0] phase[0:1];
 reg [3:0] remaining[0:1],reload[0:1];
 wire [10:0] unit=rate_500?11'd999:11'd1999;
 always @(posedge clk)begin
  step_event<=0;step_events<=0;
  for(integer i=0;i<2;i=i+1)begin
   if(reset || !seeking[i])begin phase[i]<=unit;remaining[i]<=0;reload[i]<=0;end
   else if(started[i])begin phase[i]<=unit;remaining[i]<=15-srt;reload[i]<=15-srt;end
   else if(us_tick)begin
    if(phase[i]!=0)phase[i]<=phase[i]-1'b1;
    else begin
     phase[i]<=unit;
     if(remaining[i]!=0)remaining[i]<=remaining[i]-1'b1;
     else begin remaining[i]<=reload[i];step_event<=1;step_events[i]<=1;end
    end
   end
  end
 end
endmodule
