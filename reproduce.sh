#!/usr/bin/env bash
# One-command reproduction: ./reproduce.sh <chi> [outdir]
# Example: ./reproduce.sh 64        (minutes on a laptop; compare with the reviewer's chi=64 value in README)
#          ./reproduce.sh 1024      (about 9 days and about 510 GB of RAM on a 120-vCPU AMD EPYC 7H12; see README)
# Pins: Julia 1.13.1, TensorNetworkQuantumSimulator.jl @ ecbd5e7, tracker @ 1db844f, circuit sha256 597fd674...
set -euo pipefail
CHI="${1:?usage: ./reproduce.sh <chi> [outdir]}"
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="${2:-$HERE/out_chi$CHI}"
cd "$HERE"
JULIA_PIN=1.13.1
TNQS_PIN=ecbd5e768e2cf269bf70e4358082976b70eaf4c4
TRACKER_PIN=1db844f1540a198c5620af49247e09fc28e7f61b
CIRC_SHA=597fd6743a87727e8d59911b68084b0f2241ccd4528d1261a33a1387b5e08851
MANIFEST_SHA=$(sha256sum env/Manifest.toml | cut -d' ' -f1)

if ! command -v juliaup >/dev/null 2>&1; then
  curl -fsSL https://install.julialang.org | sh -s -- --yes --default-channel "$JULIA_PIN"
  export PATH="$HOME/.juliaup/bin:$PATH"
fi
juliaup add "$JULIA_PIN" >/dev/null 2>&1 || true
JL=(julia "+$JULIA_PIN")
[ "$("${JL[@]}" -e 'print(VERSION)')" = "$JULIA_PIN" ] || { echo "PIN_FAIL julia"; exit 8; }

[ -d TNQS ] || git clone -q https://github.com/JoeyT1994/TensorNetworkQuantumSimulator.jl.git TNQS
(cd TNQS && git checkout -q "$TNQS_PIN")
[ "$(cd TNQS && git rev-parse HEAD)" = "$TNQS_PIN" ] || { echo "PIN_FAIL TNQS"; exit 8; }
[ -d tracker ] || git clone -q https://github.com/quantum-advantage-tracker/quantum-advantage-tracker.github.io.git tracker
(cd tracker && git checkout -q "$TRACKER_PIN")
CIRC=tracker/data/observable-estimations/circuit-models/floquet_mixed_field_ising/floquet_mixed_field_ising_mag_51qx16c.qasm
echo "$CIRC_SHA  $CIRC" | sha256sum -c || { echo "PIN_FAIL circuit"; exit 8; }

"${JL[@]}" --project=env -e 'using Pkg; Pkg.instantiate(); Pkg.precompile()'
echo "$MANIFEST_SHA  env/Manifest.toml" | sha256sum -c || { echo "PIN_FAIL Manifest changed by instantiate"; exit 8; }

mkdir -p "$OUT"
"${JL[@]}" --project=env -e 'using LinearAlgebra; println("VERSION=", VERSION, " threads=", Threads.nthreads(), " BLAS=", BLAS.get_config())' | tee "$OUT/env.txt"
TIMER=(); [ -x /usr/bin/time ] && TIMER=(/usr/bin/time -v)
set -o pipefail
"${TIMER[@]}" "${JL[@]}" --project=env run_chi.jl "$CHI" "$CIRC" data/fmfi51_pairs_1db844f.json "$OUT" 2>&1 | tee "$OUT/run.log"
echo "Result: $OUT/chi${CHI}_result.json"; cat "$OUT/chi${CHI}_result.json"; echo
