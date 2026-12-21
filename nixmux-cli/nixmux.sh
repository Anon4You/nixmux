#!@bash@/bin/bash

# Copyright (c) 2019-2024, see AUTHORS. Licensed under MIT License, see LICENSE.

PATH=@coreutils@/bin:@nix@/bin:${PATH:+:}$PATH

set -eu
set -o pipefail

NIXMUX_VERSION="@version@"
PROFILE_DIRECTORY="/nix/var/nix/profiles/nixmux"

if [[ -t 1 || -t 2 ]] && [[ -z "${NO_COLOR:-}" ]]; then
    C_RESET=$'\e[0m'; C_BOLD=$'\e[1m'; C_RED=$'\e[1;31m'
    C_GREEN=$'\e[1;32m'; C_YELLOW=$'\e[1;33m'; C_CYAN=$'\e[1;36m'
else
    C_RESET=""; C_BOLD=""; C_RED=""; C_GREEN=""; C_YELLOW=""; C_CYAN=""
fi

case "$(basename "$0")" in
    nix-switch) set -- switch "$@" ;;
    nix-build) set -- build "$@" ;;
    nix-rollback) set -- rollback "$@" ;;
    nix-gens) set -- generations "$@" ;;
esac

function errorEcho() {
    >&2 echo "${C_RED}$*${C_RESET}"
}

function setupPasstroughOpts() {
    if [[ -v VERBOSE ]]; then
        PASSTHROUGH_OPTS+=(--show-trace)
    fi

    if [[ -n "$CONFIG_FILE" ]]; then
        PASSTHROUGH_OPTS+=(--argstr config "$(realpath "$CONFIG_FILE")")
    fi
}

function nixActivationPackage() {
    local command="$1"
    local extraArgs=("${@:2}"
                     --extra-experimental-features nix-command
                     "${PASSTHROUGH_OPTS[@]}")
    if [[ -n "${FLAKE_CONFIG_URI}" ]]; then
        extraArgs+=(--impure "${FLAKE_CONFIG_URI}.activationPackage")
    else
        extraArgs+=(--file "<nixmux/modules>" activationPackage)
    fi

    nix "${command}" "${extraArgs[@]}"
}


function doBuild() {
    if [[ -v DRY_RUN ]]; then
        echo "${C_CYAN}Dry run: would build activation package:${C_RESET}"
        nixActivationPackage build --dry-run
        return
    fi
    echo "${C_CYAN}Building activation package...${C_RESET}"
    nixActivationPackage build
}

function doGenerations() {
    nix-env --profile $PROFILE_DIRECTORY --list-generations
}

function doHelp() {
    echo "${C_CYAN}Usage: $0 [OPTION] COMMAND${C_RESET}"
    echo
    echo "${C_BOLD}Options${C_RESET}"
    echo
    echo "  -h|--help         Print this help"
    echo "  -V|--version      Print the nixmux version"
    echo "  -n|--dry-run      Do a dry run, only prints what actions would be taken"
    echo "  -v|--verbose      Verbose output"
    echo "  -f|--file FILE    Path to config file"
    echo "  -F|--flake FLAKE  Path to flake and device name (e.g. path/to/flake#device),"
    echo "                    device 'default' will be used if no attribute name is given"
    echo
    echo "Options passed on to nix build"
    echo
    echo "  -I|--include PATH"
    echo "  --builders BUILDERS"
    echo "  --cores NUM"
    echo "  --keep-failed"
    echo "  --keep-going"
    echo "  --max-jobs NUM"
    echo "  --option NAME VALUE"
    echo "  --override-input INPUT URL"
    echo "  --show-trace"
    echo
    echo "${C_BOLD}Commands${C_RESET}"
    echo
    echo "  generations     Show all generations"
    echo
    echo "  help            Print this help"
    echo
    echo "  rollback        Rollback and activate configuration"
    echo
    echo "  build           Build configuration"
    echo
    echo "  switch          Build and activate configuration"
    echo
    echo "  switch-generation NUM"
    echo "                  Switch generation and activate configuration"
}

function doSwitch() {
    if [[ -e "$HOME/.config/nixmux/flake.nix" && -z "${FLAKE_CONFIG_URI}" ]]; then
        echo -n "${C_YELLOW}~/.config/nixmux/flake.nix exists, "
        echo -n "you might've intended to run "
        echo "\`nixmux switch --flake ~/.config/nixmux\`${C_RESET}"
    fi

    if [[ -v DRY_RUN ]]; then
        echo "${C_CYAN}Dry run: would build activation package:${C_RESET}"
        nixActivationPackage build --dry-run
        echo "${C_CYAN}Dry run: not executing activation script.${C_RESET}"
        return
    fi

    echo "${C_CYAN}Building activation package...${C_RESET}"
    generationDir="$(nixActivationPackage build --no-link --print-out-paths)"

    echo "${C_CYAN}Executing activation script...${C_RESET}"
    "${generationDir}/activate"
}

