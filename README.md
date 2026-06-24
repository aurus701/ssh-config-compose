# ssh-config-compose

Builds a single ssh config from an ordered set of host fragments. Each fragment
file holds shared defaults plus a list of hosts, and the builder writes `Host`
blocks sorted by the numeric `order` field.

```sh
bin/ssh-config-build -c config/fragments.json -o ~/.ssh/config.generated
bin/ssh-config-build --check
```

Tests: `tests/run-tests.sh`
