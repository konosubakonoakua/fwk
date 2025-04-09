"""
Python wrapper for FWK make file
"""

import os
import sys
import subprocess


def main():
    file_dir = os.path.dirname(__file__)
    makefile_path = os.path.join(file_dir, "..", "Makefile")
    process = subprocess.Popen(
        ["make -f " + makefile_path + " " + " ".join(sys.argv[1:])],
        shell=True, stdout=subprocess.PIPE)
    for c in iter(lambda: process.stdout.read(1), b""):
        sys.stdout.buffer.write(c)


if __name__ == "__main__":
    main()
