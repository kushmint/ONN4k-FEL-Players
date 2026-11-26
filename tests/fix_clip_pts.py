#!/usr/bin/env python3
"""Rebuild a test clip whose video packets carry decode-order timestamps.

Takes the video packets (payload, codec parameters incl. the DV config record)
from BROKEN and the pts/dts/duration of each video packet, plus all audio, from
ORIG (the source remux the clip was made from, same number of video packets in
the same decode order). Writes OUT.

  fix_clip_pts.py ORIG BROKEN OUT        (needs PyAV: pip install av)
"""
import sys
import av


def main(orig_path, broken_path, out_path):
    orig = av.open(orig_path)
    broken = av.open(broken_path)
    ov = orig.streams.video[0]
    bv = broken.streams.video[0]

    times = [(p.pts, p.dts, p.duration, p.is_keyframe)
             for p in orig.demux(ov) if p.size]
    orig.seek(0)

    out = av.open(out_path, "w", format="matroska")
    vs = out.add_stream_from_template(bv)
    vs.time_base = ov.time_base
    audio = {s.index: out.add_stream_from_template(s) for s in orig.streams.audio}

    i = 0
    for p in broken.demux(bv):
        if not p.size:
            continue
        if i >= len(times):
            sys.exit("BROKEN has more video packets than ORIG")
        pts, dts, dur, key = times[i]
        if bool(p.is_keyframe) != bool(key):
            sys.exit(f"keyframe mismatch at packet {i}: streams are not aligned")
        p.pts, p.dts, p.duration = pts, dts, dur
        p.time_base = ov.time_base
        p.stream = vs
        out.mux(p)
        i += 1
    if i != len(times):
        sys.exit(f"packet count differs: ORIG {len(times)}, BROKEN {i}")

    for p in orig.demux(*orig.streams.audio):
        if not p.size:
            continue
        p.stream = audio[p.stream.index]
        out.mux(p)

    out.close()
    print(f"{out_path}: {i} video packets retimed, audio from {orig_path}")


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    main(*sys.argv[1:])
