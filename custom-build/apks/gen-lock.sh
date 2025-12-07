#!/bin/bash
# Script to generate gradle.lock for fossify-calendar
cd "$(dirname "$0")/fossify-calendar/src"
gradle2nix -t assembleFossRelease
