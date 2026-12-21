// Runs genPcdFeature() from the LiDAR2INS repository on each PCD given on the
// command line and prints the number of points and of extracted features.
// Exit code 0 only if every cloud loaded and yielded surface features.
#include <cstdio>

#include "gen_BALM_feature.hpp"

int main(int argc, char **argv) {
  if (argc < 2) {
    std::fprintf(stderr, "usage: feature_check <cloud.pcd>...\n");
    return 2;
  }
  int ok = 0;
  for (int k = 1; k < argc; ++k) {
    pcl::PointCloud<LidarPointXYZIRT>::Ptr cloud(
        new pcl::PointCloud<LidarPointXYZIRT>);
    if (pcl::io::loadPCDFile(argv[k], *cloud) < 0) {
      std::printf("[feature] %s: cannot load\n", argv[k]);
      continue;
    }
    pcl::PointCloud<pcl::PointXYZI>::Ptr surf(new pcl::PointCloud<pcl::PointXYZI>);
    pcl::PointCloud<pcl::PointXYZI>::Ptr sharp(new pcl::PointCloud<pcl::PointXYZI>);
    pcl::PointCloud<pcl::PointXYZI>::Ptr corn(new pcl::PointCloud<pcl::PointXYZI>);
    bool res = genPcdFeature(cloud, surf, sharp, corn);
    std::printf("[feature] %s: points=%zu surf=%zu surf_flat=%zu corner=%zu\n",
                argv[k], cloud->size(), surf->size(), sharp->size(),
                corn->size());
    if (res && !surf->empty() && !sharp->empty())
      ++ok;
  }
  std::printf("[feature] %d/%d clouds with surface features\n", ok, argc - 1);
  return ok == argc - 1 ? 0 : 1;
}
