// SPDX-License-Identifier: GPL-3.0-or-later
// palim_drive_sound_compact against palim_drive_sound_pcm with one set:
// random motor, steps, seeks and volumes; the two outputs once a sample.
`timescale 1ns/1ps
module compact_diff_tb;
 parameter bit SET_35=1;
 reg clk=0;always #10 clk=!clk;reg reset=1,motor=0,step=0,seek=0;reg [1:0] volume=0;
 wire signed [10:0] a,b;integer i,j,at,loud=0,seed=1,n=1100,r;
 palim_drive_sound_pcm #(.SET_525(!SET_35),.SET_35(SET_35)) full(.clk(clk),.reset(reset),.enabled(1'b1),.floppy_motor(motor),.floppy_step(step),.hd_seek(seek),
  .floppy_volume(volume),.hd_volume(volume),.drive_motor(2'b0),.drive_step(2'b0),.drive_35(2'b0),.sample_out(a));
 palim_drive_sound_compact #(.TABLE(SET_35?"compact35.hex":"compact525.hex")) small_one(.clk(clk),.reset(reset),.motor(motor),.floppy_step(step),.hd_seek(seek),.volume(volume),.sample_out(b));
 initial begin
  if(!$value$plusargs("seed=%d",seed))seed=1;
  repeat(4)@(negedge clk);reset=0;
  for(i=0;i<n;i=i+1)begin
   r=$urandom(seed);seed=seed+7;at=100+r[10:0];
   for(j=0;j<4000;j=j+1)begin
    @(negedge clk);step=0;seek=0;
    if(j==at)begin
     if(i==5||i==950||i==1000)motor=!motor;
     step=r[26:19]<3;seek=r[26:19]==9||r[26:19]==1;
     if(i%150==149)volume=r[28:27];
    end
    // After the tick both have the new sample.
    if(j==10&&i>1)begin
     if(a!==b)begin $display("FAIL sample %0d: %0d, want %0d",i,b,a);$fatal(1);end
     if(a!=0)loud=loud+1;
    end
   end
  end
  if(loud<n/4)begin $display("FAIL only %0d samples with sound",loud);$fatal(1);end
  $display("PASS compact player: %0d samples equal, %0d not zero",n-2,loud);$finish;
 end
endmodule
