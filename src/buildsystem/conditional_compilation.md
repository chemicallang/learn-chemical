# Conditional Compilation

Chemical has no preprocessor, so `#if` does not exist (`#` starts a macro such
as `#html`). Conditions are written in two places instead:

- `chemical.mod` directives (preferred for platform-specific files)
- `comptime if` inside Chemical source and `build.lab`

## Conditional sources in chemical.mod

`source`, `import`, `link`, `link c`, `include`, and `ship` accept a trailing
`if` condition:

```chmod
application cond
import cstd
import std

source "src"
source "win" if windows
source "posix" if posix
source "wasm" if wasm32
```

Only the matching directories are compiled. On Linux the `posix` directory is
included and `win` is skipped; with `--target wasm32-unknown-unknown` the `wasm`
directory is included and `posix` is not.

Conditions support negation, conjunction, and disjunction:

```chmod
source "console" if !windows
source "gui" if windows or macos
source "desktop" if windows && !wasm32
```

`and` / `or` are accepted alongside `&&` / `||`, and `!` negates. `&&` / `and`
binds tighter than `||` / `or`, and there are no parentheses: `a or b and c`
means `a or (b and c)`. For example, on Linux `posix or windows and wasm32` is
true, because `posix` is true, even though `wasm32` is false.

### Target flags

The flags mirror the compiler's target data:

| Group | Flags |
| :--- | :--- |
| Compiler / job | `c`, `tcc`, `clang`, `cbi`, `lsp`, `test` |
| Mode | `debug`, `debug_quick`, `debug_complete`, `release`, `release_safe`, `release_small`, `release_fast` |
| OS | `posix`, `gnu`, `windows`, `win32`, `win64`, `linux`, `macos`, `freebsd`, `isUnix`, `android`, `cygwin`, `mingw32`, `mingw64`, `emscripten`, `musl` |
| Architecture / misc | `x86_64`, `x86`, `i386`, `arm`, `aarch64`, `powerpc`, `powerpc64`, `riscv`, `riscv32`, `riscv64`, `s390x`, `wasm32`, `wasm64`, `hard_float`, `is64Bit`, `little_endian`, `big_endian` |
| Web | `web`, `server`, `client`, `js` |

Use the exact spelling, for example `if isUnix` (not `if unix`).

## Conditional code in source files

`comptime if` is evaluated while compiling. Only the selected branch is type
checked and generated:

```ch
public func main(argc : int, argv : *mut *mut char) : int {
    comptime if(def.wasm32) {
        unsafe { printf("wasm32\n") }
    } else if(def.windows) {
        unsafe { printf("windows\n") }
    } else if(def.linux) {
        unsafe { printf("linux\n") }
    } else {
        unsafe { printf("other\n") }
    }
    return 0
}
```

`def` exposes many of the same target flags as `if` in `chemical.mod`, written
`def.<flag>` (`def.windows`, `def.x86_64`, `def.little_endian`, `def.debug`, ...).
The set is smaller and some spellings differ: use `def.unix` (not `def.isUnix`),
and `def` has no `web`, `server`, `client`, `js`, `x86`, `riscv`, `s390x`, or
`emscripten`.

You can also branch on compiler properties:

```ch
comptime if(intrinsics::get_backend_name() == "LLVM") {
    // LLVM-specific code
}
```

## Custom definitions

`build.lab` can define its own names with `ctx.define`, and source code tests
them with `defined`:

```ch
ctx.define(job, "DEBUG_LOGS")
```

```ch
comptime if(defined("DEBUG_LOGS")) {
    unsafe { printf("debug logs enabled\n") }
}
```

Custom definitions are separate from the built-in `def.*` target flags.

## Conditions in build.lab

`build.lab` is Chemical code, so the same `comptime if(def...)` works there:

```ch
import lab
import std
import "./app/chemical.mod" as appMod

public func build(ctx : *mut AppBuildContext) : *mut LabJob {
    unsafe {
        comptime if(def.linux) {
            printf("build script sees linux\n")
        }
        const job = ctx.build_exe(std::string_view("my_app"))
        ctx.add_module(job, appMod.build(ctx, job))
        return job
    }
}
```

## Which one to use?

Prefer `chemical.mod` conditions for platform-specific source directories: the
skipped files are never parsed, which keeps builds fast. Use `comptime if` when
the decision is about a flag, a definition, or code that must stay in one file.
