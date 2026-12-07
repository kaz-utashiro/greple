# greple: rc ファイルを Getopt::EX に探させる Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** greple の rc ファイルを、Getopt::EX::Loader の `PROGRAM => 'greple'` で探して読む (`~/.config/greple/greplerc` → `~/.config/greplerc` → `~/.greplerc`)。

**Architecture:** `script/greple:433` の `$rcloader->load(FILE => "$ENV{HOME}/.greplerc")` を `$rcloader->configure(PROGRAM => 'greple')` に置き換える。`--norc` と `GREPLE_NORC` の判定はそのまま残す。

**Tech Stack:** Perl、Test::More、t/runner (Runner.pm)、Minilla。

**Spec:** Getopt-EX `.superpowers/specs/2026-12-07-xdg-rcfile-design.md` (「これを使うツール」の greple)

## Global Constraints

- 必要な Getopt::EX は手元の master (fa80379) で、CPAN にはまだない。cpanfile の `Getopt::EX` の要求は、リリースのときに上げてコミットしない (minilla-release の規則)。
- そのため、新しいテストは `Getopt::EX::Loader::find_rcfile` がなければ skip する。手元では `PERL5LIB=~/Git/Getopt-EX/Getopt-EX/lib` で走らせる。
- テストは `HOME` と `XDG_CONFIG_HOME` を一時ディレクトリに固定する。
- コミットはローカルのみ。push、リリースはしない。

## Review Focus

1. `--norc` と `GREPLE_NORC` のとき、XDG 側の rc も読まない。
2. `GETOPTEX_NO_USER_SETTINGS=greple` で読まない (Getopt::EX の新しい動き)。
3. `~/.greplerc` しかない人は、これまでどおり読まれる。
4. `__PERL__` を含む rc が、XDG 側に置いても動く。
5. 古い Getopt::EX (3.05) では、`PROGRAM` が "Unknown option" の警告になる。cpanfile を上げるまでは、手元の新しい Getopt::EX で使う前提。

## Rulings

- `default_module` (`script/greple:525`) の `\.greplerc$` は、どこからも呼ばれていないので触らない。

---

### Task 1: PROGRAM で rc を読む

**Files:**
- Modify: `script/greple:429-434`
- Test: `t/22_rcfile.t` (新規)

- [ ] **Step 1: テストを書く** `t/22_rcfile.t`

`File::Temp` の一時ディレクトリを `HOME`、その下の `.config` を `XDG_CONFIG_HOME` にする。rc には `option default -c` (数を出す) を書き、`run('fox t/SAMPLE.txt')->stdout` が `"1\n"` か、`fox` を含む行かで、読まれたかを判定する。

```perl
plan skip_all => 'Getopt::EX with PROGRAM' unless defined &Getopt::EX::Loader::find_rcfile;
# 1. XDG/greple/greplerc → 読まれる
# 2. XDG 側がなく ~/.greplerc だけ → 読まれる
# 3. 両方 → XDG 側だけ (~/.greplerc には別の default、例えば -l を書き、効かないことを見る)
# 4. --norc → 読まれない
# 5. GREPLE_NORC=1 → 読まれない
# 6. GETOPTEX_NO_USER_SETTINGS=greple → 読まれない
# 7. XDG 側の rc に __PERL__ の節 (サブルーチン定義) があっても動く
```

- [ ] **Step 2: 失敗を確かめる**

Run: `PERL5LIB=~/Git/Getopt-EX/Getopt-EX/lib prove -l t/22_rcfile.t`
Expected: FAIL (1、3、7 が読まれない)

- [ ] **Step 3: 実装する**

`$rcloader->load(FILE => "$ENV{HOME}/.greplerc")` を `$rcloader->configure(PROGRAM => 'greple')` にする。コメント `## ~/.greplerc` を `## startup file` などに。

- [ ] **Step 4: 通ることを確かめる**

Run: `PERL5LIB=~/Git/Getopt-EX/Getopt-EX/lib prove -lr t`
Expected: 全部 PASS。古い Getopt::EX (`prove -lr t`) でも、t/22 は skip、ほかは PASS。

- [ ] **Step 5: コミット**

```bash
git add script/greple t/22_rcfile.t
git commit -m "Find the startup file by Getopt::EX, in ~/.config as well"
```

### Task 2: マニュアル

**Files:**
- Modify: `script/greple` (POD)、`minil.toml`
- Generated: `README.md`、`lib/App/Greple.pm` があれば (`minil build`)

- [ ] **Step 1: POD を直す**

- STARTUP の節 (3374 行あたり) を、`~/.config/greple/greplerc` を正式な置き場とし、`~/.config/greplerc`、`~/.greplerc` もこの順で探して最初の一つだけ読む、と書き直す。
- `--norc` (3196) と `GREPLE_NORC` (3350) の `F<~/.greplerc>` を「startup file」に。ENVIRONMENT に `GETOPTEX_NO_USER_SETTINGS` (L<Getopt::EX::Long/ENVIRONMENT>) を加える。
- 本文中の `F<.greplerc>` (1736、1946、2831、2957、2980、3098、3142、3473、3483、3513) は、その文意に合わせて「startup file」か `F<greplerc>` に。
- `minil.toml` に `[FileGatherer] exclude_match = [ '^\.superpowers/' ]`。

- [ ] **Step 2: ビルドとテスト**

Run: `minil build && PERL5LIB=~/Git/Getopt-EX/Getopt-EX/lib prove -lr t && podchecker script/greple`
Expected: PASS、`pod syntax OK`

- [ ] **Step 3: コミット**

```bash
git add script/greple README.md minil.toml .superpowers/plans
git commit -m "Document the startup file in ~/.config"
```
