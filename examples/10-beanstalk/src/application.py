"""Minimal web app. Beanstalk runs the "application" object in application.py.

To use Flask or similar, list it in a requirements.txt next to this file and name
the app object "application".
"""

import os
import socket


def application(environ, start_response):
    greeting = os.environ.get("GREETING", "Hello")
    body = f"{greeting}, server {socket.gethostname()}\n".encode()

    start_response(
        "200 OK",
        [("Content-Type", "text/plain; charset=utf-8"), ("Content-Length", str(len(body)))],
    )
    return [body]
