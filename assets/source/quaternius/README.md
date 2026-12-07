# Quaternius: Universal Animation Library 1 and 2 (Standard)

The people's moves come from these two free packs by Quaternius (https://quaternius.com), licensed CC0 (public
domain, see `License.txt`): `UAL1_Standard.glb` and `UAL2_Standard.glb`, the "Unreal-Godot" files without root motion
from https://quaternius.itch.io/universal-animation-library and
https://quaternius.itch.io/universal-animation-library-2.

They are sources, not game files (`assets/source/.gdignore` keeps Godot from importing them). `tools/models/anims.py`
reads them, keeps the moves the pizzeria uses, and writes the shared library the game plays on every person
(`assets/models/fp-people-anims.gltf`) and the skeleton the people are built on (`tools/models/ual_rest.json`).
