# repo-gc
export PATH="$HOME/.zshrc.d/bin:$PATH"

# Where repo-gc looks for repositories, and how idle a repo must be before
# its dependencies and build output are considered disposable.
export REPO_GC_ROOT="$HOME/Documents/Repositories"
export REPO_GC_DAYS=21
export REPO_GC_CACHE_DAYS=30

# Show what could be freed without deleting anything.
alias gc-check='repo-gc'
