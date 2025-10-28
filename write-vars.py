#!/usr/bin/env python3

import os
import pathlib
import argparse

import yaml

THIS = pathlib.Path(os.path.realpath(__file__))
HEREDIR = pathlib.Path(os.path.dirname(THIS))

class Default:
    # Allows a default str value, but a bool check will always indicate it has not
    #   been substitituted for an actual value
    def __init__(self, value):
        self._value = value

    def __str__(self):
        return str(self._value)

    def __bool__(self):
        return False


def cli_args():
    # further quick examples at https://dev.to/taikedz/ive-parked-my-side-projects-3o62
    parser = argparse.ArgumentParser()

    parser.add_argument("yaml", help="The vars YAML definition file")
    parser.add_argument("--algo", "-a", default=Default("ec"), help="Encryption algorithm")
    parser.add_argument("--digest", "-d", default=Default("sha512"), help="Digest hash")

    args = parser.parse_args()

    return args

def default_prio(filevalue,  argvalue):
    resolved = filevalue
    if filevalue is None:
        # If nothing in file, we want the arg value, whatever it is
        resolved = str(argvalue)

    if argvalue: # does not resolve true if left at Default value
        resolved = str(argvalue)
    return resolved

def main():
    args = cli_args()

    with open(args.yaml) as fh:
        data = yaml.safe_load(fh)
    
    tags = {}
    authority = data.get("authority", {})
    for yamlname in ["country", "province", "city", "org", "email", "ou"]:
        tags[f"EASYRSA_REQ_{yamlname.upper()}"] = authority.get(yamlname, "n/a")
    tags["EASYRSA_ALGO"] = default_prio(authority.get("algo"), args.algo)
    tags["EASYRSA_DIGEST"] = default_prio(authority.get("digest"), args.digest)

    longest = max([len(name) for name in tags.keys()])

    for name,value in tags.items():
        print(f"set_var  {name.ljust(longest)}    \"{value}\"")


# Generic launch and catch assertions
if __name__ == "__main__":
    try:
        main()

    except Exception as e:
        # Catches all exceptions, but not KeyboardInterrupt

        # Normally silence tracebacks. Run with PY_TRACEBACK=true to show them
        if os.getenv("PY_TRACEBACK") == "true":
            raise
        else:
            print(e)
            exit(1)
