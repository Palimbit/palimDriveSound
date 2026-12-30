# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 rtzor (Palimbit). See LICENSE.
"""Deterministic short PCM derivatives; originals stay immutable in intake."""
import array,hashlib,json,math,wave
from pathlib import Path
import argparse,sys,struct
ROOT=Path(__file__).resolve().parents[1]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
I=ROOT/'assets/source'

def mono(p):
 with wave.open(str(p),'rb')as w:
  assert w.getsampwidth()==2 and w.getframerate()==48000
  channels=w.getnchannels();a=array.array('h',w.readframes(w.getnframes()))
 if sys.byteorder!='little':a.byteswap()
 return [sum(a[i:i+channels])/channels for i in range(0,len(a),channels)]

def resample(a,start,n):
 # 96-tap Hann-windowed sinc, cutoff4.8kHz before exact48->12k decimation.
 taps=[]
 for j in range(96):
  x=j-47.5;v=math.sin(2*math.pi*.1*x)/(math.pi*x)
  taps.append(v*(.5-.5*math.cos(2*math.pi*j/95)))
 norm=sum(taps);taps=[v/norm for v in taps]
 return [sum(t*a[k]for j,t in enumerate(taps)if 0<=(k:=start+4*i+j-47)<len(a))for i in range(n)]

def highpass(a):
 out=[];last=0;v=0
 for x in a:v=.94*(v+x-last);out.append(v);last=x
 return out

def quantize(a,peak):
 mean=sum(a)/len(a);a=[v-mean for v in a];scale=peak/max(abs(v)for v in a)
 return [max(-peak,min(peak,round(v*scale)))for v in a]

