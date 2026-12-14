"""
Seven Seals Online Server — Verified SQLite Backup Restoration Utility (M8)
Usage: python3 restore_db.py <backup_file_path> [target_db_path]
"""
from __future__ import annotations

import os
import shutil
import sqlite3
import sys

from config import CONFIG


def verify_sqlite_file(path: str) -> bool:
    if not os.path.exists(path) or os.path.getsize(path) == 0:
        return False
    conn = sqlite3.connect(path)
    try:
        row = conn.execute("PRAGMA integrity_check").fetchone()
        return bool(row and str(row[0]).lower() == "ok")
    finally:
        conn.close()


def restore_backup(backup_path: str, target_db_path: str) -> str:
    if not verify_sqlite_file(backup_path):
        raise RuntimeError(f"Backup file failed integrity check: {backup_path}")

    parent = os.path.dirname(os.path.abspath(target_db_path))
    if parent:
        os.makedirs(parent, exist_ok=True)

    # Remove stale WAL/SHM sidecars before atomic replacement
    for suffix in ("-wal", "-shm"):
        sidecar = target_db_path + suffix
        if os.path.exists(sidecar):
            os.remove(sidecar)

    tmp_target = target_db_path + ".restoring"
    shutil.copy2(backup_path, tmp_target)
    if not verify_sqlite_file(tmp_target):
        os.remove(tmp_target)
        raise RuntimeError("Restored copy failed integrity verification.")
    os.replace(tmp_target, target_db_path)
    return target_db_path


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: python3 restore_db.py <backup_file_path> [target_db_path]")
        return 2
    backup_path = sys.argv[1]
    target_path = sys.argv[2] if len(sys.argv) >= 3 else CONFIG.db_path
    out = restore_backup(backup_path, target_path)
    print(f"Restore verified and completed: {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
