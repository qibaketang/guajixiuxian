"""Render Yunhai's thunder in PCM using only the Python standard library."""
import argparse
import io
import math
from pathlib import Path
import random
import struct
import wave


SAMPLE_RATE = 44100
TARGET = Path(__file__).resolve().parents[2] / 'assets/audio/sfx/sfx_thunder.wav'


def render():
    rng = random.Random(282021)
    samples = []
    bass = thud = airy = mid = wash = 0.0
    delays = [(int(d*SAMPLE_RATE), gain)
              for d, gain in ((.14,.14), (.241,.133), (.359,.057))]
    for i in range(int(SAMPLE_RATE*2.45)):
        t = i/SAMPLE_RATE
        noise = rng.random()*2.-1.
        bass += .017*(noise-bass)
        thud += .013*(bass-thud)
        airy += .49*(noise-airy)
        mid += .102*(noise-mid)
        wash += .0058*(thud-wash)
        air = .074*airy*math.exp(-22*t)+.03*(noise-airy)*math.exp(-49*t)
        body = (.34*mid*math.exp(-6.8*t)+2.25*(thud-wash)*math.exp(-1.78*t)
                *(.77+.22*math.cos(t*29)+.14*math.sin(t*61)))
        boom = .081*math.sin(2*math.pi*(48*t+1.42*(1-math.exp(-47*t))))*math.exp(-9*t)
        value = (air+body+boom)*min(1,t*480)*min(1,(2.45-t)*6)
        for offset, gain in delays:
            if i>offset:
                value += samples[i-offset]*gain
        samples.append(value)
    peak = max(map(abs,samples))
    output = io.BytesIO()
    with wave.open(output, 'wb') as fh:
        fh.setparams((1, 2, SAMPLE_RATE, len(samples), 'NONE', 'not compressed'))
        fh.writeframes(struct.pack('<%dh'%len(samples), *(int(27100*v/peak) for v in samples)))
    return output.getvalue()


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Compare in memory without writing.')
    args = parser.parse_args()
    data = render()
    if args.check:
        if TARGET.read_bytes() != data:
            raise SystemExit('Thunder sample differs from the rendered waveform')
        print('THUNDER PASS: 44100 Hz PCM, 2.45 s, byte-for-byte match')
    else:
        TARGET.write_bytes(data)
