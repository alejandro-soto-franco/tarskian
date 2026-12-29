from setuptools import setup, Distribution
from setuptools.command.bdist_wheel import bdist_wheel

class BinaryDistribution(Distribution):
    def has_ext_modules(self):
        return True

class CtypesWheel(bdist_wheel):
    def get_tag(self):
        # Platform-only native library, no CPython extension ABI.
        _, _, platform = super().get_tag()
        return ("py3", "none", platform)

setup(
    name="tarskian", version="0.1.0a1",
    description="Proof-directed scientific execution: CPU alpha candidate",
    author="Alejandro Soto Franco", url="https://github.com/alejandro-soto-franco/tarskian",
    license="MIT OR Apache-2.0", license_files=["LICENSE-MIT", "LICENSE-APACHE"],
    packages=["tarskian"], package_data={"tarskian":["libtarskian.so","tarskian.h","TRUST.md"]},
    python_requires=">=3.10", distclass=BinaryDistribution,
    cmdclass={"bdist_wheel": CtypesWheel},
)
