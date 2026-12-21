# LiDAR2INS (OpenCalib) - LiDAR to GNSS/INS extrinsic calibration, ICRA 2024
#
# Build (at most 3 parallel jobs):
#   docker build --build-arg JOBS=3 -t osrr/opencalib__lidar2ins:demo .
#
# Demo 1 (default, bundled data only, no download): checks the build and runs
# the BALM surface-feature extraction on the 5 bundled Pandar64 scans; the
# calibration itself needs ~1000 scans, which the repo does not bundle.
#   docker run --rm --cpus=3 -e NVIDIA_VISIBLE_DEVICES=void osrr/opencalib__lidar2ins:demo
#
# The calibration trials on the public Boreas dataset described in
# docker/REPLICATION_LOG.md use extra scripts kept on the osrr-replication
# branch of https://github.com/OpenSourceRoboticsRepos/OpenCalib__LiDAR2INS
FROM ubuntu:18.04

ARG DEBIAN_FRONTEND=noninteractive
ARG JOBS=3

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake git ca-certificates curl \
        libeigen3-dev libpcl-dev libopencv-dev libboost-system-dev \
        libjsoncpp-dev libgoogle-glog-dev libgflags-dev libsuitesparse-dev \
        liblapack-dev libblas-dev libglew-dev libgl1-mesa-dev \
        python3 python3-numpy \
    && rm -rf /var/lib/apt/lists/*

# Pangolin is required by CMakeLists.txt (find_package) although no source
# file uses it; build v0.6 (the era's release) without examples/tools.
RUN git clone --depth 1 -b v0.6 https://github.com/stevenlovegrove/Pangolin.git /tmp/Pangolin \
    && mkdir /tmp/Pangolin/build && cd /tmp/Pangolin/build \
    && cmake .. -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_EXAMPLES=OFF -DBUILD_TOOLS=OFF -DBUILD_TESTS=OFF \
    && make -j"${JOBS}" && make install \
    && cd / && rm -rf /tmp/Pangolin

COPY . /opt/LiDAR2INS
WORKDIR /opt/LiDAR2INS
# Upstream README builds with plain "cmake .. && make" (no build type, i.e.
# -O0); Release (-O3) is used here only for speed.
RUN mkdir build && cd build && cmake .. -DCMAKE_BUILD_TYPE=Release \
    && make -j"${JOBS}" \
    && mkdir /opt/LiDAR2INS/docker/tools/build && cd /opt/LiDAR2INS/docker/tools/build \
    && cmake .. -DCMAKE_BUILD_TYPE=Release && make -j"${JOBS}"

RUN useradd -m -u 1000 calib && mkdir -p /data && chown calib:calib /data
USER calib
ENV OUT_DIR=/data
CMD ["/opt/LiDAR2INS/docker/run_bundled_demo.sh"]
