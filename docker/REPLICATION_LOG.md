---
venue: ICRA
year: 2024
repo: OpenCalib__LiDAR2INS
url: https://github.com/OpenCalib/LiDAR2INS
commit: 51661fa
paper: An Extrinsic Calibration Method between LiDAR and GNSS/INS for Autonomous Driving
languages: C++
ros: none
upstream_docker: none
replication_files: Dockerfile, docker/run_bundled_demo.sh, docker/run_boreas_demo.sh, docker/boreas_prepare.py, docker/boreas_trials.py, docker/tools/CMakeLists.txt, docker/tools/feature_check.cpp
base_image: ubuntu:18.04
gpu_required: "no"
data: bundled (5 of ~1000 authors' Pandar64 scans + full pose file); downloaded public Boreas boreas-2020-11-26-13-58 window (182 scans, ~0.75 GB download, 0.48 GB as PCD)
demo: "default: build check + BALM feature extraction on the 5 bundled scans; run_boreas_demo.sh: 5 perturbation trials (<=20 deg, <=0.5 m) of run_lidar2imu against the Boreas ground-truth extrinsic"
run_command: "docker build --build-arg JOBS=3 -t osrr/opencalib__lidar2ins:demo . && docker run --rm --cpus=3 -e NVIDIA_VISIBLE_DEVICES=void --user \"$(id -u):$(id -g)\" -v <data>:/data osrr/opencalib__lidar2ins:demo /opt/LiDAR2INS/docker/run_boreas_demo.sh"
result: partial
result_detail: "builds and runs; bundled scans: 5/5 feature extraction PASS but the authors' calibration sample needs ~1000 scans (Baidu Pan only); on public Boreas (city drive, 7.6 m/s) the calibration diverges in 5/5 trials: MAE roll/pitch/yaw 59.3/34.5/41.2 deg, tx/ty 70.5/60.9 m (rank-mapped intensities: 74.1/8.9/41.3 deg, 4.7/3.7 m) vs paper rough 0.04/0.10/0.13 deg, 0.017/0.015 m; criterion FAIL"
fixes: "Ubuntu 18.04 (PCL 1.8, Python 3.6, CMake 3.10); Pangolin v0.6 built from source only to satisfy find_package (unused); Release build (upstream default -O0); feature-check tool links PCL filters; Boreas converter: 128 beams -> 64 even beams for LIDAR_LASER_NUM 64, lidar_poses.csv Euler convention determined empirically (transposed RzRyRx)"
image_size: 4.85 GB
build_minutes: 9
work_minutes: 105
date: "2026-12-21"
---

## Summary

LiDAR2INS is the code of the ICRA 2024 paper by Yan et al. (arXiv 2209.07694): a three-stage LiDAR to GNSS/INS extrinsic calibration (1: rough calibration by BALM plane bundle adjustment over sliding windows; 2: octree occupancy refinement with de-skewing; 3: z-axis correction with surveyed fiducial points). The README states that stages 2 and 3 were removed from the release; only stage 1 (`run_lidar2imu`) is in the repository.

The code builds in Docker (Ubuntu 18.04, CPU only) and runs. The authors' sample calibration cannot be run: the repo bundles the full 1081-pose file but only 5 of the scans, and `Calibrator::Calibration` reads scans 43 to 940; the rest is on Baidu Pan (account needed, not used). The default demo therefore only checks the binary and runs the repository's feature extraction on the 5 bundled scans (PASS, 24k surface features per scan).

To run the calibration itself, I used a 100 s window of the public Boreas dataset (Velodyne Alpha Prime + Applanix POS LV, ground-truth extrinsic `T_applanix_lidar`), perturbed the ground truth by up to 20 deg / 0.5 m like the paper's convergence test, and checked whether `run_lidar2imu` recovers it. It does not: all 5 trials diverge (tens of degrees, metres), with the recorded intensities and with rank-mapped ones, and it also drifts away when started at the ground truth. The Boreas window is a fast city drive (7.6 m/s, 788 m), whereas the paper's protocol, and the authors' bundled pose file, is slow loops in a small area (2.3 m/s, 15 x 39 m, 296 deg of heading). So this failure says more about the change of data than about the paper's numbers. It is not a refutation, and the paper's Table II could not be checked. Result: **partial**.

## Repository

- Commit 51661fa. C++ with bundled Ceres (`ceres/`) and Eigen (`eigen3/`). Needs PCL, OpenCV, Boost, jsoncpp (static), and Pangolin (`find_package` only; no source file uses it).
- `src/run_lidar2imu.cpp`: `run_lidar2imu <pcd_dir>/ <poses.txt> <extrinsic.json>`. The JSON holds INS->LiDAR and is inverted (`run_lidar2imu.cpp:39`). The result is only printed (`refined T(imu 2 lidar)`, `calibration.cpp:226`).
- `src/calibration.cpp:76-180`: 20 rounds. Round i takes 10 scans starting at `N/2 - i*(N/40-1) - 1` with step `(N-a)/10-1`, which for N=1000 is 182 distinct scans between indices 43 and 940. Rounds 0-9 optimise rotation only on flat surface points (`optimizeDeltaTrans` method 4), and rounds 10-19 rotation + x/y translation on all surface points (method 2). tz is fixed in the code shown.
- `include/gen_BALM_feature.hpp`: LOAM-like curvature features per ring. It requires `ring` < 64 (`LIDAR_LASER_NUM`, line 26) and keeps feature points only if `intensity >= 35` (`INTENSITY_THRESHOLD`, line 29; used at lines 153, 217, 268).
- `data/`: `NovAtel-pose-lidar-time.txt` (1081 INS poses, relative to frame 0), `gnss-to-top_center_lidar-extrinsic.json`, and only 5 PCDs (`top_center_lidar/2021-10-26-16-21-29-{468..868}.pcd`, the first 5 frames, which the algorithm never reads).

## Steps

1. Read the README, sources and paper (arXiv v2 PDF). Target: Table II "Rough" row, because only stage 1 is released: MAE tx 0.01705, ty 0.01541, tz 0.35101 m; roll 0.03742, pitch 0.10124, yaw 0.13361 deg (30 own datasets, initial values within 20 deg / 0.5 m of the ground truth, Sec. IV-B).
2. Data: only 5 of the ~1000 scans are bundled, and the full set is on Baidu Pan (`pan.baidu.com`, extraction code in the README; downloading needs a Baidu account, so not attempted). I chose the public Boreas dataset (S3 bucket `boreas`, anonymous HTTPS, CC BY 4.0), which has a LiDAR, a GNSS/INS and a ground-truth LiDAR-INS extrinsic. Sequence boreas-2020-11-26-13-58, frames 200..1199 (the 1000-frame window with the most heading change: 103.7 s, path 788 m, heading range 254 deg).
3. **Pass criterion, written before the first calibration run:** 5 trials (seeds 1-5). Each starts from the ground truth perturbed by a random-axis rotation with angle U[0, 20] deg and a random-direction translation of length U[0, 0.5] m. PASS iff MAE roll, pitch, yaw <= 0.3 deg and MAE tx, ty <= 0.05 m. tz is reported only (the released stage does not optimise tz; the paper's rough tz MAE is 0.35 m). It was not changed afterwards.
4. Dockerfile. A first build on ubuntu:20.04 was dropped before compiling (PCL 1.10 needs C++14, CMakeLists forces `-std=c++11`). On ubuntu:18.04 the first build failed because CMake 3.10 has no `cmake -S/-B` (`CMake Error: The source directory "/tmp/Pangolin/build" does not exist.`), fixed with `mkdir build && cd build && cmake ..`. Then my helper tool failed to link (`undefined reference to pcl::VoxelGrid<pcl::PointXYZI>::applyFilter`), fixed by adding the PCL `filters` component. The upstream code compiled unchanged (only warnings inside Ceres). Builds used `make -j3` (`--build-arg JOBS=3`), and every container ran with `--cpus=3 -e NVIDIA_VISIBLE_DEVICES=void`.
5. Bundled demo (`run_bundled_demo.sh`, the image's default CMD, run as the non-root user `calib`): PASS. 5/5 bundled scans give about 24.1k surface, 1.85k flat and 2.9k corner features.
6. Boreas conversion (`boreas_prepare.py`). Only the 182 scans the algorithm reads are downloaded. The `.bin` scans (x, y, z, intensity, laser id, t) are converted to binary PCD with fields `x y z intensity ring timestamp`. Only the 64 even beams of the 128-beam sensor are kept (ring = id/2), because of `LIDAR_LASER_NUM 64`. INS poses = `T_enu_lidar * inv(T_applanix_lidar)`, written relative to frame 0 in the authors' pose format.
   - Euler convention of `lidar_poses.csv`: tested on two scans 0.3 s apart. Median nearest-neighbour distance was 0.08 m with R = (Rz(h) Ry(p) Rx(r))^T, against 0.51 m untransposed (other orders 0.13-0.50 m). The transposed form is used.
   - Consistency check of poses + ground-truth extrinsic on the first two scans of round 0 (indices 43, 67): median NN 0.212 m with the ground truth, 0.427 m with yaw +2 deg. With x +1 m it was 0.212 m: translation is weakly observable on that pair.
7. Intensity: in a bundled Pandar64 scan 83% of points have intensity >= 35 (10/50/90th percentiles 29/54/135). In a Boreas scan the percentiles are 0/4/17, so about 5% pass the hard-coded gate, and Boreas scans give only 3.3-5.0k surface features. As a secondary variant (`INTENSITY=rank`), intensities are replaced by 255 x rank within the scan, so about 86% pass: 36.8-47.1k surface features. The primary run uses the recorded intensities.
8. Development runs started from the ground truth itself (0 deg / 0 m perturbation). Recorded intensities drift to roll 33.5, pitch 3.4, yaw 10.6 deg, tx -8.7 m, ty 11.3 m. Rank intensities end at roll 0.30, pitch 0.10, yaw 1.16 deg, tx 1.6 m, ty 4.5 m. With recorded intensities, rounds 0-12 report zero gradient (`Iterations: 1`), then one round jumps by 20-75 deg.
9. Final runs with the rebuilt image: each variant ran twice, and the outputs were identical (deterministic).

## Result

Bundled demo (second of two identical runs):
```
[demo] pose file: 1081 poses; bundled scans: 5
[feature] /opt/LiDAR2INS/data/top_center_lidar/2021-10-26-16-21-29-468.pcd: points=80787 surf=24161 surf_flat=1831 corner=2901
...
[feature] 5/5 clouds with surface features
[demo] RESULT: PASS (build + feature extraction on bundled scans; calibration itself: see run_boreas_demo.sh)
```

Boreas, recorded intensities (primary; first of two identical runs):
```
[trial] seed 1 (2 s): init err rot 8.34 deg, trans 0.269 m -> final roll 71.4527 pitch 70.8410 yaw 63.5183 deg, tx -246.6364 ty -105.0081 tz 17.4948 m
[trial] seed 2 (2 s): init err rot 8.72 deg, trans 0.165 m -> final roll 3.2544 pitch -13.0483 yaw -10.0169 deg, tx 6.0042 ty -32.7936 tz 3.8266 m
[trial] seed 3 (2 s): init err rot 11.02 deg, trans 0.448 m -> final roll -19.0173 pitch -53.2051 yaw 4.1415 deg, tx -44.0115 ty -35.6702 tz -6.4786 m
[trial] seed 4 (3 s): init err rot 19.34 deg, trans 0.108 m -> final roll -128.3369 pitch -35.1568 yaw 128.0244 deg, tx -32.5107 ty -129.4235 tz -23.6692 m
[trial] seed 5 (2 s): init err rot 4.44 deg, trans 0.306 m -> final roll 74.4121 pitch 0.0845 yaw 0.1658 deg, tx 23.5576 ty -1.7033 tz -0.7443 m
[demo] RESULT: FAIL (5 trials; MAE roll 59.295 pitch 34.467 yaw 41.173 deg, tx 70.544 ty 60.920 tz 10.443 m)
```

Boreas, rank-mapped intensities (secondary; first of two identical runs):
```
[trial] seed 1 (16 s): ... final roll 63.0632 pitch -1.9474 yaw 10.0724 deg, tx 7.2575 ty 3.1802 tz -0.7546 m
[trial] seed 2 (17 s): ... final roll 64.3102 pitch 15.5108 yaw 7.1292 deg, tx 5.0591 ty 9.3470 tz -0.9873 m
[trial] seed 3 (17 s): ... final roll -32.9819 pitch 21.8663 yaw 95.6337 deg, tx 1.3048 ty -3.3654 tz 0.0861 m
[trial] seed 4 (16 s): ... final roll -33.6047 pitch 2.8426 yaw -1.4382 deg, tx 4.7055 ty -0.2699 tz -0.1755 m
[trial] seed 5 (18 s): ... final roll -176.4931 pitch -2.2351 yaw 92.2438 deg, tx -5.0754 ty -2.4947 tz 0.0643 m
[demo] RESULT: FAIL (5 trials; MAE roll 74.091 pitch 8.880 yaw 41.303 deg, tx 4.680 ty 3.731 tz 0.414 m)
```

| MAE | Paper Table II, rough (30 own datasets) | Ours, Boreas, recorded intensity | Ours, Boreas, rank intensity | Limit |
| --- | --- | --- | --- | --- |
| roll (deg) | 0.03742 | 59.295 | 74.091 | 0.3 |
| pitch (deg) | 0.10124 | 34.467 | 8.880 | 0.3 |
| yaw (deg) | 0.13361 | 41.173 | 41.303 | 0.3 |
| tx (m) | 0.01705 | 70.544 | 4.680 | 0.05 |
| ty (m) | 0.01541 | 60.920 | 3.731 | 0.05 |
| tz (m) | 0.35101 | 10.443 | 0.414 | - |

Runtime per calibration on 3 CPUs: 2-3 s (recorded intensities, few features) and 16-18 s (rank intensities). The paper reports about 15 s for the rough stage on an i7-8700.

## How to reproduce

```bash
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/OpenCalib__LiDAR2INS.git
cd OpenCalib__LiDAR2INS
docker build --build-arg JOBS=3 -t osrr/opencalib__lidar2ins:demo .
# bundled data: build + feature extraction
docker run --rm --cpus=3 -e NVIDIA_VISIBLE_DEVICES=void osrr/opencalib__lidar2ins:demo
# calibration on Boreas (downloads ~0.75 GB into <data>/boreas on first run)
mkdir -p <data>
docker run --rm --cpus=3 -e NVIDIA_VISIBLE_DEVICES=void --user "$(id -u):$(id -g)" \
  -e INTENSITY=raw -v <data>:/data osrr/opencalib__lidar2ins:demo /opt/LiDAR2INS/docker/run_boreas_demo.sh
# secondary variant
docker run --rm --cpus=3 -e NVIDIA_VISIBLE_DEVICES=void --user "$(id -u):$(id -g)" \
  -e INTENSITY=rank -v <data>:/data osrr/opencalib__lidar2ins:demo /opt/LiDAR2INS/docker/run_boreas_demo.sh
```
Per-trial binary logs, initial JSONs and `errors.txt` go to `<data>/trials_<intensity>.XXXXXX/`.

## Limitations / notes

- The authors' own calibration sample was not run: 5 of ~1000 scans are bundled, and the rest needs a Baidu Pan account. The paper's 30 datasets are not public. Table II is therefore unchecked.
- Stages 2 (octree refinement) and 3 (z-axis fiducial correction) are not in the repository (README note). Only the rough stage was tested.
- The Boreas substitute departs from the paper's protocol (Sec. III and README: loops in a small flat area at about 10 km/h, three times):
  - Boreas is a 7.6 m/s city drive over 788 m with a 128-beam Velodyne reduced to 64 beams.
  - Its intensity scale makes the hard-coded intensity gate (35) drop about 95% of points.
  - The scans are not de-skewed: up to about 0.76 m of motion per sweep, and stage 1 does not de-skew.
  - The bundled pose file shows the intended trajectory: 2.3 m/s, 15 x 39 m bounding box, 296 deg heading range. No window of this Boreas sequence is compact (the most compact 1000-frame windows span 8-40 m but turn less than 71 deg).
  - Which of these causes the divergence is not established. Does stage 1 converge on Boreas data recorded in a loop pattern? Not tested.
- Even started at the ground truth, the rough stage moves away (step 8). This points to the data mismatch above, or to translation being unobservable without turning, more than to the initial error.
- The ground truth is Boreas's own calibration (`T_applanix_lidar`). The Euler convention for `lidar_poses.csv` was chosen empirically (step 6), not from documentation.
- The image builds with `CMAKE_BUILD_TYPE=Release` (-O3); upstream's plain `cmake ..` gives -O0. The 20.04 route needs C++14 for PCL 1.10, which conflicts with the forced `-std=c++11`.
- The Dockerfile header comment was edited after the final build (comment only).
- The converted Boreas data takes 0.48 GB (`pcd/`) + 0.48 GB (`pcd_rank/`) under `<data>/boreas`.
- The Boreas scripts (`docker/run_boreas_demo.sh`, `docker/boreas_prepare.py`, `docker/boreas_trials.py`) are kept on the `osrr-replication` branch of the OpenSourceRoboticsRepos fork (cloned in "How to reproduce"), not in the upstream pull request.

## Reviewer note (2026-12-21)

Checked: the two bundled runs print `RESULT: PASS (build + feature extraction on bundled scans …)`; the two Boreas recorded-intensity runs print `RESULT: FAIL (5 trials; MAE roll 59.295 pitch 34.467 yaw 41.173 deg, tx 70.544 ty 60.920 …)` and the two rank-intensity runs `RESULT: FAIL (… roll 74.091 pitch 8.880 yaw 41.303 deg, tx 4.680 ty 3.731 …)`, identical across the two runs of each. The intensity gate is real: `include/gen_BALM_feature.hpp:29` `#define INTENSITY_THRESHOLD 35` and `include/registration.hpp:99` `intensity_threshold_ = 35`.

The result stays `partial`: the code builds and its feature extraction runs on the bundled scans, but the authors' calibration sample is on Baidu Pan (account needed), so the calibration was only tried on substitute Boreas data with a very different driving pattern and sensor, where it diverges. That says nothing firm about the method on its intended data.
