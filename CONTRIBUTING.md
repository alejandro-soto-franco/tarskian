# Contributing to Tarskian

Development preview. Contributions should make one precise guarantee stronger or one verified computation easier to reproduce.

1. Start with a contract or well-identified failing case. Include input, observed output, expected result and toolchain/architecture.
2. For a mathematical claim, provide the proof statement plus assumptions. For a machine-code claim, show the actual bytes and corresponding semantics. For numerical work, specify exceptional conditions, rounding and error bounds.
3. Implement in the smallest independently testable unit; add both positive and adversarial controls.
4. Run the relevant verification scripts under scripts/ and provide the proof axiom audit and actual replay results. Do not report unsupported backend features.
5. For ABI additions, document status/ownership/lifetime and keep existing clients working.
6. Update docs/TRUST.md when the trust boundary changes.

Examples of useful work: a verified arithmetic operation, a certified numerical residual, a decoder proof for a native instruction, a portable binding with integration tests or a standalone reproducible scientific result certificate.

Prefer exact issue descriptions over broad claims. Tarskian is dual-licensed MIT OR Apache-2.0; contributions must be compatible with both licenses. The public security reporting channel will be finalized before publication.
