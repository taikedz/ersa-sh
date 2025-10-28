#!/usr/bin/env bash

THIS="$(realpath "$0")"
HEREDIR="$(dirname "$THIS")"
SCRIPT="$(basename "$0")"
WORKDIR="$PWD"

set -euo pipefail

VENV="$HEREDIR/py3.venv"

help_if_empty() {
    if [[ -n "$*" ]]; then return; fi

    cat <<EOHELP
    EasyRSA SH helper

    Actions:
        test-vars - test your ./ersash.yaml values before initializing a CA

        init - requires ./ersash.yaml file
                Recommended keys are 'country', 'city', 'ou', 'email'
                e.g.
                    ---
                    authority:
                        country: Antarctica
                        city: Station 1
                        ou: Axplorers
                        email: lead@axplore.com
                    ---

        csr DOMAIN - produce a CSR
        sign CSR DOMAIN - sign a CSR
        ca-cert - dump the CA certificate
EOHELP
    exit 0
}

fail() {
    err="$1"
    shift
    echo "$*"
    exit "$err"
}

setup_venv() {
    if [[ ! -f "$VENV/bin/activate" ]]; then
        python3 -m venv "$VENV"
        (
        . "$VENV/bin/activate"
        pip install -r requirements.txt
    )
    fi
}

init_ca() {
    (PATH="$PATH:/usr/share/easy-rsa"; require_bin easyrsa)
    # Initialize _current working directory_ as CA location
    ln -s /usr/share/easy-rsa/* ./

    write-vars ./ersash.yaml "$WORKDIR/vars"

    ./easyrsa init-pki
    "$WORKDIR/easyrsa" build-ca

    echo -e "\033[31;1m!!! Now backup your 'pki/ca.crt' and 'pki/private/ca.key' files !!!\033[0m"
}

dump_ca_cert() {
    cat "$WORKDIR/pki/ca.crt"
}

sign_req() {
    require_bin ./easyrsa "Run init task first"
    if [[ "$#" -lt 2 ]]; then
        fail 1 "Specify a .req file and the common-name of the server e.g. 'myserver.lan'"
    fi

    "$WORKDIR/easyrsa" import-req "$1" "$2"

    resign_req "$2"
}

resign_req() {
    cert="pki/issued/$1.crt"

    if [[ -f "$cert" ]]; then
        mv "$cert" "$cert.old"
    fi

    "$WORKDIR/easyrsa" sign-req server "$1"
}

test-vars() {
    write-vars ./ersash.yaml /dev/stdout
}

write-vars() {
    (set -x
    python3 "$HEREDIR/write-vars.py" "$1" > "$2"
)
}

require_file() {
    binname="$1"; shift
    message="$*"
    if [[ -z "$message" ]]; then message="Could not find required file '$binname'"; fi

    [[ -f "$binname" ]] || fail 1 "$message"
}

gen_csr() {
    require_bin openssl
    openssl req -new -newkey rsa:2048 -nodes -keyout "$1.key" -out "$1.csr"

    echo "--> Generated $1.key , keep it private, do not share !!"
    echo "--> Send $1.csr to your Certificate Authority for signing"
}

require_bin() {
    which "$1" >/dev/null || fail 1 "Need '$1' , please install it."
}

main() {
    require_bin python3

    setup_venv
    . "$VENV/bin/activate"

    help_if_empty "$*"

    action="$1"; shift

    case "$action" in
        test-vars)
            test-vars
            ;;
        init)
            require_file ./ersash.yaml
            init_ca
            ;;
        ca-cert)
            dump_ca_cert
            ;;
        import-help)
            echo "To import a cert, run 'sudo cp ca.crt /usr/local/share/ca-certificates/ && sudo update-ca-certificates'"
            ;;
        sign)
            sign_req "$@"
            ;;
        re-sign)
            resign_req "$@"
            ;;
        csr)
            gen_csr "$@"
            ;;
        *)
            fail 10 "Unknown command '$action'"
            ;;
    esac

}

main "$@"
