# omarchy-nvim: Omarchy's LazyVim configuration, with its plugins already
# cloned, seeded into new users' homes from /etc/skel. Omarchy ships it from
# its own repo (pkgs.omarchy.org); kiln builds it from
# pkgbuilds/omarchy-nvim/PKGBUILD in omacom/omarchy-pkgs at the v4.0.4 release.
#
# Omarchy calls it arch=any, but the build runs nvim, and mason downloads
# shfmt and stylua for the build host's architecture into the plugin cache,
# so the package is built per architecture.
#
# %build clones the plugins from GitHub, as the PKGBUILD's does: the network
# must be up. lazy-lock.patch pins every plugin to the commit Omarchy shipped.
%global starter_commit 803bc181d7c0d6d5eeba9274d9be49b287294d99
%global omarchy_pkgs_commit 5fe236736607b1a9f6df3c3a4b364515f70eed53
%global omarchy_pkgs_raw https://raw.githubusercontent.com/omacom/omarchy-pkgs/%{omarchy_pkgs_commit}/pkgbuilds/%{name}

# The plugin cache is upstream's files, shipped as cloned: no stripping, no
# debuginfo, no shebang or bytecode rewriting, and no dependencies generated
# from the scripts and binaries inside it.
%global debug_package %{nil}
%global __os_install_post %{nil}
%global __requires_exclude_from ^%{_sysconfdir}/skel/.*$
%global __provides_exclude_from ^%{_sysconfdir}/skel/.*$

Name:           omarchy-nvim
Version:        2026.8.13
Release:        1.kiln%{?dist}
Summary:        Pre-built LazyVim configuration with cached plugins
License:        MIT
URL:            https://github.com/LazyVim/LazyVim
# The PKGBUILD fetches refs/heads/main.tar.gz (sha256 d865d502...e17488),
# which is this commit; the archive by commit has a different top directory,
# so a different hash, and does not move.
Source0:        https://github.com/LazyVim/starter/archive/%{starter_commit}.tar.gz#/%{name}-%{version}.tar.gz
Source1:        %{omarchy_pkgs_raw}/lazyvim.json
Source2:        %{omarchy_pkgs_raw}/lua/config/options.lua
Source3:        %{omarchy_pkgs_raw}/lua/config/remote_clipboard.lua
Source4:        %{omarchy_pkgs_raw}/lua/plugins/all-themes.lua
Source5:        %{omarchy_pkgs_raw}/lua/plugins/disable-news-alert.lua
Source6:        %{omarchy_pkgs_raw}/lua/plugins/omarchy-theme-hotreload.lua
Source7:        %{omarchy_pkgs_raw}/lua/plugins/snacks-animated-scrolling-off.lua
Source8:        %{omarchy_pkgs_raw}/plugin/after/transparency.lua
Source9:        %{omarchy_pkgs_raw}/omarchy-nvim-setup
# Adds lazy-lock.json to the starter: the lockfile Omarchy's 2026.8.13-1
# package shipped, so :Lazy restore checks out the same plugin commits.
Patch0:         lazy-lock.patch
# Omarchy's own later fix: the monokai-pro fork v4.0.4 names is gone.
Patch1:         monokai-pro-upstream.patch

BuildRequires:  neovim >= 0.9.0
BuildRequires:  git-core
BuildRequires:  gcc
BuildRequires:  tree-sitter-cli
BuildRequires:  /usr/bin/node
BuildRequires:  /usr/bin/npm
BuildRequires:  curl
BuildRequires:  unzip
BuildRequires:  gzip
BuildRequires:  tar

Requires:       neovim >= 0.9.0
Requires:       git-core
# omarchy-nvim-setup runs xdg-mime under set -e.
Requires:       xdg-utils

%description
Omarchy's Neovim setup: the LazyVim starter with Omarchy's options, its
theme plugins and hot-reload, and every plugin already cloned, seeded into
new users' homes through /etc/skel. omarchy-nvim-setup copies it into an
existing home; omarchy-nvim-refresh backs up and replaces it.

%prep
%setup -q -n starter-%{starter_commit}
install -Dpm0644 %{SOURCE1} lazyvim.json
install -Dpm0644 %{SOURCE2} lua/config/options.lua
install -Dpm0644 %{SOURCE3} lua/config/remote_clipboard.lua
install -Dpm0644 %{SOURCE4} lua/plugins/all-themes.lua
install -Dpm0644 %{SOURCE5} lua/plugins/disable-news-alert.lua
install -Dpm0644 %{SOURCE6} lua/plugins/omarchy-theme-hotreload.lua
install -Dpm0644 %{SOURCE7} lua/plugins/snacks-animated-scrolling-off.lua
install -Dpm0644 %{SOURCE8} plugin/after/transparency.lua
%autopatch -p1

%build
export HOME="%{_builddir}/build-home"
export XDG_CONFIG_HOME="${HOME}/.config"
export XDG_DATA_HOME="${HOME}/.local/share"
export XDG_STATE_HOME="${HOME}/.local/state"
export XDG_CACHE_HOME="${HOME}/.cache"
rm -rf "${HOME}"
mkdir -p "${XDG_CONFIG_HOME}" "${XDG_DATA_HOME}" "${XDG_STATE_HOME}" "${XDG_CACHE_HOME}"
cp -a . "${XDG_CONFIG_HOME}/nvim"

