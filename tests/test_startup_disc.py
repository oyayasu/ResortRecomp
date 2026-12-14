"""Exercise disc_open with synthetic metadata. No disc image or generated game code required."""
import pathlib
import struct
import subprocess
import tempfile
import unittest

SRC = pathlib.Path(__file__).resolve().parents[1] / "native" / "src"


class DiscStartup(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        tmp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(tmp.cleanup)
        root = pathlib.Path(tmp.name)
        cls.exe = root / "test-disc"
        (root / "generated.h").write_text("""
#include <stdint.h>
typedef uint8_t u8;
typedef uint32_t u32;
typedef int32_t s32;
typedef uint64_t u64;
typedef struct CPUState CPUState;
""")
        (root / "test.c").write_text("""
#include "host.h"
#include <stdarg.h>
FILE* report;
void startup_log(const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    vfprintf(stderr, fmt, args);
    va_end(args);
}
const char* mods_disc_file(const char* path, u32* size) { return NULL; }
u64 load_be(const u8* p, u32 n) {
    u64 value = 0;
    while (n--) value = value * 256 + *p++;
    return value;
}
void store_be(u8* p, u64 value, u32 size) { }
int main(int argc, char** argv) { report = stdout; return !disc_open(argv[1]); }
""")
        subprocess.run(["cc", "-D_fseeki64=fseek", "-I", str(root), "-I", str(SRC),
                        str(root / "test.c"), str(SRC / "disc.c"), "-o", str(cls.exe)], check=True)

    def setUp(self):
        tmp = tempfile.TemporaryDirectory(prefix="disc test ")
        self.addCleanup(tmp.cleanup)
        self.root = pathlib.Path(tmp.name)
        self.sys = self.root / "sys"
        self.sys.mkdir()
        (self.root / "files").mkdir()
        (self.root / "tmd.bin").write_bytes(bytes(0x18c))
        (self.root / "ticket.bin").write_bytes(bytes(1))
        (self.sys / "boot.bin").write_bytes(b"RZTE01".ljust(0x440, b"\0"))
        (self.sys / "bi2.bin").write_bytes(bytes(0x2000))
        (self.sys / "apploader.img").write_bytes(bytes(16))
        (self.sys / "main.dol").write_bytes(bytes(0x100))
        self.table = struct.pack(">6I", 1 << 24, 0, 2, 0, 0x10000, 1) + b"one\0"
        (self.sys / "fst.bin").write_bytes(self.table)
        (self.root / "files" / "one").write_bytes(bytes(1))

    def check_disc(self, expected, message):
        result = subprocess.run([self.exe, self.root], capture_output=True, text=True)
        self.assertEqual(result.returncode, expected, result.stderr)
        self.assertIn(message, result.stdout + result.stderr)

    def test_valid(self):
        self.check_disc(0, "0 missing")

    def test_missing_piece(self):
        (self.root / "files" / "one").unlink()
        self.check_disc(1, "missing piece")

    def test_invalid_tables(self):
        for data in (self.table[:-1], self.table[:8] + bytes.fromhex("ffffffff"),
                     self.table[:12] + bytes.fromhex("00ffffff") + self.table[16:]):
            with self.subTest(data=data):
                (self.sys / "fst.bin").write_bytes(data)
                self.check_disc(1, "invalid or unsupported")

    def test_metadata(self):
        (self.root / "tmd.bin").write_bytes(bytes(4))
        self.check_disc(1, "invalid disc metadata")

    def test_missing_dol(self):
        (self.sys / "main.dol").unlink()
        self.check_disc(1, "disc open sys/main.dol failed")


if __name__ == "__main__":
    unittest.main()
