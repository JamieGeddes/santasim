"""Build models and export them to assets/models/custom.

blender --background --factory-startup --python tools/blender/build_all.py [-- santa sleigh ...]
"""
import importlib
import os
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lib  # noqa: E402

models = {}
for module in ("presents", "sleigh", "humanoids", "reindeer", "village", "coast", "goose"):
    if os.path.exists(os.path.join(HERE, module + ".py")):
        models.update(importlib.import_module(module).MODELS)
wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for name in wanted or models:
    lib.reset()
    models[name]()
    lib.export(name)
