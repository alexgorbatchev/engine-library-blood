blood := env_var_or_default("BLOOD", "blood")

default:
    @just --list

setup:
    {{blood}} --frozen pkg fetch

check:
    {{blood}} --frozen check
    {{blood}} --frozen lint
    just test

[positional-arguments]
test *args:
    time {{blood}} --frozen test --engine native "$@"

test-affected:
    just test

clean:
    if [ -d .blood ]; then rm -r -- .blood; fi
