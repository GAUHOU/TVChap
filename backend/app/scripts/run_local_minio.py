"""Start the local MinIO server using the backend's dotenv configuration."""

import os
import shutil
import sys
from pathlib import Path
from urllib.parse import urlsplit

from dotenv import dotenv_values


def main() -> None:
    if len(sys.argv) != 4:
        raise SystemExit("Usage: run_local_minio.py <backend.env> <minio-binary> <data-dir>")

    env_file = Path(sys.argv[1])
    binary = shutil.which(sys.argv[2]) or sys.argv[2]
    if not Path(binary).is_file() or not os.access(binary, os.X_OK):
        raise SystemExit("L’exécutable MinIO configuré est introuvable ou non exécutable.")
    config = dotenv_values(env_file)
    data_dir = Path(config.get("MINIO_DATA_DIR") or sys.argv[3]).expanduser()

    endpoint = urlsplit(config.get("MINIO_ENDPOINT") or "http://127.0.0.1:9000")
    if endpoint.scheme not in {"http", "https"} or not endpoint.hostname:
        raise SystemExit("MINIO_ENDPOINT doit être une URL HTTP ou HTTPS valide.")
    if endpoint.hostname not in {"127.0.0.1", "localhost"}:
        raise SystemExit("Le démarrage local exige MINIO_ENDPOINT sur 127.0.0.1 ou localhost.")

    access_key = config.get("MINIO_ACCESS_KEY") or ""
    secret_key = config.get("MINIO_SECRET_KEY") or ""
    if not access_key or not secret_key:
        raise SystemExit("Configurez MINIO_ACCESS_KEY et MINIO_SECRET_KEY dans backend/.env.")

    port = endpoint.port or (443 if endpoint.scheme == "https" else 9000)
    api_address = f"{endpoint.hostname}:{port}"
    console_port = int(config.get("MINIO_CONSOLE_PORT") or "9001")
    data_dir.mkdir(parents=True, exist_ok=True)

    environment = os.environ.copy()
    environment["MINIO_ROOT_USER"] = access_key
    environment["MINIO_ROOT_PASSWORD"] = secret_key
    os.execve(
        binary,
        [binary, "server", str(data_dir), "--address", api_address, "--console-address", f"127.0.0.1:{console_port}"],
        environment,
    )


if __name__ == "__main__":
    main()
