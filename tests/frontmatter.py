"""Parses the YAML frontmatter of the skills and the project-skill template.

Run from the repository root: python tests/frontmatter.py FILE...
Exits 1 and names each file whose frontmatter does not parse, or lacks a
string `name` or `description`.
"""

import argparse
import sys

import yaml


def main(paths: list[str]) -> int:
    status = 0
    for path in paths:
        text = open(path, encoding="utf-8").read()
        parts = text.split("---\n", 2)
        if not text.startswith("---\n") or len(parts) < 3:
            print(f"{path}: no frontmatter")
            status = 1
            continue
        try:
            data = yaml.safe_load(parts[1])
        except yaml.YAMLError as error:
            print(f"{path}: frontmatter is not valid YAML: {error}")
            status = 1
            continue
        for key in ("name", "description"):
            if not isinstance(data, dict) or not isinstance(data.get(key), str):
                print(f"{path}: no {key}")
                status = 1
    return status


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("files", nargs="+", help="Markdown files with YAML frontmatter, such as the skills' SKILL.md")
    sys.exit(main(parser.parse_args().files))
