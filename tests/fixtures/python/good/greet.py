"""Greet someone."""

import sys


def greet(name: str) -> str:
    """Return a greeting for name."""
    return f"hello, {name}"


if __name__ == "__main__":
    print(greet(sys.argv[1]))
