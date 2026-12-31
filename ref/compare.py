"""Run inside the reference folder, next to the Godot project folder, with Python 3 and Godot on PATH."""
from pathlib import Path
from random import Random
from tempfile import TemporaryDirectory
import json
import subprocess
from player import Ai

root = Path(__file__).resolve().parent
rng = Random(230)
runs = []
for n in (3, 4, 5):
    for k in range(12):
        ai = Ai((n,n))
        moves = list(range(len(ai.moves)))
        rng.shuffle(moves)
        state = []
        trial = []
        for m in moves:
            expected = [ai.score(state, e) if e not in state else -999 for e in ai.moves]
            trial.append([m, expected])
            state.append(ai.moves[m])
        runs.append([n, trial])
with TemporaryDirectory() as temp:
    file = Path(temp)/'states.json'
    file.write_text(json.dumps(runs))
    subprocess.run(['godot','--headless','--path',str(root.parent/'game'),'--script',str(root/'compare.gd'),'--',str(file)],check=True)
