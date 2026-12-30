// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 rtzor (Palimbit).
// PCM assets retain their separate CC-BY4/GPL3 notices. 48MHz service domain.
// The player for a small device: one floppy sound set and the hard disk seek
// in one block RAM of 1024 words of 9 bits, one volume for both. The samples
// are those of palim_drive_sound_pcm with the same set.
//
// TABLE is made by tools/pack_compact.py:
//   word 0-511    bits 6-0 floppy step      bits 8-7 motor sample n, low bits
//   word 512-767  bits 6-0 hard disk seek   bits 8-7 motor sample n, low bits
//   word 768+k    bits 8-6 motor sample 768+k
//                 bits 5-3 high bits of motor samples 512+k, 256+k, k
// The words are read one after the other ahead of the 12 kHz tick, and
// sample_out is their running sum in those five clocks.
module palim_drive_sound_compact #(parameter TABLE="compact35.hex")(
 input wire clk,reset,motor,floppy_step,hd_seek,
 // 0 Normal, 1 Low, 2 High, 3 off.
 input wire [1:0] volume,
 output wire signed [10:0] sample_out
);
 (* ramstyle="M9K" *) reg [8:0] words[0:1023];
 initial $readmemh(TABLE,words);
 reg [11:0] divider=0;
 wire tick=divider==3999,reading=divider[11:3]==498;
 // A one-shot at rest is at its first sample, which is zero.
 reg [8:0] step_at=0;reg [7:0] seek_at=0;reg [9:0] motor_at=0;
 reg step_new=0,seek_new=0;
 reg [9:0] address;reg [8:0] q;reg [1:0] low=0;
 always @*
  case(divider[1:0])
   0:address={1'b0,step_at};
   1:address={2'b10,seek_at};
   2:address=motor_at;
   default:address={2'b11,motor_at[7:0]};
  endcase
 always @(posedge clk)q<=words[address];
 wire high=motor_at[9:8]==0?q[3]:motor_at[8]?q[4]:q[5];
 wire [2:0] turn=motor_at[9:8]==3?q[8:6]:{high,low};
 // Clock 1, 2: a one-shot; 4: the motor.
 wire signed [6:0] part=divider[2]?(motor?{{4{turn[2]}},turn}:7'd0):q[6:0];
 reg signed [8:0] level=0;
 always @(posedge clk)begin
  divider<=tick?12'd0:divider+1'b1;
  if(reading)case(divider[2:0])
   0:level<=0;
   1,2,4:level<=level+{{2{part[6]}},part};
   3:low<=q[8:7];
   default:begin end
  endcase
  if(tick)begin
   step_new<=0;seek_new<=0;
   if(step_new||step_at!=0)step_at<=step_at+1'b1;
   if(seek_new||seek_at!=0)seek_at<=seek_at+1'b1;
   motor_at<=motor?motor_at+1'b1:10'd0;
  end
  if(floppy_step)begin step_new<=1;step_at<=0;end
  if(hd_seek)begin seek_new<=1;seek_at<=0;end
  if(reset)begin divider<=0;level<=0;step_new<=0;seek_new<=0;step_at<=0;seek_at<=0;motor_at<=0;end
 end
 wire signed [10:0] wide={{2{level[8]}},level};
 assign sample_out=volume==3?11'sd0:volume[1]?wide<<<2:volume[0]?wide:wide<<<1;
endmodule
