# Scientific software release train 2027.01

The release train coordinates independently qualified, dependency-consistent
batches rather than assuming every library and target becomes available at
once.

## Published batch: Cartan

- Rust: [Cartan 0.12.0](https://crates.io/crates/cartan/0.12.0) and all fifteen
  stable crate-family packages, individually downloaded and checked against
  the verified archive digests.
- Python: [Cartan 0.9.0](https://pypi.org/project/cartan/0.9.0/) Linux x86-64
  CPython stable ABI, manylinux 2.28. Other targets remain unqualified.
- [Immutable source and public artifact checksums](https://github.com/alejandro-soto-franco/cartan/releases/tag/cartan-v0.12.0)
  at source commit `8046185760f1d5e63c9d14792846f2222d83c9c2`.

The Cartan integration is a foundation for discrete exterior calculus and
geometric PDE verification. Tarskian's current alpha does not assert
universal correctness of Cartan or downstream numerical solvers. Further
capability-specific certificates and releases will be recorded independently.