function doSwitchGeneration() {
    local generationNum=$1

    if [[ -x "${PROFILE_DIRECTORY}-${generationNum}-link/activate" ]]; then
        if [[ -v DRY_RUN ]]; then
            echo "${C_CYAN}Dry run: would execute ${PROFILE_DIRECTORY}-${generationNum}-link/activate${C_RESET}"
            return
        fi
        echo "${C_CYAN}Executing activation script...${C_RESET}"
        "${PROFILE_DIRECTORY}-${generationNum}-link/activate"
    else
        errorEcho "Activation was not successful, generation is either broken or already garbage collected."
        errorEcho "See 'nixmux generations' for available generations."
        exit 1
    fi
}


COMMAND_ARGS=()
COMMAND=
CONFIG_FILE=
FLAKE_CONFIG_URI=
PASSTHROUGH_OPTS=()

while [[ $# -gt 0 ]]; do
    opt="$1"
    shift
    case $opt in
        build|generations|help|rollback|switch|switch-generation)
            COMMAND="$opt"
            ;;
        -f|--file)
            [[ $# -ge 1 ]] || { errorEcho "$opt needs a value"; exit 1; }
            CONFIG_FILE="$1"
            shift
            ;;
        -F|--flake)
            [[ $# -ge 1 ]] || { errorEcho "$opt needs a value"; exit 1; }
            PASSTHROUGH_OPTS+=(--extra-experimental-features "flakes nix-command")
            # add "nixmuxConfigurations." as prefix in attribute name, e.g.
            # /path/to/flake#device -> /path/to/flake#nixmuxConfigurations.device
            # if no attribute name given, use "default"
            if [[ "$1" =~ \# ]]; then
                FLAKE_CONFIG_URI="${1%#*}#nixmuxConfigurations.${1#*#}"
            else
                FLAKE_CONFIG_URI="${1}#nixmuxConfigurations.default"
            fi
            shift
            ;;
        -h|--help)
            doHelp
            exit 0
            ;;
        -V|--version)
            echo "nixmux $NIXMUX_VERSION"
            exit 0
            ;;
        -I|--include)
            [[ $# -ge 1 ]] || { errorEcho "$opt needs a value"; exit 1; }
            PASSTHROUGH_OPTS+=(-I "$1")
            shift
            ;;
        -n|--dry-run)
            export DRY_RUN=1
            ;;
        --option|--override-input)
            [[ $# -ge 2 ]] || { errorEcho "$opt needs two values"; exit 1; }
            PASSTHROUGH_OPTS+=("$opt" "$1" "$2")
            shift 2
            ;;
        --builders|--cores|--max-jobs)
            [[ $# -ge 1 ]] || { errorEcho "$opt needs a value"; exit 1; }
            PASSTHROUGH_OPTS+=("$opt" "$1")
            shift
            ;;
        --keep-failed|--keep-going|--show-trace)
            PASSTHROUGH_OPTS+=("$opt")
            ;;
        -v|--verbose)
            export VERBOSE=1
            ;;
            *)
                case $COMMAND in
                    switch-generation)
                        COMMAND_ARGS+=("$opt")
                        ;;
                    *)
                        errorEcho "$0: unknown option '$opt'"
                        errorEcho "Run '$0 --help' for usage help"
                        exit 1
                        ;;
                esac
            ;;
    esac
done

setupPasstroughOpts

if [[ -z $COMMAND ]]; then
    doHelp >&2
    exit 1
fi

case $COMMAND in
    build)
        doBuild
        ;;
    generations)
        doGenerations
        ;;
    help)
        doHelp
        ;;
    rollback)
        if [[ $(readlink $PROFILE_DIRECTORY) =~ ^nixmux-([0-9]+)-link$ ]]; then
            current_num=$((BASH_REMATCH[1]))
            previous_num=""
            for link in "${PROFILE_DIRECTORY}"-*-link; do
                if [[ -x "$link/activate" && $(basename "$link") =~ ^nixmux-([0-9]+)-link$ ]]; then
                    num=$((BASH_REMATCH[1]))
                    if (( num < current_num )) && { [[ -z "$previous_num" ]] || (( num > previous_num )); }; then
                        previous_num=$num
                    fi
                fi
            done
            if [[ -n "$previous_num" ]]; then
                doSwitchGeneration "$previous_num"
            else
                errorEcho "No previous generation available to roll back to."
                exit 1
            fi
        else
            errorEcho "Nixmux profile link is broken, please run 'nixmux switch' to fix it."
            exit 1
        fi
        ;;
    switch)
        doSwitch
        ;;
    switch-generation)
        if [[ ${#COMMAND_ARGS[@]} -eq 1 ]]; then
            doSwitchGeneration "${COMMAND_ARGS[0]}"
        else
            errorEcho "switch-generation expects one argument, got ${#COMMAND_ARGS[@]}."
            exit 1
        fi
        ;;
    *)
        errorEcho "Unknown command: $COMMAND"
        doHelp >&2
        exit 1
        ;;
esac
