"""Unit tests for local analysis tooling in scripts/."""
import importlib.util
import os
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SCRIPTS = os.path.join(ROOT, "scripts")


def _load(name, filename):
    spec = importlib.util.spec_from_file_location(name, os.path.join(SCRIPTS, filename))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


nand_decode = _load("nand_decode", "nand-decode.py")
decode_gatt = _load("decode_gatt", "decode_gatt.py")


class TestNandDecode(unittest.TestCase):
    def test_selftest_and_extract(self):
        proc = subprocess.run(
            [sys.executable, os.path.join(SCRIPTS, "nand-decode.py"), "selftest"],
            capture_output=True, text=True, check=True,
        )
        self.assertIn("selftest: OK", proc.stdout)

        page, oob = 2048, 128
        sq = b"hsqs" + b"\x00" * 4096
        pad_sq = sq + b"\xff" * ((page - (len(sq) % page)) % page)
        uimg = b"\x27\x05\x19\x56" + b"Linux version 3.8.13-test " + b"\x00" * 4096
        pad_uimg = uimg + b"\xff" * ((page - (len(uimg) % page)) % page)
        raw = pad_sq + pad_uimg
        swapped_pages = b"".join(
            nand_decode.apply_swap(raw[i:i + page], True) + b"\xff" * oob
            for i in range(0, len(raw), page)
        )
        with tempfile.TemporaryDirectory() as td:
            dump = os.path.join(td, "dump.bin")
            outdir = os.path.join(td, "parts")
            with open(dump, "wb") as f:
                f.write(swapped_pages)
            proc = subprocess.run(
                [sys.executable, os.path.join(SCRIPTS, "nand-decode.py"),
                 "extract", dump, "--page", "2048", "--oob", "128", "--swap-nibbles",
                 "--out", outdir, "--min-size", "2048"],
                capture_output=True, text=True, check=True,
            )
            self.assertIn("2 region(s) written", proc.stdout)
            files = sorted(os.listdir(outdir))
            self.assertEqual(len(files), 2)
            with open(os.path.join(outdir, files[0]), "rb") as f:
                self.assertEqual(f.read(4), b"hsqs")
            with open(os.path.join(outdir, files[1]), "rb") as f:
                self.assertEqual(f.read(4), b"\x27\x05\x19\x56")


class TestDecodeGatt(unittest.TestCase):
    def test_reproduces_archived_gatt_decoded(self):
        dump = os.path.join("evidence", "20261026-104934-ble-setup-dump.json")
        expected_path = os.path.join(ROOT, "evidence", "20261026-111855-gatt-decoded.txt")
        proc = subprocess.run(
            [sys.executable, os.path.join(SCRIPTS, "decode_gatt.py"), dump],
            cwd=ROOT,
            capture_output=True, check=True,
        )
        with open(expected_path, "rb") as f:
            self.assertEqual(proc.stdout, f.read())


if __name__ == "__main__":
    unittest.main()
