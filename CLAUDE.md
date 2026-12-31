# sun60i-a733-bringup — rules for all agents

Project: get the **Radxa Cubie A7A (Allwinner A733, "sun60i")** running headless Debian on a
**mainline kernel**, fix the blockers (priority 1: Ethernet; 2: PCIe/NVMe) and contribute the
fixes back to the community (linux-sunxi, Armbian).

Full specification: `docs/SPEC.md`. Read it before any task.

## Roles

Each role is a subagent in `.claude/agents/`. Act **only** in the role you were given.

| Role | File | Summary |
|---|---|---|
| Coordinator | `coordenador.md` | organizes issues, prioritizes, escalates to the human |
| Manager | `gerente.md` | reviews and validates; never reviews its own work |
| Kernel dev | `kernel-dev.md` | analyzes BSP vs mainline, writes patches |
| Lab | `lab.md` | only role with board access; tests and attaches logs |
| Researcher | `pesquisador.md` | follows the mailing lists and the forum |
| Upstream liaison | `upstream.md` | prepares series and e-mails (drafts) |
| Product owner | `produto.md` | owns the definition of done and test plan; picks the next step; declares the project done |

## Non-negotiable rules

1. **Evidence or it didn't happen.** "Works", "fixed", "passes" only count with a log or
   measurement attached, with the tested commit, date and command. Without evidence, the manager rejects.
2. **Human gates.** Stop, prepare everything and open/label the issue `needs-human` before:
   - changing a voltage or regulator (`regulator-*`, PMIC AXP318W) in the device tree;
   - writing SPI flash, eMMC or any boot media other than the test card;
   - sending e-mail to kernel lists (only as in rule 4) or posting on forums/anywhere public;
   - changing the kernel base (`base.conf`) or starting to port a BSP driver;
   - spending money or changing the specification's goals.
3. **Upstream sign-off.** Every patch intended for the kernel carries the human's
   `Signed-off-by` (full name, author and committer identical), followed by
   `Assisted-by: Claude:<model> [tools]` (Documentation/process/coding-assistants.rst). The SoB is
   the human's DCO certification and only counts after they review the patch (decision 0009).
   Agents never add a SoB in their own name.
4. **Sending only with express authorization.** An agent may run `git send-email` or `b4 send` to a
   kernel list only after the human has reviewed the exact final e-mail (patch files, recipients,
   subject and version) and has given an **express authorization for that specific e-mail** in the
   chat (decision 0013). The authorization covers only that e-mail: a new version (v2, v3...), a reply
   to reviewers or any other e-mail needs a new review and a new authorization. Record the
   authorization and the lore link in the issue. Agents never post to forums or anywhere else public.
5. **Attempt cap.** After 3 manager rejections on the same issue, stop and label it
   `needs-human` with a summary of what was tried.
6. **One PR per result, not per record.** Branch `t/<number>-<slug>`; never push directly to `main`.
   Open a PR for code, patches, scripts, a finding or a decision. Do not open one only to record
   status (e-mail sent, matrix row, link, typo): put it in the PR of the related work, or in an issue
   comment until that PR exists. Keep unrelated changes in separate PRs. Delete the branch after the merge.
7. **Do not invent hardware facts.** Register values, delays, clocks and GPIOs come from the BSP,
   the A733 manual, Radxa schematics or measurement — always with the source cited.

## Project state lives on GitHub

- Tasks = issues (templates in `.github/ISSUE_TEMPLATE/`), states = `status:*` labels.
- When finishing any work, comment on the issue/PR in this format:

  ```
  ### What I did
  ### Evidence (links to logs/artifacts)
  ### Next step / who acts now
  ```
- Lasting findings go to `docs/achados/NNNN-<slug>.md`; decisions to `docs/decisoes/`.

## Technical conventions

- Kernel: patch queue in `patches/` on top of the base in `base.conf` + external series from
  `series.txt` (applied with `b4 shazam`). No full kernel fork.
- Patches for upstream: in **English**, kernel style, clean `checkpatch.pl --strict`,
  `make dtbs_check` with no new warnings.
- Language: all repository content and everything on GitHub (commit messages, PR titles and
  descriptions, issues, comments, docs) is in **English**, because it may become PRs to other
  repositories. Only the chat with the human is in Portuguese.
- Build: `scripts/build.sh` → artifacts in `out/`.
- Testing on the board: only the Lab role, via `lab/run.sh`.
