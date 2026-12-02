"""Pixels of a cubemap plate for lua\\formats\\cubemap_plate.lua, much faster than from MAXScript."""
import struct

from .qt import QtGui


def write(image_path, out_path):
    """Writes "cubemapPlate" v1: width, height and RGB from the top row. False if Qt can't read it."""
    image = QtGui.QImage(image_path)
    if image.isNull():
        return False
    image = image.convertToFormat(QtGui.QImage.Format_ARGB32)
    width, height = image.width(), image.height()
    # 32-bit rows have no padding; in memory each pixel is B, G, R, A
    bgra = bytes(image.constBits())
    rgb = bytearray(width * height * 3)
    rgb[0::3], rgb[1::3], rgb[2::3] = bgra[2::4], bgra[1::4], bgra[0::4]
    with open(out_path, "wb") as f:
        f.write(b"cubemapPlate\0" + struct.pack("<iii", 1, width, height))
        f.write(rgb)
    return True