# The PKGBUILD runs :Lazy sync, which moves every plugin to its newest
# commit. Here the first start clones them (and rewrites the lockfile with
# what it cloned); :Lazy restore then checks out the pinned commits.
nvim --headless "+Lazy! install" "+qa!" || true
cp -p lazy-lock.json "${XDG_CONFIG_HOME}/nvim/lazy-lock.json"
nvim --headless "+Lazy! restore" "+qa!" || true
cmp lazy-lock.json "${XDG_CONFIG_HOME}/nvim/lazy-lock.json"
sed -n 's/^  "\([^"]*\)": { "branch": "[^"]*", "commit": "\([0-9a-f]*\)" },\{0,1\}$/\1 \2/p' lazy-lock.json |
  while read -r plugin commit; do
    test "$(git -C "${XDG_DATA_HOME}/nvim/lazy/${plugin}" rev-parse HEAD)" = "${commit}"
  done

# LazyVim's mason setup starts installing shfmt and stylua, at their newest
# versions, and nvim exits mid-download. Install the versions Omarchy's
# 2026.8.13-1 package holds instead, from a script that waits for them.
cat > "%{_builddir}/mason-pin.lua" <<'EOF'
vim.opt.runtimepath:prepend(vim.fn.stdpath("data") .. "/lazy/mason.nvim")
require("mason").setup()
local registry = require("mason-registry")
local pins = { shfmt = "v3.13.1", stylua = "v2.5.2" }
local pending, failed, refreshed = 0, {}, false
registry.refresh(function() refreshed = true end)
vim.wait(300000, function() return refreshed end, 200)
for name, version in pairs(pins) do
  pending = pending + 1
  registry.get_package(name):install({ version = version, force = true }, function(ok, err)
    if not ok then table.insert(failed, name .. ": " .. tostring(err)) end
    pending = pending - 1
  end)
end
if not vim.wait(900000, function() return pending == 0 end, 200) then
  table.insert(failed, "timed out")
end
if #failed > 0 then
  io.stderr:write(table.concat(failed, "\n") .. "\n")
  vim.cmd("cquit 1")
end
vim.cmd("qall")
EOF
rm -rf "${XDG_DATA_HOME}/nvim/mason"
nvim --headless -u NONE -l "%{_builddir}/mason-pin.lua"
for tool in shfmt stylua; do
    test -e "${XDG_DATA_HOME}/nvim/mason/bin/${tool}"
done

# slim_lazy_repos from the PKGBUILD, line for line.
for dir in "${XDG_DATA_HOME}"/nvim/lazy/*/; do
    [[ -d "$dir/.git" ]] || continue
    git -C "$dir" sparse-checkout set --no-cone '/*' '!/test/' '!/tests/' '!/spec/'
    git -C "$dir" for-each-ref --format='%%(refname)' refs/remotes refs/tags |
      while IFS= read -r ref; do
        [[ $ref == refs/remotes/origin/HEAD ]] && continue
        git -C "$dir" update-ref -d "$ref"
      done
    rm -f "$dir/.git/FETCH_HEAD" "$dir/.git/ORIG_HEAD"
    {
      git -C "$dir" rev-parse HEAD
      git -C "$dir" for-each-ref --format='%%(objectname)' refs/heads
    } | sort -u >"$dir/.git/shallow"
    git -C "$dir" reflog expire --expire=all --all
    git -C "$dir" config --unset-all remote.origin.promisor || true
    git -C "$dir" config --unset-all remote.origin.partialclonefilter || true
    rm -f "$dir/.git/objects/pack/"*.promisor "$dir/.git/objects/info/commit-graph"
    rm -rf "$dir/.git/objects/info/commit-graphs"
    git -C "$dir" -c gc.writeCommitGraph=false gc --prune=now --quiet
done

%install
data="%{_builddir}/build-home/.local/share/nvim"
pkg="%{buildroot}%{_datadir}/%{name}"
skel="%{buildroot}%{_sysconfdir}/skel"

install -dm755 "${pkg}"
cp -a "%{_builddir}/build-home/.config/nvim" "${pkg}/config"
cp -a "${data}" "${pkg}/data"
rm -rf "${pkg}/data/site"/*
mkdir -p "${pkg}/data/site"

chmod -R 755 "${pkg}"
find "${pkg}" -type f -exec chmod 644 {} \;

# restore_lazy_worktrees from the PKGBUILD: put the plugins' file modes back.
for dir in "${pkg}"/data/lazy/*/; do
    [[ -d "$dir/.git" ]] || continue
    git --git-dir="$dir/.git" --work-tree="$dir" restore .
done
# The chmod above also takes the executable bit off the tools mason
# installed; put it back on each one mason/bin links to.
for link in "${pkg}"/data/mason/bin/*; do
    chmod 755 "$(readlink -f "${link}")"
done

install -dm755 "${skel}/.config" "${skel}/.local/share"
cp -a "${pkg}/config" "${skel}/.config/nvim"
cp -a "${pkg}/data" "${skel}/.local/share/nvim"
ln -snf ../../../../.local/state/omarchy/current/theme/neovim.lua \
    "${skel}/.config/nvim/lua/plugins/theme.lua"
rm -rf "${pkg}/data"

install -Dpm0755 %{SOURCE9} %{buildroot}%{_bindir}/omarchy-nvim-setup
ln -s omarchy-nvim-setup %{buildroot}%{_bindir}/omarchy-nvim-refresh

%files
%{_bindir}/omarchy-nvim-setup
%{_bindir}/omarchy-nvim-refresh
%{_datadir}/%{name}/
%config(noreplace) %{_sysconfdir}/skel/.config/nvim/
%config(noreplace) %{_sysconfdir}/skel/.local/share/nvim/

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 2026.8.13-1.kiln
- Package the release Omarchy v4.0.4 ships (omarchy-nvim 2026.8.13-1 in pkgs.omarchy.org)
