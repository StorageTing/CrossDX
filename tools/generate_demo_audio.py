"""生成 CrossDX 可玩原型使用的示例节拍音频。"""

import math
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 44100
DURATION = 30.0
BPM = 120.0
BEAT = 60.0 / BPM
OUTPUT = Path(__file__).resolve().parents[1] / "resources" / "audio" / "demo.wav"


def render() -> None:
    total = int(SAMPLE_RATE * DURATION)
    samples = []
    beat_index = 1
    next_beat = BEAT

    for i in range(total):
        t = i / SAMPLE_RATE
        value = 0.0

        if t >= next_beat:
            beat_index += 1
            next_beat = beat_index * BEAT

        since_beat = t - (beat_index - 1) * BEAT
        if 0.0 <= since_beat < 0.08:
            env = 1.0 - since_beat / 0.08
            freq = 880.0 if beat_index % 4 else 1320.0
            value += 0.22 * env * math.sin(2 * math.pi * freq * since_beat)
            value += 0.18 * env * math.sin(2 * math.pi * 120.0 * since_beat)

        samples.append(max(-1.0, min(1.0, value)))

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUTPUT), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        frames = b"".join(struct.pack("<h", int(s * 32767)) for s in samples)
        wav.writeframes(frames)

    print(f"Wrote {OUTPUT} ({DURATION:.1f}s, {BPM:.0f} BPM)")


if __name__ == "__main__":
    render()
