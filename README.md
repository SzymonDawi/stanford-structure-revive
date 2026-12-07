# STRUCTURE — revived for Apple Silicon and modern systems

This repository is an updated build of **[STRUCTURE](https://web.stanford.edu/group/pritchardlab/structure.html)**
(version 2.3.4), the population-genetics program from the Pritchard lab for inferring population
structure from multilocus genotype data.

The last official release dates from 2012. Its bundled Mac programs are 32-bit Intel binaries, which
current macOS cannot run at all, and the sources no longer compile with modern compilers. This
repo keeps the original program and its analysis code intact and only changes what is needed for it
to build and run today:

- **Apple Silicon support** — the command-line kernel and the tree-plotting tool are built as
  universal macOS binaries (arm64 + x86_64), packaged as a normal `Structure.app` in a `.dmg`,
  with a bundled Java runtime (no separate Java install needed). Release builds are signed with a
  Developer ID and notarized by Apple.
- **Builds on modern compilers** — GCC ≥ 10 and current Clang reject some of the 2000s-era C;
  the build passes compatibility flags rather than changing the algorithm.
- **Works as an installed app** — the Java GUI previously had to be started from its own folder.
  It now finds its files wherever it is installed and writes scratch files to a per-user folder.
- **Paths with spaces** — projects and data in folders containing spaces now work.
- **Linux** — the same build produces a self-contained Linux app.

> This is an unofficial community build. It is not affiliated with or endorsed by the Pritchard lab
> or Stanford University. For the original software, documentation and support, see the
> [official STRUCTURE page](https://web.stanford.edu/group/pritchardlab/structure.html).

## All credit to the original authors

All credit for STRUCTURE belongs to the team behind it at the
[Pritchard lab at Stanford](https://web.stanford.edu/group/pritchardlab/structure.html): Jonathan
Pritchard, Matthew Stephens, Peter Donnelly, Daniel Falush and Melissa Hubisz, with contributions
from William Wen, Mike Trienis and Pall Melsted. The science, the method and the software are
entirely their work.

I only updated the build so a friend could run it on their Apple Silicon Mac. My changes are
limited to getting it to compile, package and launch on current systems (see
[What changed](#what-changed-from-the-original-234-sources)). If it's useful to you too, great, but
please credit and cite the original authors (see [Citing](#citing)).

## Download

Get the latest build from the [Releases](../../releases) page:

| Platform | File | Notes |
|---|---|---|
| macOS (Apple Silicon and Intel) | `Structure-<version>.dmg` | Open, drag **Structure** to Applications. |
| Linux x86_64 | `Structure-<version>-linux-x86_64.tar.gz` | Extract, run `Structure/bin/Structure`. |

Both include their own Java runtime.

**Where files go:** your projects, data and results stay wherever you put them. The app's own
scratch files (tree-plot working files, `seed.txt` with the random seeds used) are kept in
`~/Library/Application Support/Structure` on macOS and `~/.local/share/structure` on Linux.

## Using STRUCTURE

The program itself is unchanged, so the official documentation applies:

- [STRUCTURE 2.3.4 manual and documentation](https://web.stanford.edu/group/pritchardlab/structure_software/release_versions/v2.3.4/html/structure.html)
- [Known issues](https://web.stanford.edu/group/pritchardlab/structure_software/release_versions/v2.3.4/html/known_issues.html)
- [Sample data sets](https://web.stanford.edu/group/pritchardlab/software/structure-data_v.2.3.1.html)
- [User discussion forum](http://groups.google.com/group/structure-software)

The command-line program is also included, for scripted or cluster runs: inside the app it is at
`Structure.app/Contents/app/bin/structure` (macOS) or `Structure/lib/app/bin/structure` (Linux).

## Building from source

Requirements: a C compiler (`gcc` or Xcode's command-line tools), `make`, and JDK 21 or newer.

```bash
./build.sh      # builds the kernel, neighbor and the GUI into dist/
dist/structure  # run it (uses the Java on your PATH)

./package.sh    # optional: self-contained app with bundled Java in out/
                #   macOS → out/Structure.app + .dmg, Linux → out/Structure/ + .tar.gz
```

On macOS, `build.sh` produces universal (arm64 + x86_64) binaries automatically.
`package.sh` signs and notarizes when the signing environment variables described at the top of
the script are set; without them it produces an unsigned app for local use.

### Repository layout

| Path | Contents |
|---|---|
| `kernel/` | The STRUCTURE C program (the MCMC analysis) |
| `frontend/` | The Java GUI, plus bundled third-party Java libraries (JAS plotting, Sun Jimi imaging) supplied as compiled classes |
| `frontend/library/neighbor/` | NEIGHBOR / DRAWTREE from PHYLIP, used for the cluster tree plot |
| `build.sh`, `package.sh` | Build and packaging scripts |
| `.github/workflows/build.yml` | CI: builds macOS and Linux packages; attaches them to a release for `v*` tags |

### Releases

Pushing a tag such as `v2.3.4-1` builds both platforms on GitHub Actions and attaches the `.dmg`
and Linux archive to a GitHub Release. Builds can also be started by hand from the **Actions**
tab. macOS signing and notarization use these repository secrets: `MACOS_CERTIFICATE`,
`MACOS_CERTIFICATE_PASSWORD`, `MACOS_SIGN_IDENTITY`, `APPLE_ID`, `APPLE_TEAM_ID`,
`APPLE_APP_PASSWORD`.

## What changed from the original 2.3.4 sources

- `kernel/Makefile`: added `-fcommon` (globals defined in headers).
- `kernel/ran.c`: don't crash if `seed.txt` can't be written in the working directory.
- `frontend/Util/AppPaths.java` (new): locates bundled files and the per-user data folder.
- Java GUI: image, license, kernel and tree-tool paths go through `AppPaths`; external programs
  are started with argument lists (fixes paths with spaces); the kernel and NEIGHBOR run in the
  per-user data folder.
- The prebuilt macOS i386 binaries of NEIGHBOR / DRAWTREE are replaced by builds from source
  (DRAWTREE is not used by the GUI and is not built).

No changes were made to the statistical model or the MCMC code.

## Citing

If you use STRUCTURE, cite the original authors. Please do not cite this repository in place of
them.

- Pritchard JK, Stephens M, Donnelly P (2000). Inference of population structure using multilocus
  genotype data. *Genetics* 155:945–959.
- Falush D, Stephens M, Pritchard JK (2003). Inference of population structure using multilocus
  genotype data: linked loci and correlated allele frequencies. *Genetics* 164:1567–1587.
- Falush D, Stephens M, Pritchard JK (2007). Inference of population structure using multilocus
  genotype data: dominant markers and null alleles. *Molecular Ecology Notes* 7:574–578.
- Hubisz MJ, Falush D, Stephens M, Pritchard JK (2009). Inferring weak population structure with
  the assistance of sample group information. *Molecular Ecology Resources* 9:1322–1332.

If you publish a tree plot, also cite PHYLIP and the neighbor-joining method:

- Felsenstein J (2005). PHYLIP (Phylogeny Inference Package) version 3.6. Distributed by the
  author. Department of Genome Sciences, University of Washington, Seattle.
- Saitou N, Nei M (1987). The neighbor-joining method: a new method for reconstructing
  phylogenetic trees. *Molecular Biology and Evolution* 4:406–425.

## Credits and licensing

**STRUCTURE** was developed by Jonathan Pritchard, Matthew Stephens, Peter Donnelly, Daniel Falush
and Melissa Hubisz, with contributions from William Wen, Mike Trienis and Pall Melsted. The
original is described as free software; its distribution does not state a specific license.

**NEIGHBOR** (Mary Kuhner, John Yamato) and **DRAWTREE** (Joe Felsenstein) are part of PHYLIP,
© 1980–2008 University of Washington, distributed under the terms in
[`frontend/library/neighbor/COPYRIGHT`](frontend/library/neighbor/COPYRIGHT). In particular,
PHYLIP may only be redistributed free of charge and not as part of a revenue-generating product.
This repository contains modified versions, which are based on those programs.

The bundled **JAS** (Java Analysis Studio) and **Sun Jimi** libraries are included as supplied with
the original STRUCTURE distribution.
