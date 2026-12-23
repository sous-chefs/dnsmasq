# dnsmasq_dnsmasq

Installs and runs `dnsmasq`, and optionally manages DNS, DHCP, and hosts data
through the companion resources.

## Actions

| Action    | Description                               |
| --------- | ----------------------------------------- |
| `:create` | Installs, configures, and runs `dnsmasq`  |

## Properties

| Property                      | Type                         | Default                                                     | Description                          |
| ----------------------------- | ---------------------------- | ----------------------------------------------------------- | ------------------------------------ |
| `package_name`                | String                       | `'dnsmasq'`                                                 | Package to install                   |
| `service_name`                | String                       | `'dnsmasq'`                                                 | Service to enable and start          |
| `config_directory`            | String                       | `'/etc/dnsmasq.d'`                                          | Configuration directory              |
| `config_mode`                 | String                       | `'0644'`                                                    | Mode for generated config files      |
| `user`                        | String                       | `'dnsmasq'`                                                 | System user for dnsmasq-owned paths  |
| `enable_dns`                  | Boolean                      | `true`                                                      | Whether to manage `dns.conf`         |
| `dns_config`                  | Hash                         | `{'no-poll'=>nil, 'no-resolv'=>nil, 'server'=>'127.0.0.1'}` | DNS config key/value pairs           |
| `dns_options`                 | String, Array                | `[]`                                                        | Additional DNS config lines          |
| `enable_dhcp`                 | Boolean                      | `false`                                                     | Whether to manage `dhcp.conf`        |
| `dhcp_config`                 | Hash                         | `{}`                                                        | DHCP config key/value pairs          |
| `dhcp_options`                | String, Array                | `[]`                                                        | Additional DHCP config lines         |
| `managed_hosts`               | Hash                         | `{}`                                                        | `/etc/hosts` entries to manage       |
| `managed_hosts_data_bag`      | String, NilClass, FalseClass | `'dnsmasq'`                                                 | Data bag name for managed hosts      |
| `managed_hosts_data_bag_item` | String, NilClass, FalseClass | `'managed_hosts'`                                           | Data bag item name for managed hosts |
| `manage_systemd_resolved`     | Boolean                      | `platform-dependent`                                        | Manage Ubuntu stub listener          |

## Examples

### Basic DNS cache

```ruby
dnsmasq 'default' do
  managed_hosts_data_bag false
end
```

### DNS and DHCP

```ruby
dnsmasq 'default' do
  enable_dhcp true
  managed_hosts_data_bag false
  dns_config(
    'server' => '8.8.8.8'
  )
  dhcp_config(
    'dhcp-range' => 'eth1,10.0.0.5,10.0.0.15,12h',
    'interface' => 'eth1'
  )
  dhcp_options ['dhcp-host=01:23:ab:cd:01:02,larry,10.0.0.10']
end
```

## Configuration controls

The wrapper and `dnsmasq_dns` accept these optional integers. They override
matching hash entries and leave omitted settings to the configuration hash.

- `dns_port` selects the DNS listener (0 to 65535). Zero disables DNS.
- `cache_size` sets the number of cached names. Zero disables caching.
- `local_ttl` sets a nonnegative lifetime in seconds for local responses.
- `dns_forward_max` limits concurrent forwarded queries to a positive count.

In DNS and DHCP hashes, use true or nil for bare flags and false to omit
an option. Use strings for literal boolean values. Repeated values and
raw option arrays follow input order. An explicit `no-dhcp-interface`
takes precedence over the default empty interface setting.

The wrapper also accepts `package_version` to request a specific package,
and `managed_hosts_comment` to label hosts entries. Host names are split on
whitespace and deduplicated while keeping the first name as the primary.

For DHCP, `tftp-root` accepts a path or an array of paths with optional
interface suffixes such as `['/srv/a,eth0', '/srv/b,eth1']`. Set
`manage_tftp_root false` on the wrapper or `dnsmasq_dhcp` to keep the
configuration while leaving externally managed directories untouched.

The wrapper's `:delete` action removes the package and the two managed
fragments. Set `purge_config_directory false` when other software shares
the directory. By default the entire directory is removed.
