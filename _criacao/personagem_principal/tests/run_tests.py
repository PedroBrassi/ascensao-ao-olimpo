"""Roda todos os tests/test_*.py dentro do Blender:

blender.exe -b --factory-startup --python-exit-code 1 -P tests/run_tests.py
"""
import sys
import unittest
from pathlib import Path

TESTS = Path(__file__).resolve().parent
ROOT = TESTS.parent
for p in (str(ROOT), str(TESTS)):
    if p not in sys.path:
        sys.path.insert(0, p)

suite = unittest.defaultTestLoader.discover(str(TESTS), pattern="test_*.py")
resultado = unittest.TextTestRunner(verbosity=2).run(suite)

if not resultado.wasSuccessful():
    raise SystemExit("Testes falharam")
