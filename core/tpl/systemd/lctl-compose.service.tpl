[Unit]
Description=__ENGINE__ serve (podman compose stack, lctl)
After=podman-user-wait-network-online.service

[Service]
Type=oneshot
RemainAfterExit=yes
# do not kill the containers cgroup when the unit stops
KillMode=process
WorkingDirectory=__STACK_DIR__
# engine resolution in _boot/_watchdog: the units write LCTL_ENGINE themselves
Environment=LCTL_ENGINE=__ENGINE__
# the stack CONTAINERS_CONF: a tracked core/tpl file — always present
Environment=CONTAINERS_CONF=__STACK_DIR__/core/tpl/lctl-containers.conf
ExecStart=/usr/bin/env bash __STACK_DIR__/lctl _boot
ExecStop=__PODMAN_BIN__ compose __CF__ stop
TimeoutStartSec=900
Restart=on-failure
RestartSec=30

[Install]
WantedBy=default.target
