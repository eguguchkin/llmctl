# lctl (generated at every start; manual edits do not survive a start —
# the fine tuning: the profiles.sh registry + the probe canon.env)
# the core canon (written by core write_env) — the GUFO_* keys are inert
# display values (the gufo compose reads the rendered literals from
# compose.yml; no .env interpolation; the context probe canon is state
# living in .data/gufo/profiles/canon.env)
LCTL_ENGINE=__ENGINE__
LCTL_PROFILE=__PROFILE__
LCTL_MODEL=__MODEL__
LCTL_PORT=__PORT__
LCTL_BIND=__BIND__
GUFO_MODELS=__MODELS_DIR__
GUFO_STATE_DIR=__STATE_DIR__
GUFO_IMAGE=__IMAGE__
