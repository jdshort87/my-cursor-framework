#!/usr/bin/env bash
# Install Cursor rules from my-cursor-framework into projects or globally.
#
# Usage:
#   ./scripts/install-rules.sh --global [--bundle core]
#   ./scripts/install-rules.sh --target /path/to/project [--bundle python] [--link]
#   ./scripts/install-rules.sh --target /path/to/project --all
#   ./scripts/install-rules.sh --list-bundles

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FRAMEWORK_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
RULES_SRC="${FRAMEWORK_ROOT}/.cursor/rules"

declare -A BUNDLE_PATHS=(
  [core]="00-cursor-rules.mdc 01-mdc-guidelines.mdc"
  [docs]="readme-badges.mdc mermaid-best-practices.mdc medium jira"
  [python]="python husky"
  [web]="react typescript tailwind html shadcn vitest web-dev-config"
  [devops]="docker aws ansible bitbucket"
  [cpp]="cpp"
  [game]="phaser"
  [ai]="ollama"
  [misc]="makefile-best-practices.mdc"
)

ALL_BUNDLES=(core docs python web devops cpp game ai misc)

usage() {
  cat <<'EOF'
Install Cursor rules from my-cursor-framework.

Options:
  --global              Install into ~/.cursor/rules (applies across all projects)
  --target <path>       Install into a specific project directory
  --bundle <name>       Install a rule bundle (repeatable; default: core)
  --all                 Install every bundle
  --link                Symlink rules instead of copying (recommended for --global)
  --force               Overwrite existing files
  --dry-run             Show what would be installed without making changes
  --list-bundles        List available bundles and exit
  -h, --help            Show this help message

Bundles:
  core     Foundational rules (always recommended)
  docs     README badges, Mermaid, Medium, Jira formatting
  python   Python stack, UV deps, testing, aiogram, rich, smolagents
  web      React, TypeScript, Tailwind, HTML, shadcn, Vitest
  devops   Docker, AWS CDK/Copilot, Ansible, Bitbucket
  cpp      C++ architecture and style rules
  game     Phaser 3 game development
  ai       Ollama LLM integration
  misc     Makefile best practices

Examples:
  ./scripts/install-rules.sh --global --bundle core --link
  ./scripts/install-rules.sh --target ~/projects/my-app --bundle python --bundle web
  ./scripts/install-rules.sh --target ~/projects/my-app --all
EOF
}

log() {
  printf '%s\n' "$*"
}

die() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}

list_bundles() {
  for bundle in "${ALL_BUNDLES[@]}"; do
    printf '%s: %s\n' "$bundle" "${BUNDLE_PATHS[$bundle]}"
  done
}

resolve_item_path() {
  local item="$1"
  local candidate="${RULES_SRC}/${item}"

  if [[ -e "$candidate" ]]; then
    printf '%s\n' "$candidate"
    return 0
  fi

  if [[ -e "${candidate}.mdc" ]]; then
    printf '%s\n' "${candidate}.mdc"
    return 0
  fi

  return 1
}

install_item() {
  local src="$1"
  local dest_root="$2"
  local use_link="$3"
  local force="$4"
  local dry_run="$5"
  local rel="${src#"${RULES_SRC}/"}"
  local dest="${dest_root}/${rel}"

  if [[ -e "$dest" && "$force" != "true" ]]; then
    log "  skip (exists): ${rel}"
    return 0
  fi

  if [[ "$dry_run" == "true" ]]; then
    if [[ "$use_link" == "true" ]]; then
      log "  would link: ${rel}"
    else
      log "  would copy: ${rel}"
    fi
    return 0
  fi

  mkdir -p "$(dirname "$dest")"

  if [[ -e "$dest" && "$force" == "true" ]]; then
    rm -rf "$dest"
  fi

  if [[ "$use_link" == "true" ]]; then
    ln -sfn "$src" "$dest"
    log "  linked: ${rel}"
  else
    if [[ -d "$src" ]]; then
      cp -a "$src" "$dest"
    else
      cp -a "$src" "$dest"
    fi
    log "  copied: ${rel}"
  fi
}

install_bundle() {
  local bundle="$1"
  local dest_root="$2"
  local use_link="$3"
  local force="$4"
  local dry_run="$5"

  [[ -n "${BUNDLE_PATHS[$bundle]+x}" ]] || die "Unknown bundle: ${bundle}"

  log "Installing bundle: ${bundle}"
  for item in ${BUNDLE_PATHS[$bundle]}; do
    local src
    if ! src="$(resolve_item_path "$item")"; then
      die "Bundle item not found: ${item}"
    fi

    if [[ -d "$src" ]]; then
      while IFS= read -r -d '' file; do
        install_item "$file" "$dest_root" "$use_link" "$force" "$dry_run"
      done < <(find "$src" -type f -name '*.mdc' -print0)
    else
      install_item "$src" "$dest_root" "$use_link" "$force" "$dry_run"
    fi
  done
}

main() {
  local mode=""
  local target=""
  local use_link="false"
  local force="false"
  local dry_run="false"
  local install_all="false"
  local -a selected_bundles=()

  if [[ ! -d "$RULES_SRC" ]]; then
    die "Rules source not found at ${RULES_SRC}"
  fi

  if [[ $# -eq 0 ]]; then
    usage
    exit 0
  fi

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --global)
        mode="global"
        shift
        ;;
      --target)
        [[ $# -ge 2 ]] || die "--target requires a path"
        mode="project"
        target="$2"
        shift 2
        ;;
      --bundle)
        [[ $# -ge 2 ]] || die "--bundle requires a name"
        selected_bundles+=("$2")
        shift 2
        ;;
      --all)
        install_all="true"
        shift
        ;;
      --link)
        use_link="true"
        shift
        ;;
      --force)
        force="true"
        shift
        ;;
      --dry-run)
        dry_run="true"
        shift
        ;;
      --list-bundles)
        list_bundles
        exit 0
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        die "Unknown option: $1"
        ;;
    esac
  done

  local dest_root=""
  case "$mode" in
    global)
      dest_root="${HOME}/.cursor/rules"
      ;;
    project)
      [[ -n "$target" ]] || die "Project target path is required"
      target="$(cd "$target" && pwd)"
      dest_root="${target}/.cursor/rules"
      ;;
    *)
      die "Specify --global or --target <path>"
      ;;
  esac

  if [[ "$install_all" == "true" ]]; then
    selected_bundles=("${ALL_BUNDLES[@]}")
  elif [[ ${#selected_bundles[@]} -eq 0 ]]; then
    selected_bundles=(core)
  fi

  log "Framework: ${FRAMEWORK_ROOT}"
  log "Destination: ${dest_root}"
  log "Mode: ${mode} | link=${use_link} | force=${force} | dry_run=${dry_run}"
  log "Bundles: ${selected_bundles[*]}"

  if [[ "$dry_run" != "true" ]]; then
    mkdir -p "$dest_root"
  fi

  for bundle in "${selected_bundles[@]}"; do
    install_bundle "$bundle" "$dest_root" "$use_link" "$force" "$dry_run"
  done

  log "Done."
}

main "$@"
