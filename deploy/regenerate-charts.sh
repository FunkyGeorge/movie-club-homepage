#!/usr/bin/env bash
set -euo pipefail

# Cron does not inherit the interactive shell PATH. Include both the system Nix
# profile and the deploy user's installed profile.
export PATH="${HOME}/.nix-profile/bin:/nix/var/nix/profiles/default/bin:${PATH}"

cd /srv/movie-club
umask 022

set -a
. /etc/movieclub.env
set +a

nix develop --command bash -c '
  make public-charts-render
  uv run python manage.py collectstatic --noinput
  chmod -R a+rX staticfiles
'
