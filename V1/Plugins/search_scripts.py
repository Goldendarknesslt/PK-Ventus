import zlib
import re

with open("Data/Scripts.rxdata", "rb") as f:
    data = f.read()

# RMXP Scripts.rxdata format is a Marshal array of [id, name, deflated_code]
# Let's search for BACKSPRITESCALE in the file.
# Since we just want to search the decompressed scripts:
# RPG Maker XP Marshal format structure:
# The file starts with marshal header. We can find deflated streams (78 9C or similar) and inflate them,
# or we can parse the Marshal structure properly.
# Let's write a small Python parser for Ruby Marshal.
# Ruby Marshal format:
# Array starts with '[' (0x5B), followed by number of elements.
# Each element is an Array of [int, string, string].
# Let's just find all zlib streams (starting with 78 9C or 78 01 or 78 5E) and decompress them, then search!

matches = re.finditer(b'\x78\x9c', data)
for m in matches:
    start = m.start()
    try:
        decompressed = zlib.decompress(data[start:])
        if b"BACKSPRITESCALE" in decompressed:
            print("Found in stream at offset", start)
            lines = decompressed.decode("utf-8", errors="ignore").splitlines()
            for idx, line in enumerate(lines):
                if "BACKSPRITESCALE" in line:
                    print(f"Line {idx+1}: {line}")
    except Exception as e:
        pass
