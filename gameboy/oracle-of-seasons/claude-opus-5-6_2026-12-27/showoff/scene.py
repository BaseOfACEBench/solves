"""The button masks of the show-off scene, from the first payload byte to the end of the video.

    from scene import masks, SUBTITLES, payload
    masks(end=...)  -> list of button masks, one per frame

The payload is typed one byte per frame (the byte IS the mask).  After that the only inputs are A presses that turn the
pages of the text boxes.  Every press falls in the middle of a wait of 45 frames or more, so a frame of drift is harmless."""
import json, os
HERE = os.path.dirname(os.path.abspath(__file__))
A = 1 << 4
payload = open(HERE + '/scene.bin', 'rb').read()
_t = json.load(open(HERE + '/timing.json'))      # measured in a preview run: frames after the last payload byte
PRESSES, END = _t['presses'], _t['end']
def masks():
    out = list(payload) + [0] * END
    for f in PRESSES:
        out[len(payload) + f] = out[len(payload) + f + 1] = A
    return out
_n = len(payload)
_s = lambda snd, k=0: [f for f, v in _t['sounds'] if v == snd][k]       # when the scene plays a sound
_beats = [(0, "Our code restarts the game at Holly's house"),
          (_s('b3'), "Someone is in the chimney"),
          (_s('f0', 1), "Holly has a job for the General of Darkness"),
          (_s('0a'), "General Onox clears the walkway"),
          (_s('5c'), "The seasons have been cast into chaos"),
          (_s('0a', 1), "General Onox clears the walkway"),
          (_s('5c', 4), "The seasons have been cast into chaos"),
          (_s('2a'), "The credits roll")]
# (first frame counted from the first payload byte, frames, message); add the frame of the first payload byte
SUBTITLES = [(_n + f, (_beats[i+1][0] if i + 1 < len(_beats) else END) - f, m) for i, (f, m) in enumerate(_beats)]
