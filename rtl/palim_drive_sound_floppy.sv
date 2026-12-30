// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 rtzor (Palimbit). See LICENSE.
//
// One floppy sound set: a head-step one-shot of 512 samples and a looping
// motor of 1024 samples. The tables are in the player's shared memories; the
// player reads the entries at step_index and motor_index ahead of each
// 12 kHz sample tick and presents them on step_sample and motor_sample.
module palim_drive_sound_floppy(
 input wire clk,clear,tick,motor,step,
 input wire signed [6:0] step_sample,
 input wire signed [2:0] motor_sample,
 output wire [8:0] step_index,
 output wire [9:0] motor_index,
 output wire signed [8:0] level
);
 reg signed [6:0] f_pcm;reg signed [2:0] m_pcm;
 reg [8:0] f_index;reg [9:0] m_index;
 reg f_active,m_valid,f_pending;
 wire f_start=f_pending || step;
 assign step_index=f_index;assign motor_index=m_index;
 // A step restarts the one-shot at its first entry, which is zero.
 always @(posedge clk)if(tick)begin
  f_pcm<=f_start ? 7'sd0:step_sample;
  m_pcm<=motor_sample;
 end
 always @(posedge clk)begin
  if(clear)begin
   f_index<=0;m_index<=0;f_active<=0;m_valid<=0;f_pending<=0;
  end else begin
   if(step)f_pending<=1;
   if(tick)begin
    f_pending<=0;m_valid<=motor;
    m_index<=motor ? m_index+1'b1:10'd0;
    if(f_start)begin f_active<=1;f_index<=1;end
    else if(f_active)begin f_index<=f_index+1'b1;if(f_index==0)f_active<=0;end
   end
  end
 end
 assign level=(f_active ? {{2{f_pcm[6]}},f_pcm}:9'sd0)+
   (motor && m_valid ? {{6{m_pcm[2]}},m_pcm}:9'sd0);
endmodule
