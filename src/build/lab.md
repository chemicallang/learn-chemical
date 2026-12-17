# Lab Overview

**Lab** is the build engine for Chemical. Instead of a static configuration
format (JSON, YAML, TOML), a build is described by Chemical code itself, so a
build script can loop, branch, read files, and call into compiler APIs.

Most projects never write a build script: the compiler turns a
[`chemical.mod`](mod.md) into one for you. Lab is what runs underneath, and
what you write directly when the build has to be dynamic.

## The build script (`build.lab`)

A `build.lab` is a Chemical source file containing a `build` function that the
compiler calls to orchestrate the build.

There are two shapes of `build` function:

| Where the file is used | Signature | Returns |
| :--- | :--- | :--- |
| Root script (`chemical build.lab`) | `public func build(ctx : *mut AppBuildContext) : *mut LabJob` | The job to run |
| Imported module (`import "./lib/build.lab" as lib`) | `public func build(ctx : *mut BuildContext, user_job : *mut LabJob) : *mut Module` | A module for the caller's job |

The call site decides how `build` is called, not its signature: a root script is
always called as `build(ctx)`, and an imported script as `build(ctx, job)`. Keep
the signature exact. A root `build` that returns `void` crashes at startup
(`RUNTIME ERROR`, exit 255), and a root that declares a second parameter is
still called with one argument. Mismatches are undefined behavior.

## A complete example

Project layout:

```text
my_project/
├── build.lab
└── app/
    ├── chemical.mod
    └── src/main.ch
```

_build.lab_

```ch
import lab
import std
import "./app/chemical.mod" as appMod

public func build(ctx : *mut AppBuildContext) : *mut LabJob {
    unsafe {
        const job = ctx.build_exe(std::string_view("my_app"))
        ctx.add_module(job, appMod.build(ctx, job))
        return job
    }
}
```

Build it with:

```bash
chemical build.lab -o my_app.exe
```

`appMod.build(ctx, job)` runs the `build` function of the imported
`chemical.mod` and returns its module; `ctx.add_module` attaches that module to
the executable job.

## BuildContext

`BuildContext` is the interface the compiler hands to your build function. It
creates modules and jobs, wires dependencies, and exposes command-line
arguments. Common calls:

- `ctx.build_exe(name)`, `ctx.build_dynamic_lib(name)`, `ctx.build_cbi(name)`,
  `ctx.build_interpretation(name)` create jobs.
- `ctx.add_module(job, module)` attaches a module to a job.
- `ctx.add_path(module, path)` adds source paths to a module.
- `ctx.define(job, name)` and `ctx.has_arg(name)` / `ctx.get_arg(name)` pass
  configuration into the build.
- `ctx.link_system_lib(job, name)` and `ctx.add_lib_search_path(job, dir)` add
  native libraries.

The full list is in [Writing build.lab](build_lab.md).

## Jobs

A **Job** is one unit of work, such as "build this executable" or "build this
compiler plugin". One build can create several jobs, and every job created
through `ctx` is executed. The job returned from the root `build` function is
special: it receives the `-o` output path and the default job attributes, and it
is the job `chemical run` runs.

## Modules

A **Module** is a group of source files with a name, a package kind
(application or library), dependencies, and paths. Modules form a dependency
graph, and Lab compiles a module once per job that depends on it.
