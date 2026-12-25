# frozen_string_literal: true

require 'spec_helper'

describe 'trusted_certificate storage' do
  step_into :trusted_certificate
  platform 'ubuntu', '24.04'

  recipe do
    { 'inline' => 'CERT', 'remote' => 'https://example.org/root.crt', 'local' => 'cookbook_file://test::testfile' }.each do |label, source|
      trusted_certificate label do
        certificates_dir '/opt/anchors'
        manage_directory true
        content source
        file_owner 'operator'
        file_group 'readers'
        file_mode '0640'
        file_backup false
      end
    end

    trusted_certificate 'default' do
      content 'CERT'
    end

    trusted_certificate 'obsolete' do
      certificates_dir '/opt/old'
      manage_directory true
      file_backup 2
      action :remove
    end
  end

  it 'creates only requested installation directories' do
    expect(chef_run).to create_directory('/opt/anchors').with(recursive: true)
    expect(chef_run).not_to create_directory('/opt/old')
    expect(chef_run).not_to create_directory('/usr/local/share/ca-certificates')
  end

  it 'applies file settings to every source type' do
    settings = { owner: 'operator', group: 'readers', mode: '0640', backup: false }
    expect(chef_run).to create_file('/opt/anchors/inline.crt').with(settings)
    expect(chef_run).to create_remote_file('/opt/anchors/remote.crt').with(settings)
    expect(chef_run).to create_cookbook_file('/opt/anchors/local.crt').with(settings)
  end

  it 'sets backup retention on removal' do
    expect(chef_run).to delete_file('/opt/old/obsolete.crt').with(backup: 2)
  end
end
