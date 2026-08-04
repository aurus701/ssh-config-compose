# ssh-config-compose

Builds a single ssh config from ordered host fragments. Each fragment file holds
shared defaults plus a list of hosts; the builder emits `Host` blocks sorted by
the numeric `order` field.

```sh
bin/ssh-config-build -c config/fragments.json -o ~/.ssh/config.generated
bin/ssh-config-build --check
```

Keys the builder does not recognise are kept as comments, so a typo stays
visible in the generated file instead of disappearing.

Tests: `tests/run-tests.sh`
