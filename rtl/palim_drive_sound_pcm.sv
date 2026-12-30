// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 rtzor (Palimbit). See LICENSE.
// The sound tables keep their own CC-BY-4.0 and GPL-3.0-or-later notices;
// see NOTICE.md.
//
// Drive sound player: floppy motor loop, floppy head step and hard disk
// seek, mixed into one signed 11-bit sample. 48 MHz clock, 12 kHz output.
// SET_525 and SET_35 select the floppy sound sets held in block RAM: the
// 5.25-inch set (floppy.hex, motor.hex), the 3.5-inch set (floppy35.hex,
// motor35.hex) or both. The hard disk seek (hd.hex) is always present.
// At least one set is selected.
module palim_drive_sound_pcm #(parameter bit SET_525=1,parameter bit SET_35=0)(
 input wire clk,reset,enabled,floppy_motor,floppy_step,hd_seek,
 // Volume: 0 Normal, 1 Low, 2 High, 3 Off.
 input wire [1:0] floppy_volume,hd_volume,
 // Per-drive motor and head-step activity, and the drive type: 1 is a
 // 3.5-inch drive, 0 a 5.25-inch drive. Tie all three to zero when only
 // floppy_motor and floppy_step are used; those play the 5.25-inch set, or
 // the 3.5-inch set when it is the only one present.
 input wire [1:0] drive_motor,drive_step,drive_35,
 output wire signed [10:0] sample_out
);
 reg [11:0] divider;
 wire tick=divider==3999 && enabled && !reset;
 wire clear=reset || !enabled;
 // A drive whose set is absent plays the set that is present.
 wire [1:0] as_35={2{SET_35}} & (drive_35 | {2{!SET_525}});
 // floppy_motor and floppy_step play the 3.5-inch set only when it is alone.
 wire only_35=SET_35 && !SET_525;
 // Two shared memories hold the tables of the sets present. The 7-bit
 // memory holds the 5.25-inch step, then the 3.5-inch step, then the hard
 // disk seek; the 3-bit memory holds the 5.25-inch motor, then the 3.5-inch
 // motor. A one-set player uses two block RAMs, a two-set player three.
 localparam integer SETS=(SET_525 ? 1:0)+(SET_35 ? 1:0);
 localparam integer STEP35_BASE=SET_525 ? 512:0;
 localparam integer MOTOR35_BASE=SET_525 ? 1024:0;
 localparam integer HD_BASE=512*SETS;
 localparam integer BURST_WORDS=HD_BASE+256;
 localparam integer MOTOR_WORDS=SETS==0 ? 1024:1024*SETS;
 localparam integer BURST_BITS=$clog2(BURST_WORDS);
 localparam integer MOTOR_BITS=$clog2(MOTOR_WORDS);
 (* ramstyle="M9K" *) reg signed [6:0] burst_rom[0:BURST_WORDS-1];
 (* ramstyle="M9K" *) reg signed [2:0] motor_rom[0:MOTOR_WORDS-1];
 initial begin
  if(SET_525)begin
   $readmemh("floppy.hex",burst_rom,0,511);
   $readmemh("motor.hex",motor_rom,0,1023);
  end
  if(SET_35)begin
   $readmemh("floppy35.hex",burst_rom,STEP35_BASE,STEP35_BASE+511);
   $readmemh("motor35.hex",motor_rom,MOTOR35_BASE,MOTOR35_BASE+1023);
  end
  $readmemh("hd.hex",burst_rom,HD_BASE,HD_BASE+255);
