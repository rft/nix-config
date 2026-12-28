# Templates

Flake templates for bootstrapping new projects with [devenv](https://devenv.sh)
development shells. Each template provides a ready-to-use `flake.nix`,
`devenv.nix`, `.envrc`, and `.gitignore`.

## Available Templates

| Template | Description |
|----------|-------------|
| `python` | Python with [uv](https://docs.astral.sh/uv/) package manager |
| `python-cad` | Python CAD with [build123d](https://github.com/gumyr/build123d) and [CadQuery](https://cadquery.readthedocs.io) |
| `python-electronics` | Python electronics with [SKiDL](https://github.com/devbisme/skidl) |
| `python-datascience` | Python data science (numpy, pandas, scikit-learn, jupyter, marimo) |
| `rust`   | Rust stable toolchain |
| `node`   | [Node.js](https://nodejs.org) with TypeScript and npm |
| `gleam`  | [Gleam](https://gleam.run) with Erlang/OTP |
| `haskell` | [Haskell](https://www.haskell.org) with GHC, Cabal, and HLS |
| `amaranth` | [Amaranth](https://amaranth-lang.org) HDL with yosys and Surfer |
| `lean`   | [Lean 4](https://lean-lang.org) theorem prover with Lake |
| `formal` | [TLA+](https://lamport.azurewebsites.net/tla/tla.html) and [Alloy](https://alloytools.org) formal methods |
| `dafny`  | [Dafny](https://dafny.org) verification-aware programming language |
| `verus`  | [Verus](https://github.com/verus-lang/verus) verified Rust, with its pinned toolchain |

## Usage

### Scaffold a new project

```bash
mkdir my-project && cd my-project
nix flake init -t github:rft/nix-config#python
```

Or from a local checkout:

```bash
nix flake init -t /home/nano/nix-config#python
```

This copies the template files into your current directory.

### Enter the dev shell

With direnv (recommended):

```bash
git init
direnv allow
```

Each template includes an `.envrc` that uses `use flake . --impure` for
automatic shell activation. This requires
[nix-direnv](https://github.com/nix-community/nix-direnv) (already included
in this config's programming module via direnv).

Without direnv:

```bash
nix develop --impure
```

### Customize

Edit `devenv.nix` to add packages, services, scripts, or pre-commit hooks.
Refer to the [devenv docs](https://devenv.sh/reference/options/) for all
available options.

---

## Template Details

### Python

Sets up Python with uv for dependency management. Dependencies are declared in
`pyproject.toml`.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- Python + uv configuration
- `pyproject.toml` -- Project metadata and dependencies
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Points VS Code at the devenv venv interpreter (via direnv + explicit fallback)
- `.gitignore` -- Ignores for devenv, direnv, Python, uv, and Nix artifacts

**Included dev tools:**
- `crosshair-tool` -- [CrossHair](https://github.com/pschanely/CrossHair)
  symbolic-execution checker for type hints, asserts, and contracts. Run
  `crosshair check main.py` to search for counterexamples, or
  `crosshair watch .` to keep checking as you edit.

**Adding dependencies:**

```bash
uv add requests numpy
```

**devenv.nix options:**

```nix
{ pkgs, ... }:
{
  languages.python = {
    enable = true;
    uv = {
      enable = true;
      sync.enable = true;  # auto-sync deps on shell entry
    };
  };

  # Add system packages
  packages = [ pkgs.ffmpeg ];

  # Add pre-commit hooks
  pre-commit.hooks.ruff.enable = true;
}
```

### Python CAD

Sets up Python with build123d and CadQuery for programmatic CAD modeling.
Includes ocp-vscode, the Python half of the OCP CAD Viewer -- pair it with the
OCP CAD Viewer extension at a matching major.minor version. System packages for
OpenGL rendering are provided via devenv.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- Python + uv + OpenGL system libraries
- `pyproject.toml` -- build123d, cadquery, ocp-vscode
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Points VS Code at the devenv venv interpreter (via direnv + explicit fallback)
- `.gitignore` -- Ignores for devenv, direnv, Python, uv, and Nix artifacts

**Included packages:**
- `build123d` -- Pythonic CAD API built on OpenCascade
- `cadquery` -- Parametric CAD scripting
- `ocp-vscode` -- VS Code viewer for OCP models

### Python Electronics

Sets up Python with SKiDL for programmatic circuit design. SKiDL lets you
describe electronic circuits in Python instead of graphical schematic editors.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- Python + uv configuration
- `pyproject.toml` -- skidl, kinparse, matplotlib
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Points VS Code at the devenv venv interpreter (via direnv + explicit fallback)
- `.gitignore` -- Ignores for devenv, direnv, Python, uv, and Nix artifacts

**Included packages:**
- `skidl` -- Python-based circuit description
- `kinparse` -- KiCad netlist parser
- `matplotlib` -- Plotting and visualization

### Python Data Science

Sets up Python with a standard data science stack. Includes notebooks via
Jupyter and Marimo.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- Python + uv configuration
- `pyproject.toml` -- Full data science stack
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Points VS Code at the devenv venv interpreter (via direnv + explicit fallback)
- `.gitignore` -- Ignores for devenv, direnv, Python, uv, and Nix artifacts

**Included packages:**
- `numpy`, `scipy` -- Numerical computing
- `pandas`, `polars` -- DataFrames
- `scikit-learn` -- Machine learning
- `matplotlib`, `seaborn`, `plotly` -- Visualization
- `jupyter`, `ipython` -- Interactive notebooks
- `marimo` -- Reactive notebook environment

### Rust

Sets up the Rust stable toolchain via devenv.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- Rust stable channel
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Restarts direnv automatically so the devenv toolchain is available to VS Code
- `.gitignore` -- Ignores for devenv, direnv, Rust, and Nix artifacts

**devenv.nix options:**

```nix
{ pkgs, ... }:
{
  languages.rust = {
    enable = true;
    channel = "stable";  # or "nightly"
  };

  # Add system packages (e.g. for crates with C dependencies)
  packages = [ pkgs.openssl pkgs.pkg-config ];

  # Add pre-commit hooks
  pre-commit.hooks.clippy.enable = true;
}
```

### Node

Sets up Node.js with TypeScript and npm via devenv's built-in language support.
npm dependencies are auto-installed on shell entry.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- Node.js + TypeScript + npm auto-install
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Restarts direnv automatically so the devenv toolchain is available to VS Code
- `.gitignore` -- Ignores for devenv, direnv, Node, and Nix artifacts

**Included tools:**
- `node` -- Node.js runtime
- `npm` -- Package manager (auto-installs on shell entry)
- `typescript` -- TypeScript compiler

### Gleam

Sets up Gleam with the Erlang/OTP runtime via devenv's built-in language
support.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- Gleam + Erlang
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Restarts direnv automatically so the devenv toolchain is available to VS Code
- `.gitignore` -- Ignores for devenv, direnv, Gleam, and Nix artifacts

**Included tools:**
- `gleam` -- Gleam compiler and build tool
- `erlang` -- Erlang/OTP runtime

### Haskell

Sets up Haskell with GHC, Cabal, and Haskell Language Server via devenv's
built-in language support.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- GHC + Cabal + HLS
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Restarts direnv automatically so the devenv toolchain is available to VS Code
- `.gitignore` -- Ignores for devenv, direnv, Haskell, and Nix artifacts

**Included tools:**
- `ghc` -- Glasgow Haskell Compiler
- `cabal-install` -- Cabal build tool (provided by devenv)
- `haskell-language-server` -- LSP server

### Amaranth

Sets up [Amaranth HDL](https://amaranth-lang.org), a modern hardware definition
language based on Python. Includes yosys for synthesis and Surfer for waveform
viewing.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- Python + uv + yosys + Surfer
- `pyproject.toml` -- amaranth, amaranth-boards
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Points VS Code at the devenv venv interpreter (via direnv + explicit fallback)
- `.gitignore` -- Ignores for devenv, direnv, Python, uv, Amaranth, and Nix artifacts

**Included packages:**
- `amaranth` -- Hardware definition language (via uv)
- `amaranth-boards` -- Board definitions for common FPGA boards (via uv)
- `yosys` -- Open-source synthesis suite (nix)
- `surfer` -- Waveform viewer (nix)

### Lean

Sets up [Lean 4](https://lean-lang.org), an interactive theorem prover and
functional programming language, via devenv's built-in language support.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- Lean 4
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Restarts direnv automatically so the devenv toolchain is available to VS Code
- `.gitignore` -- Ignores for devenv, direnv, Lean, and Nix artifacts

**Included tools:**
- `lean` -- Lean 4 compiler and language server
- `lake` -- Lean build tool and package manager (bundled with lean4)

Scaffold a project inside the shell with `lake init <name>` or
`lake new <name>`. The VS Code [lean4
extension](https://marketplace.visualstudio.com/items?itemName=leanprover.lean4)
picks up `lean` from the direnv-provided PATH.

### Formal

Sets up [TLA+](https://lamport.azurewebsites.net/tla/tla.html) and
[Alloy](https://alloytools.org) for formal specification and model checking.
Both toolchains are Java-based and run on Linux and macOS.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- TLA+ tools + Alloy
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Restarts direnv automatically so the devenv toolchain is available to VS Code
- `.gitignore` -- Ignores for devenv, direnv, TLC artifacts, and Nix artifacts

**Included tools:**
- `tlc` -- TLA+ model checker
- `sany` -- TLA+ parser and semantic analyzer
- `pcal` -- PlusCal-to-TLA+ translator
- `alloy6` -- Alloy Analyzer 6 (launches the GUI; pass a `.als` file to open it)

Check a spec with `tlc Spec.tla` (expects a `Spec.cfg` alongside it). Run
`alloy6` to open the Alloy Analyzer.

### Dafny

Sets up [Dafny](https://dafny.org), a programming language with built-in
specifications (pre/postconditions, loop invariants) that are proven by the
Z3 SMT solver as you write code. Verified programs compile to C#, Go, Java,
JavaScript, Python, or Rust.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- Dafny
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Restarts direnv automatically so the devenv toolchain is available to VS Code
- `.gitignore` -- Ignores for devenv, direnv, Dafny build/translate output, and Nix artifacts

**Included tools:**
- `dafny` -- Verifier, compiler, and language server (bundles its own Z3 and .NET runtime)

Verify a file with `dafny verify main.dfy`, run it with `dafny run main.dfy`,
or translate it with `dafny translate py main.dfy`. The VS Code [Dafny
extension](https://marketplace.visualstudio.com/items?itemName=dafny-lang.ide-vscode)
downloads its own Dafny by default; point it at the devenv copy in its
settings if you want the versions to match.

### Verus

Sets up [Verus](https://github.com/verus-lang/verus), which proves Rust code
against specifications (`requires`, `ensures`, loop invariants) using the Z3 SMT
solver. For ordinary Rust projects use the `rust` template: this one is pinned
to the exact compiler version Verus was built with.

**Files:**
- `flake.nix` -- Flake with devenv integration
- `devenv.nix` -- Pinned Rust toolchain + Verus
- `verus.nix` -- Packages the official prebuilt Verus release
- `Cargo.toml`, `src/main.rs` -- Starter crate with a verified function
- `.envrc` -- direnv integration
- `.vscode/settings.json` -- Restarts direnv automatically so the devenv toolchain is available to VS Code
- `.gitignore` -- Ignores for devenv, direnv, Rust, and Nix artifacts

**Included tools:**
- `cargo verus` -- Verifies and builds Cargo projects
- `verus` -- Verifies single files (bundles its own Z3)
- `cargo`, `rustc`, `clippy`, `rustfmt`, `rust-analyzer`

Check the proofs with `cargo verus verify`, or verify and compile with
`cargo verus build`. Plain `cargo build` and `cargo run` also work, but skip
verification.

To update Verus, change these together: the version and hashes in `verus.nix`,
the Rust version in `devenv.nix` (listed in the release's `version.json`), and
the `vstd` version in `Cargo.toml` (listed by `cargo verus toolchain list`).

---

## Adding a New Template

1. Create a directory under `templates/`:
   ```
   templates/my-lang/
   ├── flake.nix
   ├── devenv.nix
   ├── .envrc
   └── .gitignore
   ```

2. Add the template to `flake.nix` outputs:
   ```nix
   templates.my-lang = {
     path = ./templates/my-lang;
     description = "My language development environment with devenv";
   };
   ```

3. The `flake.nix` inside each template follows the same pattern -- only
   `devenv.nix` changes between languages. You can copy an existing template's
   `flake.nix` as-is.
