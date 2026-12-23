# frozen_string_literal: true

require 'spec_helper'

describe 'dnsmasq configuration controls' do
  platform 'ubuntu', '24.04'
  step_into :dnsmasq, :dnsmasq_dns, :dnsmasq_dhcp, :dnsmasq_managed_hosts
  let(:dns) { '/etc/dnsmasq.d/dns.conf' }

  context 'with repeated values and switches' do
    recipe do
      dnsmasq_dns 'settings' do
        config('server' => ['192.0.2.9', '192.0.2.1'], 'no-poll' => true, 'bogus-priv' => false, 'no-dhcp-interface' => 'eth0')
        options ['address=/z.test/192.0.2.9', 'address=/a.test/192.0.2.1']
      end
    end

    it { is_expected.to render_file(dns).with_content(/^no-poll$/) }
    it { is_expected.not_to render_file(dns).with_content(/bogus-priv/) }
    it { is_expected.to render_file(dns).with_content(/server=192\.0\.2\.9\s+server=192\.0\.2\.1/) }
    it { is_expected.to render_file(dns).with_content(%r{address=/z.test/192.0.2.9\s+address=/a.test/192.0.2.1}) }
    it { is_expected.not_to render_file(dns).with_content(/^no-dhcp-interface=$/) }
  end

  context 'with wrapper options' do
    recipe do
      dnsmasq 'custom' do
        package_version '2.90'
        dns_port 1053
        cache_size 0
        local_ttl 120
        dns_forward_max 300
        dns_config('cache-size' => 100, 'no-poll' => nil)
        managed_hosts_data_bag false
        managed_hosts_comment 'managed by office'
        managed_hosts('192.0.2.7' => ['  ', 'server.local', 'server  web', 'server'])
      end
    end

    it { is_expected.to install_package('dnsmasq').with(version: '2.90') }
    it { is_expected.to create_hostsfile_entry('192.0.2.7').with(hostname: 'server.local', aliases: %w(server web), comment: 'managed by office') }

    it 'applies explicit limits in preference to hash values' do
      %w(port=1053 cache-size=0 local-ttl=120 dns-forward-max=300 no-poll).each do |line|
        is_expected.to render_file(dns).with_content(/^#{line}$/)
      end
      is_expected.not_to render_file(dns).with_content(/cache-size=100/)
    end
  end

  context 'with invalid limits' do
    recipe { dnsmasq_dns 'custom' }

    it 'rejects out of range inputs' do
      resource = chef_run.find_resource(:dnsmasq_dns, 'custom')
      { dns_port: 65_536, cache_size: -1, local_ttl: -1, dns_forward_max: 0 }.each do |key, value|
        expect { resource.public_send(key, value) }.to raise_error(Chef::Exceptions::ValidationFailed)
      end
    end
  end

  context 'with per-interface roots' do
    recipe do
      dnsmasq_dhcp 'custom' do
        config('tftp-root' => ['/srv/tftp,eth0', '/srv/boot,eth1'])
      end
    end

    it { is_expected.to create_directory('/srv/tftp') }
    it { is_expected.to create_directory('/srv/boot') }
    it { is_expected.to render_file('/etc/dnsmasq.d/dhcp.conf').with_content('tftp-root=/srv/tftp,eth0') }
  end

  context 'with a pre-existing TFTP root' do
    recipe do
      dnsmasq 'custom' do
        managed_hosts_data_bag false
        enable_dhcp true
        manage_tftp_root false
        dhcp_config('tftp-root' => '/srv/boot')
      end
    end

    it { is_expected.not_to create_directory('/srv/boot') }
    it { is_expected.to render_file('/etc/dnsmasq.d/dhcp.conf').with_content('tftp-root=/srv/boot') }
  end

  context 'when removing a shared configuration' do
    recipe do
      dnsmasq 'custom' do
        purge_config_directory false
        action :delete
      end
    end

    it { is_expected.to delete_file(dns) }
    it { is_expected.not_to delete_directory('/etc/dnsmasq.d') }

    it 'declares resolved before removing the stub override' do
      names = chef_run.resource_collection.all_resources.map(&:name)
      expect(names.index('systemd-resolved')).to be < names.index('/etc/systemd/resolved.conf.d/dnsmasq.conf')
    end
  end
end
