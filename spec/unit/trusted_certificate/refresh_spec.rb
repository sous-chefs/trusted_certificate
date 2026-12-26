# frozen_string_literal: true

require 'spec_helper'

describe 'trusted_certificate refresh' do
  step_into :trusted_certificate
  platform 'ubuntu', '24.04'

  recipe do
    trusted_certificate 'now' do
      content 'CERT'
      refresh_timing :immediately
      refresh_command '/opt/bin/rebuild'
      refresh_timeout 45
    end

    trusted_certificate 'removed' do
      refresh_timing :immediately
      action :delete
    end

    trusted_certificate 'staged' do
      content 'CERT'
      refresh_timing :never
    end

    trusted_certificate 'gone' do
      refresh_timing :never
      action :remove
    end

    trusted_certificate 'repair' do
      action :refresh
    end
  end

  it 'runs the custom updater immediately on change with a timeout' do
    updater = chef_run.execute('update trusted certificates for now')
    expect(updater).to do_nothing
    expect(updater.command).to eq('/opt/bin/rebuild')
    expect(updater.timeout).to eq(45)
    expect(chef_run.file('/usr/local/share/ca-certificates/now.crt')).to notify(updater.to_s).to(:run).immediately
  end

  it 'can refresh immediately on deletion' do
    expect(chef_run.file('/usr/local/share/ca-certificates/removed.crt')).to notify('execute[update trusted certificates]').to(:run).immediately
  end

  it 'stages additions and removals without notifications' do
    %w(staged gone).each do |label|
      file = chef_run.file("/usr/local/share/ca-certificates/#{label}.crt")
      expect(file.delayed_notifications).to be_empty
      expect(file.immediate_notifications).to be_empty
    end
  end

  it 'rebuilds on request without requiring a certificate' do
    expect(chef_run).to run_execute('refresh trusted certificates for repair').with(command: 'update-ca-certificates')
    expect(chef_run).not_to create_file('/usr/local/share/ca-certificates/repair.crt')
  end
end
