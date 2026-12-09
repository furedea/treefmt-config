#!/usr/bin/env bash
set -euo pipefail

greet() {
	local _name=$1
	echo "hello, ${_name}"
}

greet "${1:-world}"
