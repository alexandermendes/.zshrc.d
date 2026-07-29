# .bashrc.d

Clone:

```
git clone https://github.com/alexandermendes/.zshrc.d ~/.zshrc.d
```

Set permissions:

```
chmod 700 ~/.zshrc.d
```

Add the code below to your `~/.zshrc` file.

```bash
for file in ~/.zshrc.d/*.zshrc;
do
 source "$file"
done
```

Install [oh-my-zsh](https://ohmyz.sh/) and [Homebrew](https://brew.sh/), then:

```
brew update
brew install autojump
```

Source:

```
. ~/.zshrc
```

## repo-gc

`bin/repo-gc` reclaims disk space from local repositories and from the
package-manager caches that grow without limit (`~/Library/Caches/Yarn`,
`~/.npm`, `~/.gradle`, Xcode's derived data and device symbols).

It is a dry run unless you pass `--apply`:

```
repo-gc                 # report what could be freed
repo-gc --apply         # free it
repo-gc repos --apply   # repositories only
repo-gc caches --apply  # global caches only
```

Dependencies and build output are only removed from repositories with no
commits and no uncommitted changes in `REPO_GC_DAYS` (default 21). Names that
can also be real source — `build`, `dist`, `Pods` — additionally have to be
git-ignored before they are touched. See `repo-gc --help` for the rest.

To run it weekly, symlink the launch agent and load it:

```
ln -s ~/.zshrc.d/launchd/com.alexandermendes.repo-gc.plist ~/Library/LaunchAgents/
launchctl load ~/Library/LaunchAgents/com.alexandermendes.repo-gc.plist
```
