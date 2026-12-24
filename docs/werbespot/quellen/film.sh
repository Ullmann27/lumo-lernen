#!/bin/bash
# film.sh name args…
cd ARBEITSORDNER/run; n=$1; shift
timeout ${T:-1700} ./g.sh --path play --rendering-method mobile --resolution ${RES:-1920x1080} --script ARBEITSORDNER/run/probe/mv.gd -- out=ARBEITSORDNER/film/games/$n "$@" > logs/$n.txt 2>&1
