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
    packages=["tarskian"], package_data={"tarskian":["libtarskian.so","tarskian.h","TRUST.md"]},
    distclass=BinaryDistribution,
    cmdclass={"bdist_wheel": CtypesWheel},
)
