# trusted_certificate_trusted_certificate

Use the `trusted_certificate` resource to install or remove a certificate from the operating system trust store.

## Actions

* `:create` installs the `ca-certificates` package by default, writes the certificate, and updates the trust store.
* `:delete` removes the certificate file and updates the trust store.
* `:remove` is an alias-style removal action with the same behavior as `:delete`.

## Properties

| Property | Type | Default | Description |
| --- | --- | --- | --- |
| `certificate_name` | String | resource name | Certificate filename without the `.crt` extension. |
| `certificates_dir` | String | platform trust store directory | Directory where certificate files are written. |
| `content` | String | required for `:create` | Inline certificate content, a remote URL, or `cookbook_file://cookbook::path`. |
| `install_ca_certificates` | true, false | `true` | Install the platform `ca-certificates` package before writing certificates. |
| `manage_directory` | true, false | `false` | Create missing parent directories recursively on installation. Removal leaves directories alone. |
| `file_owner` | String, Integer | `root` | Certificate owner name or UID. |
| `file_group` | String, Integer | `staff` on Debian family, otherwise unmanaged | Certificate group name or GID. |
| `file_mode` | String | Chef file default | Three or four octal digits for file permissions. |
| `file_backup` | Integer, false | Chef file default | Number of previous versions to keep on replacement or removal. Use `false` to disable backups. |
| `sensitive` | true, false | `true` | Marks managed file resources as sensitive. |

The resource exposes `certificate_path` for wrapper cookbooks that need to read the final installed `.crt` path.

## Examples

```ruby
trusted_certificate 'my_corp' do
  content 'THIS_WOULD_BE_THE_WHOLE_CERT_CONTENTS'
end
```

```ruby
trusted_certificate 'my_corp_remote' do
  content 'https://www.example.com/my_corp_remote.crt'
end
```

```ruby
trusted_certificate 'my_corp' do
  certificates_dir '/opt/custom-certs'
  manage_directory true
  file_mode '0644'
  file_backup 2
  content 'THIS_WOULD_BE_THE_WHOLE_CERT_CONTENTS'
end
```

```ruby
trusted_certificate 'my_corp_cert_wrapper' do
  content 'cookbook_file://my_trusted_certs::my_corp_cert.crt'
end
```

```ruby
trusted_certificate 'my_corp' do
  action :remove
end
```
