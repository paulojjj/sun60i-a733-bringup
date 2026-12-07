#!/usr/bin/env python3
"""Build the Debian packages of a kernel built by scripts/build.sh (#53).

The lab VM has no dpkg, so the .deb files are written directly: a .deb is an `ar` archive with
`debian-binary`, `control.tar.gz` and `data.tar.gz`; every file is owned by root:root.

Usage: mkdeb.py <artifacts dir> [output dir]   (Image, dtbs/, modules.tar.gz, config, manifest.json)
Writes into the output dir (default: the artifacts dir):
  linux-image-<krel>_<version>_arm64.deb   kernel, DTBs, modules; hooks per Debian convention
  a733-extlinux_<version>_all.deb          boot menu hook (packaging/a733-extlinux/)
  aic8800-usb-modules-<krel>_<version>_arm64.deb   Wi-Fi driver, only if <artifacts>/aic8800/
                                           exists (scripts/build-aic8800.sh, #61)
"""
import calendar
import gzip
import io
import json
import os
import sys
import tarfile
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HOOK_DIR = os.path.join(ROOT, "packaging", "a733-extlinux")
MAINTAINER = "sun60i-a733-bringup <noreply@localhost>"


def tarinfo(name, size=0, mode=0o644, kind=tarfile.REGTYPE, mtime=0):
    ti = tarfile.TarInfo("./" + name.lstrip("./") if name not in (".", "./") else "./")
    ti.size, ti.mode, ti.type, ti.mtime = size, mode, kind, mtime
    ti.uid = ti.gid = 0
    ti.uname = ti.gname = "root"
    return ti


class Tar:
    """data/control tarball with parent directories added once, in order."""

    def __init__(self, mtime):
        self.buf = io.BytesIO()
        self.gz = gzip.GzipFile(fileobj=self.buf, mode="wb", mtime=mtime)
        self.tar = tarfile.open(fileobj=self.gz, mode="w", format=tarfile.GNU_FORMAT)
        self.dirs = set()
        self.mtime = mtime
        self.tar.addfile(tarinfo(".", mode=0o755, kind=tarfile.DIRTYPE, mtime=mtime))

    def _parents(self, path):
        parts = path.strip("/").split("/")[:-1]
        for i in range(1, len(parts) + 1):
            d = "/".join(parts[:i])
            if d not in self.dirs:
                self.dirs.add(d)
                self.tar.addfile(tarinfo(d + "/", mode=0o755, kind=tarfile.DIRTYPE, mtime=self.mtime))

    def add_bytes(self, path, data, mode=0o644):
        self._parents(path)
        self.tar.addfile(tarinfo(path, len(data), mode, mtime=self.mtime), io.BytesIO(data))

    def add_symlink(self, path, target):
        self._parents(path)
        ti = tarinfo(path, kind=tarfile.SYMTYPE, mode=0o777, mtime=self.mtime)
        ti.linkname = target
        self.tar.addfile(ti)

    def close(self):
        self.tar.close()
        self.gz.close()
        return self.buf.getvalue()


def ar_member(name, data, mtime):
    hdr = f"{name:<16}{mtime:<12}{0:<6}{0:<6}{'100644':<8}{len(data):<10}`\n".encode()
    assert len(hdr) == 60
    return hdr + data + (b"\n" if len(data) % 2 else b"")


def write_deb(path, control_files, data_tar, mtime):
    ctl = Tar(mtime)
    for name, (content, mode) in control_files.items():
        ctl.add_bytes(name, content.encode(), mode)
    with open(path, "wb") as f:
        f.write(b"!<arch>\n")
        f.write(ar_member("debian-binary", b"2.0\n", mtime))
        f.write(ar_member("control.tar.gz", ctl.close(), mtime))
        f.write(ar_member("data.tar.gz", data_tar, mtime))
    print(f"==> {path}")