`ifndef SYNTHESIS
  // A step or seek restarts its one-shot at the first entry, read as zero.
  if((SET_525 && burst_rom[0]!=0) || (SET_35 && burst_rom[STEP35_BASE]!=0) || burst_rom[HD_BASE]!=0)
   $fatal(1,"one-shot tables must start with a zero sample");
`endif
 end
 wire [8:0] i525,i35;wire [9:0] m525,m35;
 reg [7:0] h_index;
 // The memories are read in turn, one table entry per clock in a cycle of
 // four slots, at the indices that the next sample tick plays.
 reg [1:0] slot;
 /* verilator lint_off UNUSEDSIGNAL */
 wire [31:0] burst_word=slot==0 ? 32'(i525):slot==1 ? STEP35_BASE+32'(i35):HD_BASE+32'(h_index);
 wire [31:0] motor_word=slot==0 ? 32'(m525):MOTOR35_BASE+32'(m35);
 /* verilator lint_on UNUSEDSIGNAL */
 wire [BURST_BITS-1:0] burst_address=burst_word[BURST_BITS-1:0];
 wire [MOTOR_BITS-1:0] motor_address=motor_word[MOTOR_BITS-1:0];
 // Entries of an absent set are read but not played.
 /* verilator lint_off UNUSEDSIGNAL */
 reg signed [6:0] burst_q,next_525,next_35,next_h;reg signed [2:0] motor_q,next_m525,next_m35;
 /* verilator lint_on UNUSEDSIGNAL */
 always @(posedge clk)begin
  slot<=clear ? 2'd0:slot+1'b1;
  burst_q<=burst_rom[burst_address];motor_q<=motor_rom[motor_address];
  case(slot)
   1:begin next_525<=burst_q;next_m525<=motor_q;end
   2:begin next_35<=burst_q;next_m35<=motor_q;end
   3:next_h<=burst_q;
   default:;
  endcase
 end
 wire signed [8:0] f525,f35;
 generate if(SET_525)begin:set_525
  wire motor=(floppy_motor && !only_35) || |(drive_motor & ~as_35);
  wire step=(floppy_step && !only_35) || |(drive_step & ~as_35);
  palim_drive_sound_floppy floppy(.clk(clk),.clear(clear),.tick(tick),.motor(motor),.step(step),
   .step_sample(next_525),.motor_sample(next_m525),.step_index(i525),.motor_index(m525),.level(f525));
 end else begin:no_525
  assign f525=0;assign i525=0;assign m525=0;
 end endgenerate
 generate if(SET_35)begin:set_35
  wire motor=(floppy_motor && only_35) || |(drive_motor & as_35);
  wire step=(floppy_step && only_35) || |(drive_step & as_35);
  palim_drive_sound_floppy floppy(.clk(clk),.clear(clear),.tick(tick),.motor(motor),.step(step),
   .step_sample(next_35),.motor_sample(next_m35),.step_index(i35),.motor_index(m35),.level(f35));
 end else begin:no_35
  assign f35=0;assign i35=0;assign m35=0;
 end endgenerate
 reg signed [6:0] h_pcm;
 reg h_active,h_pending;
 wire h_start=h_pending || hd_seek;
 always @(posedge clk)if(tick)h_pcm<=h_start ? 7'sd0:next_h;
 always @(posedge clk)begin
  if(clear)begin
   divider<=0;h_index<=0;h_active<=0;h_pending<=0;
  end else begin
   divider<=tick ? 12'd0:divider+1'b1;
   if(hd_seek)h_pending<=1;
   if(tick)begin
    h_pending<=0;
    if(h_start)begin h_active<=1;h_index<=1;end
    else if(h_active)begin h_index<=h_index+1'b1;if(h_index==0)h_active<=0;end
   end
  end
 end
 wire signed [8:0] f=f525+f35;
 wire signed [8:0] h=h_active ? {{2{h_pcm[6]}},h_pcm}:9'sd0;
 function automatic signed [10:0] gain(input signed [8:0] v,input [1:0] volume);
  reg signed [10:0] wide;
  begin
   wide={{2{v[8]}},v};
   case(volume)
    0:gain=wide <<< 1; // Normal: +6.02 dB over Low.
    1:gain=wide;       // Low: unity.
    2:gain=wide <<< 2; // High: +12.04 dB over Low.
    default:gain=0;    // Off.
   endcase
  end
 endfunction
 // Floppy and hard disk levels add, each with its own volume.
 wire signed [10:0] raw=gain(f,floppy_volume)+gain(h,hd_volume);
 assign sample_out=enabled && !reset ? raw:11'sd0;
`ifndef SYNTHESIS
 // Each floppy set adds at most 55 to the floppy level, 220 at High gain.
 localparam signed [10:0] LIMIT=SET_525 && SET_35 ? 11'sd748:11'sd528;
 always @(posedge clk)if(enabled && !reset)
  if(raw>LIMIT || raw< -LIMIT)$fatal(1,"PCM mechanics range exceeded");
`endif
endmodule