def main():
 ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--output',type=Path,default=ROOT/'build/generated-assets');args=ap.parse_args()
 out=args.output.resolve();assert not out.exists() and out.is_relative_to((ROOT/'build').resolve());out.mkdir(parents=True)
 provenance=json.loads((I/'provenance.json').read_text())
 for r in provenance:assert sha(I/r['staged_path'])==r['sha256']
 post=mono(I/'retro/486_ami_bios_post_test_no_disk_1.wav')
 peak=max(range(int(.87*48000),int(.90*48000)),key=lambda i:abs(post[i]));start=peak-16
 f=resample(highpass(post),start,512)
 f=[v*min(1,i/2)*math.exp(-i/110)*min(1,(511-i)/16)for i,v in enumerate(f)]
 f=quantize(f,52);f[0]=f[-1]=0
 hd=mono(I/'ibmulator/drive_seek.wav');h=resample(highpass(hd),0,256)
 h=[v*min(1,i/2)*min(1,(255-i)/16)for i,v in enumerate(h)];h=quantize(h,52);h[0]=h[-1]=0
 ambient=mono(I/'retro/directory_1.wav');m=resample(highpass(ambient),int(3.2*48000),1088)
 # Crossfade a continuation into the loop's beginning; no random noise source.
 m=[m[1024+i]*(1-i/63)+m[i]*(i/63)if i<64 else m[i]for i in range(1024)]
 m=quantize(m,3);m[0]=m[-1]
 # 3.5-inch set: Alps DF354H148F reading a disk. One isolated track-to-track
 # step during the DOS load, and the spindle with the disk turning between steps.
 disk=mono(I/'retro35/ami_bios_post_test_disk_and_ms_dos_71_setup_load.wav')
 peak35=max(range(int(4.73*48000),int(4.76*48000)),key=lambda i:abs(disk[i]));start35=peak35-96
 hp_disk=highpass(disk)
 f35=resample(hp_disk,start35,512)
 f35=[v*min(1,i/2)*math.exp(-i/150)*min(1,(511-i)/16)for i,v in enumerate(f35)]
 f35=quantize(f35,52);f35[0]=f35[-1]=0
 m35=resample(hp_disk,int(5.9*48000),1088)
 m35=[m35[1024+i]*(1-i/63)+m35[i]*(i/63)if i<64 else m35[i]for i in range(1024)]
 m35=quantize(m35,3);m35[0]=m35[-1]
 records={}
 for name,a,bits in[('floppy',f,7),('hd',h,7),('motor',m,3),('floppy35',f35,7),('motor35',m35,3)]:
  p=out/(name+'.hex');p.write_bytes(''.join(f'{v&((1<<bits)-1):02x}\r\n'for v in a).encode('ascii'))
  with wave.open(str(out/(name+'.wav')),'wb')as w:
   w.setnchannels(1);w.setsampwidth(2);w.setframerate(12000);w.writeframes(struct.pack('<'+'h'*len(a),*[v*64 for v in a]))
  records[name]={'samples':len(a),'bits':bits,'peak':max(abs(v)for v in a),'sha256':sha(p),'RMS_PCM':math.sqrt(sum(v*v for v in a)/len(a)),'WAV_sha256':sha(out/(name+'.wav'))}
 r={'sample_rate':12000,'FIR_taps':96,'cutoff_Hz':4800,'floppy_window_start_frame_48k':start,
    'floppy_window_start_seconds':start/48000,'floppy_envelope':'exp(-i/110),2sample attack,16sample fadeout',
    'motor_start_seconds':3.2,'motor_crossfade_samples':64,'source_intake_sha256':sha(I/'provenance.json'),
    'records':records,'sources_immutable':True,'actual_Amstrad_drive_verified':False,
    'HD_model':'IBMulator generic HDD seek asset, not established ST225/MFM',
    'floppy_model':'recorded Panasonic JU-475-5 acoustic burst, not independently identified as single step',
    'set_35':{'source':'retro35/ami_bios_post_test_disk_and_ms_dos_71_setup_load.wav','drive':'Alps Electric DF354H148F, 3.5-inch 1.44 MB',
              'floppy35_window_start_frame_48k':start35,'floppy35_window_start_seconds':start35/48000,
              'floppy35_envelope':'exp(-i/150),2sample attack,16sample fadeout','motor35_start_seconds':5.9,'motor35_crossfade_samples':64,
              'model':'recorded isolated head step of a 3.5-inch 1.44 MB drive reading a disk; not a 720K drive of a specific machine'},
    'licensed_derivatives':{'floppy_and_motor':'Andres del Campo / RetroDriveSounds, CC-BY-4.0, modified as above',
                            'floppy35_and_motor35':'Andres del Campo / RetroDriveSounds, CC-BY-4.0, modified as above',
                            'HD':'Marco Bortolin / IBMulator distribution, GPL-3.0-or-later, resampled/trimmed/quantized'}}
 (out/'recipe.json').write_text(json.dumps(r,indent=2)+'\n')
 (out/'ATTRIBUTION.txt').write_text('Floppy/motor: Andres del Campo, RetroDriveSounds, revision88a3fd41050bc7c0f8f9c3240f3a97146d786e4a. Own recordings CC-BY-4.0: https://creativecommons.org/licenses/by/4.0/ . Modified: cropped,filtered,resampled,quantized,enveloped/looped.\nFloppy35/motor35: Andres del Campo, RetroDriveSounds, revision88a3fd41050bc7c0f8f9c3240f3a97146d786e4a, Alps DF354H148F recordings. Own recordings CC-BY-4.0: https://creativecommons.org/licenses/by/4.0/ . Modified: cropped,filtered,resampled,quantized,enveloped/looped.\nHD: Marco Bortolin, IBMulator revision48b5bb7a4733672e6fbc5c8b0e3b945ed5659e27, GNU GPL3-or-later repository distribution. Modified: filtered,resampled,trimmed,quantized. OriginalCOPYING retained in source-intake. No claim of a specific PC1512/MFM drive.\n')
 print(json.dumps(r['records']))
if __name__=='__main__':main()