def main():
    art = sys.argv[1] if len(sys.argv) > 1 else sys.exit(__doc__)
    out = sys.argv[2] if len(sys.argv) > 2 else art
    os.makedirs(out, exist_ok=True)
    man = json.load(open(os.path.join(art, "manifest.json")))
    krel = man["kernelrelease"]
    if "a733" not in krel:
        sys.exit(f"kernelrelease {krel!r} has no 'a733': the boot menu hook would ignore it")
    built = man.get("built_at", "")
    mtime = calendar.timegm(time.strptime(built, "%Y-%m-%dT%H:%M:%SZ")) if built else 0
    stamp = time.strftime("%Y%m%d%H%M%S", time.gmtime(mtime))
    sha = (man.get("repo_sha") or "unknown")[:12]
    version = f"{stamp}+g{sha}"  # sorts by build time
    profile = man.get("profile", "none")

    # --- kernel package -------------------------------------------------------------------
    data = Tar(mtime)
    data.add_bytes(f"boot/vmlinuz-{krel}", open(os.path.join(art, "Image"), "rb").read())
    data.add_bytes(f"boot/config-{krel}", open(os.path.join(art, "config"), "rb").read())
    for dtb in sorted(os.listdir(os.path.join(art, "dtbs"))):
        data.add_bytes(f"usr/lib/linux-image-{krel}/allwinner/{dtb}",
                       open(os.path.join(art, "dtbs", dtb), "rb").read())
    data.add_bytes(f"usr/share/doc/linux-image-{krel}/manifest.json",
                   open(os.path.join(art, "manifest.json"), "rb").read())
    if os.path.exists(os.path.join(art, "patches.txt")):
        data.add_bytes(f"usr/share/doc/linux-image-{krel}/patches.txt",
                       open(os.path.join(art, "patches.txt"), "rb").read())
    # modules.tar.gz holds lib/modules/<krel>/...; trixie is merged-/usr, so install under usr/.
    with tarfile.open(os.path.join(art, "modules.tar.gz")) as mt:
        for m in mt.getmembers():
            if not m.name.startswith("lib/modules/"):
                continue
            if m.issym() and os.path.basename(m.name) in ("build", "source"):
                continue  # point to the build VM's tree (#73 review)
            dest = "usr/" + m.name
            if m.issym():
                data.add_symlink(dest, m.linkname)
            elif m.isfile():
                data.add_bytes(dest, mt.extractfile(m).read(), m.mode & 0o777)
    kdata = data.close()

    pkg = f"linux-image-{krel}"
    control = f"""Package: {pkg}
Version: {version}
Architecture: arm64
Maintainer: {MAINTAINER}
Section: kernel
Priority: optional
Depends: kmod, a733-extlinux
Provides: linux-image
Description: Linux {krel} for the Radxa Cubie A7A (Allwinner A733)
 Built by sun60i-a733-bringup scripts/build.sh, repo {sha}, profile {profile}.
 Kernel /boot/vmlinuz-{krel}, DTBs in /usr/lib/linux-image-{krel}/, modules.
"""
    hooks = """#!/bin/sh
set -e
version={krel}
image=/boot/vmlinuz-{krel}
{extra}
if [ -d /etc/kernel/{d}.d ]; then
    run-parts --report --exit-on-error --arg="$version" --arg="$image" /etc/kernel/{d}.d
fi
exit 0
"""
    write_deb(os.path.join(out, f"{pkg}_{version}_arm64.deb"), {
        "control": (control, 0o644),
        "postinst": (hooks.format(krel=krel, d="postinst",
                                  extra='[ "$1" = configure ] && depmod "$version"'), 0o755),
        "postrm": (hooks.format(krel=krel, d="postrm",
                                extra='[ "$1" = remove ] || [ "$1" = purge ] || exit 0'), 0o755),
    }, kdata, mtime)

    # --- AIC8800 USB Wi-Fi modules (#61), when scripts/build-aic8800.sh ran --------------
    aic = os.path.join(art, "aic8800")
    if os.path.isdir(aic):
        info = dict(l.split(" ", 1) for l in open(os.path.join(aic, "info.txt")).read().splitlines())
        if info["kernelrelease"] != krel:
            sys.exit(f"aic8800 built for {info['kernelrelease']}, kernel is {krel}")
        a = Tar(mtime)
        for ko in sorted(f for f in os.listdir(aic) if f.endswith(".ko")):
            a.add_bytes(f"usr/lib/modules/{krel}/updates/aic8800/{ko}",
                        open(os.path.join(aic, ko), "rb").read())
        apkg = f"aic8800-usb-modules-{krel}"
        a.add_bytes(f"usr/share/doc/{apkg}/info.txt", open(os.path.join(aic, "info.txt"), "rb").read())
        acontrol = f"""Package: {apkg}
Version: {version}
Architecture: arm64
Maintainer: {MAINTAINER}
Section: kernel
Priority: optional
Depends: {pkg} (= {version}), aic8800-firmware, kmod
Conflicts: aic8800-usb-dkms
Description: AIC8800 USB Wi-Fi driver for Linux {krel} (prebuilt)
 Out-of-tree vendor driver from {info['source']} tag {info['tag']}
 (commit {info['commit'][:12]}), with the Debian and lab patches, built
 against this kernel. Firmware: Radxa's aic8800-firmware package.
"""
        dep = f'#!/bin/sh\nset -e\n{{cond}} && depmod {krel}\nexit 0\n'
        write_deb(os.path.join(out, f"{apkg}_{version}_arm64.deb"), {
            "control": (acontrol, 0o644),
            "postinst": (dep.format(cond='[ "$1" = configure ]'), 0o755),
            "postrm": (dep.format(cond='{ [ "$1" = remove ] || [ "$1" = purge ]; } && [ -d /usr/lib/modules/' + krel + ' ]'), 0o755),
        }, a.close(), mtime)

    # --- boot menu hook package -----------------------------------------------------------
    h = Tar(mtime)
    rd = lambda n: open(os.path.join(HOOK_DIR, n), "rb").read()  # noqa: E731
    h.add_bytes("usr/sbin/a733-extlinux-update", rd("a733-extlinux-update"), 0o755)
    h.add_bytes("etc/kernel/postinst.d/zz-a733-extlinux", rd("kernel-hook"), 0o755)
    h.add_bytes("etc/kernel/postrm.d/zz-a733-extlinux", rd("kernel-hook"), 0o755)
    h.add_bytes("etc/default/a733-extlinux", rd("default"), 0o644)
    hcontrol = f"""Package: a733-extlinux
Version: {version}
Architecture: all
Maintainer: {MAINTAINER}
Section: admin
Priority: optional
Depends: util-linux
Description: Cubie A7A boot menu entries for packaged kernels
 Keeps the entries trixie-pkg (newest) and trixie-pkg-prev (fallback) in the
 extlinux.conf of the boot partition (default /mnt/p3).
"""
    write_deb(os.path.join(out, f"a733-extlinux_{version}_all.deb"), {
        "control": (hcontrol, 0o644),
        "conffiles": ("/etc/default/a733-extlinux\n", 0o644),
        # Also refresh on install of the hook itself: if a kernel was configured first, its
        # postinst ran before the hook existed (#73 review).
        "postinst": ("#!/bin/sh\nset -e\n[ \"$1\" = configure ] && /usr/sbin/a733-extlinux-update\nexit 0\n", 0o755),
    }, h.close(), mtime)


if __name__ == "__main__":
    main()
