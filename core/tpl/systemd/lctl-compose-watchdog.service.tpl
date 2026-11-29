[Unit]
Description=__ENGINE__ watchdog (lctl): brings the stack back after an abnormal fall

[Service]
Type=oneshot
# IMPORTANT: without KillMode=process systemd kills the whole cgroup when
# the oneshot unit finishes — together with the freshly raised container
# (SIGTERM/143).
KillMode=process
# engine resolution in _watchdog: the unit writes LCTL_ENGINE itself
Environment=LCTL_ENGINE=__ENGINE__
# the stack CONTAINERS_CONF: a tracked core/tpl file — always present
Environment=CONTAINERS_CONF=__STACK_DIR__/core/tpl/lctl-containers.conf
ExecStart=/usr/bin/env bash __STACK_DIR__/lctl _watchdog
