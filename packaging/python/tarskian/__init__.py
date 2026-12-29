"""Tarskian CPU ABI, CPU alpha package; no runtime dependencies."""

import ctypes as ct
from pathlib import Path

__version__ = "0.1.0a1"
ABI_VERSION = 1
_U = ct.c_uint64
_S = ct.c_uint32

def _open():
    path = Path(__file__).resolve().with_name("libtarskian.so")
    lib = ct.CDLL(str(path))
    lib.tarskian_abi_version.restype = _S
    lib.tarskian_abi_version.argtypes = []
    lib.tarskian_backend_flags.restype = _S
    lib.tarskian_backend_flags.argtypes = []
    if lib.tarskian_abi_version() != ABI_VERSION or lib.tarskian_backend_flags() != 0:
        raise RuntimeError("incompatible Tarskian CPU runtime")
    return lib

_lib = _open()

def library_path():
    """Absolute path to the packaged shared library for scalar C ABI use."""
    return str(Path(__file__).resolve().with_name("libtarskian.so"))

def _bind(name, result, *args):
    fn = getattr(_lib, "tarskian_" + name)
    fn.restype = result
    fn.argtypes = args
    # ctypes normally narrows arbitrary Python ints modulo the ABI word size.
    # Reject at the Python boundary rather than silently changing input.
    def checked(*values):
        if len(values) != len(args):
            raise TypeError(f"{name}: expected {len(args)} arguments")
        for i, (v, ty) in enumerate(zip(values, args)):
            if type(v) is not int:
                raise TypeError(f"{name}: argument {i} must be an integer")
            if not 0 <= v < 1 << (8 * ct.sizeof(ty)):
                raise OverflowError(f"{name}: argument {i} is outside its ABI word")
        return fn(*values)
    checked.__name__ = name
    return checked

for _name, _result, _args in [
    ("abi_version", _S, ()), ("backend_flags", _S, ()), ("last_error", _S, ()),
    ("context_new", _U, ()), ("context_drop", _S, (_U,)),
    ("alloc", _U, (_U, _U)), ("free", _S, (_U, _U)),
    ("get", _U, (_U, _U, _U)), ("set", _S, (_U, _U, _U, _U)),
    ("program_new", _U, (_U,)), ("program_push", _S, (_U, _U, _S, _U)),
    ("program_seal", _S, (_U, _U)), ("program_drop", _S, (_U, _U)),
    ("submit", _U, (_U, _U, _U, _U, _U)),
    ("submit_offset", _U, (_U, _U, _U, _U)),
    ("submit_transport", _U, (_U, _U, _U, _U, _S)),
    ("submit_gpu_checked", _U, (_U, _U, _U, _U, _U)),
    ("wait", _S, (_U, _U)), ("cancel", _S, (_U, _U)),
]:
    globals()[_name] = _bind(_name, _result, *_args)
