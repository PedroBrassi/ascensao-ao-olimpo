import unittest

import bpy

from heroi.config import HeroConfig
from heroi.core.scene import build_scene
from heroi.character.body import create_body


class TestBody(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        build_scene()
        cls.obj = create_body()
        dg = bpy.context.evaluated_depsgraph_get()
        cls.malha = cls.obj.evaluated_get(dg).data
        cls.xs = [v.co.x for v in cls.malha.vertices]
        cls.zs = [v.co.z for v in cls.malha.vertices]

    def test_objeto_unico(self):
        self.assertEqual([o.name for o in bpy.data.objects], ["HeroBody"])

    def test_ordem_modificadores(self):
        self.assertEqual([m.type for m in self.obj.modifiers],
                         ["MIRROR", "SKIN", "SUBSURF"])

    def test_malha_gerada(self):
        self.assertGreater(len(self.malha.vertices), 500)

    def test_simetria(self):
        self.assertAlmostEqual(min(self.xs), -max(self.xs), places=3)

    def test_altura(self):
        self.assertAlmostEqual(max(self.zs) - min(self.zs),
                               HeroConfig.HEIGHT, delta=0.08)

    def test_pes_no_chao(self):
        self.assertAlmostEqual(min(self.zs), 0.0, delta=0.03)


if __name__ == "__main__":
    unittest.main()
