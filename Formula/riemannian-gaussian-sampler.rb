class RiemannianGaussianSampler < Formula
  desc "Efficient exact spectral sampling from Riemannian Gaussian distributions on SO(d) and V(n,k)"
  homepage "https://github.com/c0rmac/riemannian-gaussian-sampler"
  url "https://github.com/c0rmac/riemannian-gaussian-sampler/archive/refs/tags/v1.0.0.tar.gz"
  sha256 "f1937843e69313b9211e2b60d3ac270f843943e9afb2c193cdba226c8ca0bd04"
  license "MIT"

  depends_on "cmake" => :build
  depends_on "libomp"
  depends_on "c0rmac/homebrew-isomorphism/isomorphism"

  def install
    args = std_cmake_args + %W[
      -DCMAKE_BUILD_TYPE=Release
      -DOpenMP_ROOT=#{Formula["libomp"].opt_prefix}
    ]

    system "cmake", "-S", ".", "-B", "build", *args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.cpp").write <<~EOS
      #include <sampler/so_gaussian_sampler.hpp>
      #include <isomorphism/math.hpp>

      int main() {
          isomorphism::math::set_default_device_cpu();
          isomorphism::Tensor M = isomorphism::math::eye(4, isomorphism::DType::Float32);
          sampler::SOdGaussianSampler::Config cfg;
          cfg.alpha                  = 1.0;
          cfg.num_samples            = 1;
          cfg.angle_cfg.burn_in      = 50;
          sampler::SOdGaussianSampler samp(M, 4, cfg);
          isomorphism::Tensor X = samp.sample();
          return X.shape()[0] == 1 ? 0 : 1;
      }
    EOS

    system ENV.cxx, "-std=c++20", "test.cpp",
                    "-I#{include}", "-L#{lib}", "-lsampler",
                    "-I#{Formula["c0rmac/homebrew-isomorphism/isomorphism"].opt_include}",
                    "-L#{Formula["c0rmac/homebrew-isomorphism/isomorphism"].opt_lib}",
                    "-lisomorphism",
                    "-o", "test"
    system "./test"
  end
end
