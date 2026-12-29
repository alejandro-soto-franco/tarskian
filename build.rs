fn main() {
    if std::env::var_os("CARGO_FEATURE_NATIVE_X86").is_some() {
        assert_eq!(std::env::var("CARGO_CFG_TARGET_ARCH").unwrap(), "x86_64");
        assert_eq!(std::env::var("CARGO_CFG_TARGET_OS").unwrap(), "linux");
        let dir = std::env::var("TARSKIAN_NATIVE_DIR")
            .expect("set TARSKIAN_NATIVE_DIR to local byte-verified adapter build");
        println!("cargo:rustc-link-search=native={dir}");
        println!("cargo:rustc-link-lib=dylib=tarskian_native");
        println!("cargo:rerun-if-env-changed=TARSKIAN_NATIVE_DIR");
    }
    if std::env::var_os("CARGO_FEATURE_EXPERIMENTAL_GPU").is_some() {
        let dir = std::env::var("TARSKIAN_GPU_DIR")
            .expect("set TARSKIAN_GPU_DIR to audited local adapter build");
        println!("cargo:rustc-link-search=native={dir}");
        println!("cargo:rustc-link-lib=dylib=tarskian_gpu");
        println!("cargo:rerun-if-env-changed=TARSKIAN_GPU_DIR");
    }
}
