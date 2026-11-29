# lctl (generated at every start; manual edits do not survive a start —
# the fine tuning: the adapter's profiles.sh registry)
# the core canon (written by core write_env) — the HALOGEN_* keys are inert
# display values (the halogen compose reads the rendered literals from
# compose.yml; no .env interpolation; the engine config — the container env,
# rendered by stack_files.sh)
LCTL_ENGINE=__ENGINE__
LCTL_PROFILE=__PROFILE__
LCTL_MODEL=__MODEL__
LCTL_PORT=__PORT__
LCTL_BIND=__BIND__
HALOGEN_MODELS=__MODELS_DIR__
HALOGEN_STATE_DIR=__STATE_DIR__
HALOGEN_IMAGE=__IMAGE__
