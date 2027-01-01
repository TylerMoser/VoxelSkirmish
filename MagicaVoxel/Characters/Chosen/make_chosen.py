"""Sixty Chosen to choose from, the only one of the Dark Ones their god has changed: each was a man once, and it shows, and is not one now.

1 to 20 were the Cultist (21B in ../Cultists; from_cultist.py), 21 to 40 the Legionnaire (3B in ../Legionnaires; from_legionnaire.py), and
41 to 60 are new (original.py). What they are made from is corrupt.py's. None has any gold: the user keeps it for the Lord.

    python make_chosen.py <folder> [numbers]

Writes into the folder, for each, Chosen<n>.vox, .json and .lay, as ../Infantry/make_infantry.py does.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import from_cultist  # noqa: E402
import from_legionnaire  # noqa: E402
import original  # noqa: E402
from corrupt import human  # noqa: E402

CHOSEN = from_cultist.CHOSEN + from_legionnaire.CHOSEN + original.CHOSEN


if __name__ == '__main__':
    human.write_all(CHOSEN, 'Chosen', __doc__)
