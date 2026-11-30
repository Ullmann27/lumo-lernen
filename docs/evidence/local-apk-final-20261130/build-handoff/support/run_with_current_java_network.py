#!/usr/bin/env python3
"""Run an existing build command with the runtime's current supplied proxy."""
from __future__ import annotations

import os
from pathlib import Path
import shlex
import subprocess
import sys
from urllib.parse import urlsplit


def main() -> int:
    if len(sys.argv) < 2:
        raise SystemExit("Provide the existing command and its arguments")
    environment = dict(os.environ)
    proxy = urlsplit(environment["HTTPS_PROXY"])
    if proxy.scheme != "http" or not proxy.hostname or not proxy.port:
        raise SystemExit("The current runtime HTTP proxy is missing or malformed")
    if proxy.username is not None or proxy.password is not None:
        raise SystemExit("This build helper does not handle proxy credentials")
    truststore = Path(environment["LUMO_JAVA_TRUSTSTORE"])
    if not truststore.is_file():
        raise SystemExit("The verified private Java truststore is absent")
    selected = {
        "http.proxyHost": proxy.hostname,
        "http.proxyPort": str(proxy.port),
        "https.proxyHost": proxy.hostname,
        "https.proxyPort": str(proxy.port),
        "java.net.preferIPv4Stack": "true",
        "javax.net.ssl.trustStore": str(truststore),
    }
    for name in ("JAVA_TOOL_OPTIONS", "GRADLE_OPTS"):
        existing = shlex.split(environment.get(name, ""))
        kept = [argument for argument in existing
                if not (argument.startswith("-D")
                        and argument[2:].partition("=")[0] in selected)]
        kept.extend(f"-D{key}={value}" for key, value in selected.items())
        environment[name] = shlex.join(kept)
    return subprocess.run(sys.argv[1:], env=environment, check=False).returncode


if __name__ == "__main__":
    raise SystemExit(main())
