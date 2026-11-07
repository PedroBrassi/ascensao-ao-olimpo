import unittest

import bpy

from heroi.core.scene import build_scene


class TestScene(unittest.TestCase):
    def setUp(self):
        bpy.ops.mesh.primitive_cube_add()
        build_scene()

    def test_cena_vazia(self):
        self.assertEqual(len(bpy.data.objects), 0)

    def test_fundo_transparente(self):
        self.assertTrue(bpy.context.scene.render.film_transparent)

    def test_engine_eevee(self):
        self.assertIn(bpy.context.scene.render.engine,
                      {"BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"})


if __name__ == "__main__":
    unittest.main()
