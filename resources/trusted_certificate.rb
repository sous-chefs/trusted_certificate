# frozen_string_literal: true

provides :trusted_certificate
unified_mode true

property :certificate_name, String, name_property: true
property :certificates_dir, String, default: lazy { certificate_default_dir }
property :content, String, required: [:create]
property :install_ca_certificates, [true, false], default: true
property :sensitive, [true, false], default: true

property :manage_directory, [true, false], default: false
property :file_owner, [String, Integer], default: 'root'
property :file_group, [String, Integer, nil], default: lazy { 'staff' if platform_family?('debian') }
property :file_mode, String, regex: /\A[0-7]{3,4}\z/
property :file_backup, [Integer, false], callbacks: { 'must be non-negative or false' => ->(value) { value == false || value >= 0 } }

property :refresh_timing, Symbol, equal_to: [:delayed, :immediately, :never], default: :delayed
property :refresh_command, String, callbacks: { 'must contain a command' => ->(value) { !value.strip.empty? } }
property :refresh_timeout, Integer, callbacks: { 'must be positive' => ->(value) { value > 0 } }

def certificate_path
  ::File.join(certificates_dir, "#{certificate_name}.crt")
end

def certificate_default_dir
  case node['platform_family']
  when 'debian'
    '/usr/local/share/ca-certificates'
  when 'suse'
    '/etc/pki/trust/anchors/'
  else # probably RHEL
    '/etc/pki/ca-trust/source/anchors'
  end
end

action :create do
  package ca_certificates_package do
    only_if { new_resource.install_ca_certificates }
  end

  updater = certificate_updater

  if new_resource.manage_directory
    directory new_resource.certificates_dir do
      recursive true
    end
  end

  kind = certificate_source_type
  declare_resource(kind, new_resource.certificate_path) do
    sensitive new_resource.sensitive
    owner new_resource.file_owner
    group new_resource.file_group if new_resource.file_group
    mode new_resource.file_mode if new_resource.file_mode
    backup new_resource.file_backup unless new_resource.file_backup.nil?

    case kind
    when :cookbook_file
      src = new_resource.content.split('://')[1].split('::')
      source src.last
      cookbook src.length == 2 ? src.first : cookbook_name
    when :remote_file
      source new_resource.content
    else
      content new_resource.content
    end
    notifies :run, updater, new_resource.refresh_timing if updater
  end
end

action :delete do
  remove_certificate
end

action :remove do
  remove_certificate
end

action :refresh do
  certificate_updater(:run)
end

action_class do
  def remove_certificate
    updater = certificate_updater
    file new_resource.certificate_path do
      backup new_resource.file_backup unless new_resource.file_backup.nil?
      action :delete
      notifies :run, updater, new_resource.refresh_timing if updater
    end
  end

  def certificate_updater(requested_action = :nothing)
    return if requested_action == :nothing && new_resource.refresh_timing == :never

    label = if requested_action == :run
              "refresh trusted certificates for #{new_resource.name}"
            elsif new_resource.refresh_command || new_resource.refresh_timeout
              "update trusted certificates for #{new_resource.name}"
            else
              'update trusted certificates'
            end

    execute label do
      command new_resource.refresh_command || update_cert_command
      timeout new_resource.refresh_timeout if new_resource.refresh_timeout
      action requested_action
    end
  end

  def certificate_source_type
    return :cookbook_file if new_resource.content.start_with?('cookbook_file://')
    return :remote_file if new_resource.content =~ %r{^[a-zA-Z]*://.*}

    :file
  end

  def ca_certificates_package
    'ca-certificates'
  end

  # @return [String] the platform specific command to update certs
  def update_cert_command
    platform_family?('debian', 'suse') ? 'update-ca-certificates' : 'update-ca-trust extract'
  end
end
