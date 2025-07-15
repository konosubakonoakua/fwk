"""
Helper for FWK to get vunit
"""

import os
import vunit


def main():
    vunit_dir = os.path.dirname(vunit.__file__)
    print(f"{vunit_dir}")


if __name__ == "__main__":
    main()
