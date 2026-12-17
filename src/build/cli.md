# CLI Reference

The `chemical` command is the compiler driver. It compiles a single source file,
runs a project build (`chemical.mod` or `build.lab`), and forwards work to the
underlying toolchain.

Two binaries are built from the same entry point:

- `TCCCompiler` (installed as `chemical`) uses the TinyCC backend.
- `Compiler` uses the LLVM/Clang backend and has a few extra subcommands.

The behaviour below was checked against the TinyCC binary unless stated
otherwise.

## Usage

```bash
chemical <input> [options]
```

The input is a `.ch` or `.c` file, or a `.mod` / `.lab` project file. `-o`
selects the output.

## `configure`

Configures the compiler for the current OS: it sets `CHEMICAL_HOME` and adds the
compiler to `PATH`.

```bash
chemical configure
```

This writes outside your home directory on some systems and may ask for `sudo`.

## Compiling a single file

A single `.ch` file has no module imports, so it must declare anything external:

```ch
@extern
public func printf(format : *char, _ : any...) : int

public func main() : int {
    unsafe(printf("Hello World\n"))
    return 0
}
```

```bash
chemical main.ch -o main.exe
./main.exe
```

### Output options

- **`-o <path>`, `--output <path>`**: output file. For a Chemical input the
  useful extensions are `.exe` (link an executable) and `.c` (translate to C).
  A C input can be translated to `.ch` (see below).
- **`--ignore-extension`**: ignore the output extension and use the default
  behaviour.
- **`-g`**: emit debug information (already on in `debug` and
  `debug_complete` modes).
- **`-c`**: compile to object files only. The object goes to the build
  directory; `-o` does not change that path. With the TinyCC backend it is
  `<build-dir>/object_tcc.o`; with LLVM it is laid out per module, for example
  `<build-dir>/modules/main/object.o`.

Chemical to C translation:

```bash
chemical main.ch -o main.c
```

C to Chemical translation is experimental and only available in the LLVM
`Compiler` build. The current build may emit little or nothing, even for
declaration-only input:

```bash
chemical main.c -o main.ch
```

## Output modes (`--mode` / `-m`)

| Mode | Description |
| :--- | :--- |
| `debug` | No optimizations, debug information on. The default in a release build of the compiler. |
| `debug_quick` | No optimizations, no debug information. Fastest turnaround. The default in a `DEBUG` build of the compiler. |
| `debug_complete` | No optimizations, full debug information and extra checking. |
| `release` | Alias for `release_fast`. |
| `release_fast` | Optimized for execution speed. |
| `release_small` | Optimized for binary size. |

```bash
chemical main.ch -m release_fast -o production_app
```

`release_safe` exists in the build model but is not accepted by the command
line; passing it prints `unknown mode` and falls back to the default.

The default mode is build-dependent: a `DEBUG` build of the compiler defaults to
`debug_quick`, while a shipped release binary defaults to `debug`.

## Building a project

Passing a `.mod` or `.lab` file runs the build system:

```bash
chemical chemical.mod -o app.exe
chemical build.lab -o app.exe
```

`chemical run` builds the project and then runs the result:

```bash
chemical run chemical.mod
```

### Arguments for `build.lab`

Use the `--arg-` prefix to pass values to the build script:

```bash
chemical build.lab --arg-target wasm
```

```ch
if(ctx.has_arg(std::string_view("target"))) {
    printf("target = %s\n", ctx.get_arg(std::string_view("target")).data())
}
```

Use a space between the flag and its value (`--arg-target wasm`). A bare
`--arg-target` is treated as `true`.

## Useful build options

| Option | Effect |
| :--- | :--- |
| `--target <triple>`, `-t` | Set the target triple, e.g. `wasm32-unknown-unknown`: this selects target flags, conditions, and the C-emission target. With TinyCC the output is still a native executable. |
| `--build-dir <dir>` | Build output directory |
| `--jobs <n>`, `-j` | Number of parallel compilation threads |
| `--include <path>` | Add an include path or file |
| `--library <name>`, `-l` | Link a system library |
| `--emit-c` / `--keepc` | Keep the generated C |
| `--minify-c` | Minify generated C |
| `--incremental` | Per-file C translation instead of one merged unit |
| `--test` | Mark the build as a test build (sets `def.test`) |
| `--no-cache` | Disable the compilation cache |
| `--frecompile-plugins` | Rebuild all CBI plugins |
| `--safety-report [json]` | Read-only safety audit of the sources |
| `--overflow-checks` | Trap on signed overflow |

## Intermediate artifacts

| Option | Notes |
| :--- | :--- |
| `--out-ll <path>` | Write LLVM IR (LLVM build) |
| `--out-bc <path>` | Write LLVM bitcode (LLVM build) |
| `--out-ll-all` | Write IR for every module (LLVM build) |
| `--out-asm <path>` | Currently broken: may write an empty `.s` or fail |
| `--out-obj <path>` | Currently not honored for single-file builds |
| `--debug-ir` | Emit IR even when compilation fails (LLVM build) |

For inspecting the C backend, `--emit-c` is the reliable path.

## JIT execution

Compile and run in one step, without keeping a binary:

```bash
chemical --jit main.ch
```

## Toolchain wrappers

The LLVM `Compiler` build also forwards to the underlying tools:

```bash
chemical cc -c main.c -o main.o
chemical ar rc libtest.a main.o
chemical ranlib libtest.a
chemical lib /out:test.lib main.obj
chemical dlltool ...
```

These subcommands are not available in the TinyCC-only `chemical` binary.

## Other flags

- **`--version`**: print the compiler version.
- **`--help`**: print help.
- **`--verbose`, `-v`**: detailed logging.
- **`--verbose-link`, `-vl`**: verbose linker output.
- **`--benchmark`, `-bm`**: benchmark lexing, parsing, and compilation.
- **`--benchmark-files`, `-bm-files`**: per-file breakdown.
- **`--benchmark-modules`, `-bm-modules`**: per-module breakdown.
- **`--assertions`**: enable assertions on generated code.
- **`--lto`**: force link-time optimization.
- **`--res <dir>`**: override the compiler resources directory.
- **`--ignore-errors`**: keep going after errors.
