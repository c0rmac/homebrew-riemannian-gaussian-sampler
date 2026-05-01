class RiemannianGaussianSamplerTorch < Formula
  desc "Exact spectral sampling from Riemannian Gaussian distributions on SO(d) and V(n,k) — LibTorch backend"
  homepage "https://github.com/c0rmac/riemannian-gaussian-sampler"
  url "https://github.com/c0rmac/riemannian-gaussian-sampler/archive/refs/tags/v1.1.1.tar.gz"
  sha256 "2be3c2d1c6e1db82f41adeada27a99d5c766de3c3148cb89827405cde9a6d116"
  license "MIT"

  depends_on "cmake" => :build
  depends_on "libomp"
  depends_on "c0rmac/homebrew-isomorphism/isomorphism-torch"

  def install
    libomp     = Formula["libomp"].opt_prefix
    iso_prefix = Formula["c0rmac/homebrew-isomorphism/isomorphism-torch"].opt_prefix

    args = std_cmake_args + [
      "-DCMAKE_BUILD_TYPE=Release",
      "-DBUILD_TESTING=OFF",
      "-DOpenMP_ROOT=#{libomp}",
      "-DOpenMP_CXX_FLAGS=-Xpreprocessor -fopenmp -I#{libomp}/include",
      "-DOpenMP_CXX_LIB_NAMES=omp",
      "-DOpenMP_omp_LIBRARY=#{libomp}/lib/libomp.dylib",
      "-DCMAKE_PREFIX_PATH=#{iso_prefix};#{HOMEBREW_PREFIX}",
    ]

    system "cmake", "-S", ".", "-B", "build", *args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    iso_prefix = Formula["c0rmac/homebrew-isomorphism/isomorphism-torch"].opt_prefix
    torch      = Formula["pytorch"].opt_prefix

    (testpath/"test.cpp").write <<~EOS
      #include <sampler/isotropic/so_gaussian_sampler.hpp>
      #include <isomorphism/math.hpp>

      int main() {
          isomorphism::math::set_default_device_cpu();
          isomorphism::Tensor M = isomorphism::math::eye(4, isomorphism::DType::Float32);
          sampler::SOdGaussianSampler::Config cfg;
          cfg.alpha             = 1.0;
          cfg.num_samples       = 1;
          cfg.angle_cfg.burn_in = 50;
          sampler::SOdGaussianSampler samp(M, 4, cfg);
          isomorphism::Tensor X = samp.sample();
          return X.shape()[0] == 4 ? 0 : 1;
      }
    EOS

    system ENV.cxx, "-std=c++20", "test.cpp",
                    "-I#{include}", "-L#{lib}", "-lsampler",
                    "-I#{iso_prefix}/include",
                    "-I#{torch}/include",
                    "-I#{torch}/include/torch/csrc/api/include",
                    "-L#{iso_prefix}/lib", "-lisomorphism_torch",
                    "-L#{torch}/lib", "-ltorch", "-ltorch_cpu", "-lc10",
                    "-o", "test"
    system "./test"
  end
end
