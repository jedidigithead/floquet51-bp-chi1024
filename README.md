# Floquet 51-qubit, 16-cycle magnetization: BP-PEPS bond-dimension ladder to χ = 1024

This repo is a classical tensor-network run on the quantum advantage tracker circuit `floquet_mixed_field_ising_mag_51qx16c` (tracker commit `1db844f`, circuit sha256 `597fd674…`). It uses the same public code and settings as the reviewer's script in tracker issue #172 and the quantum team's bond-dimension-700 run in #173. It adds one rung that had not been run: χ = 1024.

**Result: not converged.** M(1024) = 0.4255365. The change from χ = 700 is −0.0161. That is above the 0.010 convergence threshold we fixed before running, so no converged value is claimed.

## Results

ComplexF32, CPU, `maxdim = χ`, `cutoff = 1e-12`, `normalize_tensors = true`. $M = \frac{1}{N}\sum_i \langle Z_i\rangle$ after 16 cycles. ZZ values average $\langle Z_i Z_j\rangle$ over the tracker README pair lists at distance 2 (71 pairs) and distance 3 (86 pairs), measured on the same final state.

| χ | M | ZZ_d2 | ZZ_d3 | Fidelity product | Evolution time | Peak RSS | Machine |
|---|---|---|---|---|---|---|---|
| 512 | 0.45640168 | not measured | not measured | 0.69105395 | 33,327 s | 65.9 GB | 30 vCPU (5.7 effective cores) |
| 700 | 0.44166884 | 0.30673432 | 0.25166795 | 0.76294177 | 169,354 s (47.0 h) | 164.3 GB | Xeon 8480+, 26 vCPU (5.9 effective) |
| 1024 | 0.42553650 | 0.29393510 | 0.23751487 | 0.84414153 | 794,805 s (220.8 h) | 508.8 GB | AMD EPYC 7H12, 120 vCPU (11.7 effective) |

Raw outputs are in `results/chi512_cpu/`, `results/chi700/` and `results/chi1024/` (`run.log`, per-minute `mem.log`, result JSON). Checksums are in `SHA256SUMS`.

**Checks against published values**
- χ = 512 vs the reviewer's A100 table (#172), M = 0.45649943: difference −9.8e-5.
- χ = 700 vs the quantum team's χ = 700 value (#166), M = 0.4417984: difference −1.3e-4.
- Fidelity at χ = 1024 vs the quantum team's extrapolation (#173), "about 0.83 at BD = 1024": we get 0.844.

## Convergence rule and error bar (fixed before the χ = 700 and χ = 1024 runs)

- **Converged** only if $|M(\chi_{\max}) - M(\chi_{\rm prev})| < 0.010$, half the hardware error-bar half-width.
  - Here $|M(1024) - M(700)| = 0.0161$, so the result is **not converged**.
- **Error-bar half-width** $= \max\big(|M(\chi_{\max}) - M(\chi_{\rm prev})|,\ |M(\chi_{\max}) - M_{\rm lin}|\big)$.
  - $M_{\rm lin}$ is the 1/χ → 0 intercept of the least-squares line in 1/χ through the three rungs.
  - Here the slope is 31.51 and $M_{\rm lin}$ = 0.39542. The residuals are −5.7e-4, +1.2e-3 and −6.6e-4.
  - **Half-width 0.0301**, giving M = 0.4255 ± 0.0301 = [0.3954, 0.4557].
  - This is an extrapolation-based bar, not a converged value.
- **ZZ:** the same three-rung rule cannot be applied, because ZZ was not measured at χ = 512. The half-width is at least the top-two-rung difference: 0.0128 (ZZ_d2) and 0.0142 (ZZ_d3).

## Known limitations

- No second, independent method was run, so no converged value is claimed.
- TNQS logged 8 belief-propagation non-convergence warnings during the χ = 1024 evolution and 11 at χ = 700. Their effect on M was not measured.
- Timings come from different machines and core counts, so they do not give a clean time-scaling exponent.
  - Memory does scale cleanly: peak RSS grows as χ^2.95 (512 → 1024) and χ^2.97 (700 → 1024).
  - The quantum team estimated 864 GB at χ = 1024 (#173). We measured 508.8 GB.

## Reproduce

```bash
./reproduce.sh 64      # minutes; compare with the reviewer's χ = 64 value, M = 0.5620687 (#172)
./reproduce.sh 1024    # about 9 days and about 510 GB of RAM on 120 vCPUs
```

**Reproduction check.** A fresh clone of this repo ran `./reproduce.sh 64` on a 2-vCPU Linux machine with no warnings. It gave M = 0.56207323 and a fidelity product of 0.27864986 in 110 s of evolution, against the reviewer's χ = 64 values of 0.5620687 and 0.27863917 (#172). The output is in `results/chi64_reproduce_check/`.

`reproduce.sh` does the following:
- installs Julia 1.13.1 through juliaup;
- clones TensorNetworkQuantumSimulator.jl at `ecbd5e7` and the tracker at `1db844f`;
- checks the circuit sha256;
- instantiates `env/` without re-resolving and checks that the Manifest is unchanged;
- runs `run_chi.jl`.

**Files**
- `env/Manifest.toml` is the as-run Manifest (`results/Manifest_as_run.toml`, sha256 `3fe7e297…`). Two lines differ, and no package or version changes:
  - the local TNQS path is relative (`../TNQS`) instead of the original machine's absolute path;
  - `project_hash` is recomputed by Pkg for that relative `[sources]` path in `env/Project.toml`.
- `run_chi.jl` is `results/as_run_scripts/c1024_cpu.jl`. Only χ, the input paths and the output directory differ, and they are passed as arguments. The as-run scripts for all three rungs are kept verbatim in `results/as_run_scripts/`.
- `data/fmfi51_pairs_1db844f.json` holds the ZZ pair lists, transcribed from the tracker README at `1db844f`.

## Credits

- The simulation code is Joseph Tindall's TensorNetworkQuantumSimulator.jl (MIT). The run script is his reviewer script from tracker issue #172, with only the changes listed above.
- The circuit is from the quantum advantage tracker (Apache-2.0).

## License

The files in this repo are under the MIT License (`LICENSE`). TensorNetworkQuantumSimulator.jl and the tracker circuit are fetched by `reproduce.sh` and keep their own licenses.

## Author

Christopher Moore, Quantum Telemarketing, LLC.

Perplexity Computer (Claude Opus 5.5) helped with this work: run orchestration, scoring and drafting.
