#!/bin/sh

echo "Current PID=$$"

if [ "$$" -eq 1 ]; then
    echo "PID1_OK"
    exit 0
else
    echo "NOT_PID1"
    exit 42
fi
