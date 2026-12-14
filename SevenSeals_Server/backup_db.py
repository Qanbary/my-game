"""
Seven Seals Online Server — Safe Online SQLite Backup Utility
Usage: python3 backup_db.py
"""
from __future__ import annotations

import datetime
import os
import sys

from config import CONFIG
from database import Database


def main() -> int:
    stamp = datetime.datetime.utcnow().strftime("%Y%m%d_%H%M%S")
    out_dir = os.environ.get("SSNE_BACKUP_DIR", "backups")
    dest = os.path.join(out_dir, f"seven_seals_online_{stamp}.db")
    db = Database(CONFIG.db_path)
    try:
        db.backup_to(dest)
    finally:
        db.close()
    print(f"Backup completed: {dest}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
