# atcoder-kit

A C++ environment for [AtCoder](https://atcoder.jp/) on Apple Silicon Macs, installed with
[mise](https://mise.jdx.dev/). It gives you:

- `ac`, a command that downloads samples, builds, tests and prepares submissions
- Three build profiles: debug checks, a build close to the judge, and sanitizers
- [AtCoder Library](https://github.com/atcoder/ac-library) (ACL) v1.6, the version on the judge, and
  [cpp-dump](https://github.com/sassan-dev/cpp-dump) for debug output
- A project template with settings for clangd and [Zed](https://zed.dev/)

This is an unofficial project. It is not affiliated with AtCoder Inc.

## Setup

You need an Apple Silicon Mac and mise.

1. Make a folder for your solutions and write the project files into it.

   ```sh
   mkdir ~/atcoder && cd ~/atcoder
   mise exec github:hirunefu/atcoder-kit@0.1.1 -- ac init
   ```

   `ac init` never overwrites a file. If the folder already has a `mise.toml`, copy what you need from
   [`template/mise.toml`](template/mise.toml).

2. Install the tools: `ac`, cpg, oj, aclogin, uv, GCC 15 and the Xcode Command Line Tools. Some of them
   go to `/opt/homebrew/bin`, so add that to your `PATH` first if you have never used Homebrew.

   ```sh
   mise trust && mise bootstrap
   ```

   If you do not want mise to install Homebrew packages, install `gcc@15`, `gnu-time` and `uv` yourself,
   and then run `mise install` instead.

3. Check that `ac version` prints a version number. macOS has another command called `ac`
   (`/usr/sbin/ac`), and it runs instead unless mise is
   [activated in your shell](https://mise.jdx.dev/getting-started.html). `mise exec -- ac` always
   runs this one.

4. To download the problems of a running contest, log in to AtCoder in your browser, run `ac login` and
   paste the value of the `REVEL_SESSION` cookie from the developer tools. AtCoder's login page uses
   Cloudflare Turnstile, so a command cannot log in for you. Run `ac login` again when the session
   expires.

## Usage

```sh
ac new abc400                             # Create atcoder/contests/abc400/ with the samples
cd atcoder/contests/abc400/a_abc400_a
$EDITOR main.cpp
ac test main.cpp                          # Check the samples
ac submit main.cpp                        # Copy the code and open the submission page
```

| Command | What it does |
| --- | --- |
| `ac init [dir]` | Write the project files into a folder. Files that already exist are kept |
| `ac new <contest>` | Create a folder for each problem, with the template and the samples |
| `ac login` | Log in cpg and oj with the session of your browser |
| `ac test [-p profile] <file>` | Build and check the samples |
| `ac run [-p profile] <file>` | Build and run, reading standard input |
| `ac stress <file> [count]` | Compare with a brute-force solution on random inputs |
| `ac interactive <file>` | Test an interactive problem with a judge that you write |
| `ac submit <file>` | Check that the code compiles as on the judge, copy it and open the submission page |
| `ac build [-p profile] [-o output] <file>` | Build only |

`ac test` passes the arguments after `--` to `oj test`. For example, `ac test main.cpp -- -e 1e-6` allows
an error of 10^-6, and `ac test -p fast main.cpp -- --tle 2` fails a case that takes more than 2 seconds.

`ac submit` does not submit by itself, because AtCoder has a CAPTCHA on the submission page too. Choose
"C++23 (GCC 15.2.0)" and paste the code.

### Profiles

| Profile | Compiler | Main flags |
| --- | --- | --- |
| `debug` (default) | g++-15 | `-O0 -g -D_GLIBCXX_DEBUG -D_GLIBCXX_DEBUG_PEDANTIC -DLOCAL` |
| `fast` | g++-15 | `-O2 -DATCODER -DONLINE_JUDGE` |
| `san` | clang++ | `-O1 -g -fsanitize=address,undefined -D_LIBCPP_HARDENING_MODE=_LIBCPP_HARDENING_MODE_DEBUG -DLOCAL` |

- `debug` finds mistakes such as out-of-range access to a `vector`. It defines `LOCAL`, so `dump(x, y)`
  prints variables to standard error. In the other builds, `dump` does nothing.
- `fast` is close to the judge. Use it to measure time.
- `san` finds what `debug` cannot, such as signed integer overflow. GCC on macOS does not have these
  sanitizers, so this profile uses clang++.

`san` also defines `LOCAL`. The first `debug` or `fast` build takes a few seconds more, because it
precompiles `bits/stdc++.h` into `~/.cache/atcoder-kit/`.

### Random tests

The first `ac stress main.cpp` creates `gen.py`, which writes a random input, and `naive.cpp`, a slow
solution that is certainly correct. Edit both and run the command again. It makes 100 inputs by default
and stops at the first one where the answers differ.

### Interactive problems

The first `ac interactive main.cpp` creates `judge.py`. Edit it to talk to your solution over standard
input and output, and to exit with 0 only if the answer is correct.

### Zed

Open the project folder in Zed and trust it. The tasks for `ac` are then in "task: spawn" in the command
palette. To run them with keys, add this to `~/.config/zed/keymap.json`:

```json
[
  {
    "context": "Workspace",
    "bindings": {
      "cmd-r": ["task::Spawn", { "task_name": "AtCoder: test" }],
      "cmd-ctrl-enter": ["task::Spawn", { "task_name": "AtCoder: submit" }]
    }
  }
]
```

The project settings turn off all AI features of Zed while the folder is open. See the next section for
the reason.

## AtCoder's rules on generative AI

AtCoder restricts generative AI, including AI code completion, while ABC, ARC and AGC are running. Read
[the rules](https://info.atcoder.jp/entry/llm-rules-ja) (in Japanese) before you take part.

Code that was written with generative AI before a contest is allowed if it was already public on the web
when the contest started and your submission has a URL for it. The rules give a link to a GitHub
repository as an example.

This kit, including the template, was written with generative AI. The template therefore starts with this
line:

```cpp
// Template: https://github.com/hirunefu/atcoder-kit
```

**Keep this line in what you submit.** If you change the template with generative AI, publish your version
before the contest and link to that instead.

## Customizing

`ac init` copies the template into your project, and the copies are yours to edit:

| File | Contents |
| --- | --- |
| `.cpg/problem_template/main.cpp` | The code that every new problem starts with |
| `.cpg/skeleton/` | `gen.py`, `naive.cpp` and `judge.py` |
| `.cpg/config.toml` | Settings for cpg |
| `.clang-format`, `.clangd`, `compile_flags.txt` | Formatting, warnings and include paths for the editor |
| `.zed/` | Settings and tasks for Zed |
| `mise.toml` | Versions of the tools |

`.atcoder-kit` is a link to the installed kit, so that clangd can find the headers. `ac` updates it, and
`.gitignore` keeps it out of Git.

To use other compilers, set `AC_GXX` and `AC_CLANGXX`.

To update the kit, run `mise upgrade --bump github:hirunefu/atcoder-kit`. Your copies of the template do
not change. By default, mise ignores releases that are less than 24 hours old. To install one of those,
name the version, as in `mise use github:hirunefu/atcoder-kit@0.1.1`.

## Differences from the judge

- The judge is x86_64 Linux and your Mac is arm64 macOS, so running times are only a guide.
- ACL is the only third-party library. Code that uses Boost, for example, does not compile locally.
- `import std;` does not work locally.
- `san` uses libc++, so it cannot compile code that uses GCC extensions such as `__gnu_pbds`.

## Development

```sh
git clone --recurse-submodules https://github.com/hirunefu/atcoder-kit
cd atcoder-kit
mise trust && mise bootstrap
mise run lint
mise run test
```

To release, change `VERSION` and the version in this file, commit, and push a tag such as `v0.1.0`. The release workflow runs the tests
and publishes the archive that mise installs.

## License

- The files in `template/` are under [CC0 1.0](template/LICENSE), so you can submit code based on them
  without a copyright notice. The URL line above is for AtCoder's rules, not for the license.
- Everything else that was written for this repository is under the [MIT License](LICENSE).
- The release archive includes ACL (CC0 1.0) and cpp-dump (MIT). See
  [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
